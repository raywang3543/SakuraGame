#!/usr/bin/env python3
"""Convert a score to checked MIDI via scoreproof, then WAV via tinysoundfont and MP3 via lameenc.

Default rendering and encoding run in Python.
  * tinysoundfont loads a local GM bank and renders MIDI events on schedule.
  * lameenc encodes PCM directly. If unavailable, use pydub and ffmpeg,
    preferring imageio-ffmpeg over the system PATH.

Examples
  python3 "$S/scripts/render_audio.py" --input out/tune.repaired.musicxml --out-dir out --name tune
"""
from __future__ import annotations

import argparse
import shutil
import sys
import wave
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from msp_common import (  # noqa: E402
    add_out_dir_arg,
    ensure_music_dir,
    ensure_runtime,
    find_soundfont,
    human_size,
    load_pydub,
    patch_pydub_converters,
    relativize_paths,
    slugify,
    write_json,
)

WAV_CHUNK = 1024

from manifest_audio import resolve_audio_config  # noqa: E402


def add_audio_args(parser: argparse.ArgumentParser) -> None:
    group = parser.add_argument_group("Audio rendering")
    group.add_argument("--manifest", help="Project manifest.json with audio settings or artStyle/genre tags for SoundFont selection")
    group.add_argument("--soundfont", help="GM SoundFont path or filename (default assets/soundfonts/basic/GeneralUser-GS.sf2, or set MSP_SOUNDFONT)")
    group.add_argument("--sample-rate", type=int, default=44100, help="Sample rate (default 44100)")
    group.add_argument("--gain", type=float, default=0.6, help="Synthesizer gain (default 0.6)")
    group.add_argument(
        "--normalize-to",
        type=float,
        default=0.0,
        help="Normalize WAV peaks across tracks and SoundFonts (0–1, e.g. 0.89, default 0 disables normalization)",
    )
    group.add_argument("--bitrate", default="192k", help="MP3 bitrate (default 192k)")
    group.add_argument("--fade-out-ms", type=int, default=0, help="Fade-out in milliseconds (default 0, disabled)")
    group.add_argument("--tail-seconds", type=float, default=0.0, help="Extra release tail in seconds after the final note (default 0 for loops, use 1–2 for decay)")
    group.add_argument(
        "--mp3-encoder",
        choices=("auto", "lameenc", "ffmpeg"),
        default="auto",
        help="MP3 encoder (default auto tries lameenc, then ffmpeg)",
    )


def _to_midi(source: Path, midi_path: Path) -> dict:
    """Convert with scoreproof validation or copy existing MIDI directly."""
    if source.suffix.lower() in (".mid", ".midi"):
        shutil.copyfile(source, midi_path)
        return {"source_format": "midi", "target_format": "midi", "confidence": "exact", "copied": True}

    import scoreproof

    if midi_path.exists():
        midi_path.unlink()
    result = scoreproof.convert(str(source), str(midi_path))
    return result.to_dict()


def render_wav(
    midi_path: Path,
    wav_path: Path,
    soundfont: Path,
    sample_rate: int = 44100,
    gain: float = 0.6,
    tail_seconds: float = 0.0,
    normalize_to: float = 0.0,
) -> dict:
    """Render MIDI in process to 16-bit stereo WAV with tinysoundfont."""
    import numpy as np
    import tinysoundfont as ts

    synth = ts.Synth(gain=gain, samplerate=sample_rate)
    synth.sfload(str(soundfont))
    sequencer = ts.Sequencer(synth)

    events = ts.midi.load(str(midi_path))
    last_event = max((event.t for event in events), default=0.0)
    sequencer.add(events)

    # Allow natural release after events. Bound playback to prevent loops on malformed MIDI.
    limit = int((last_event + max(tail_seconds, 0.0) + 5.0) * sample_rate)
    chunks: list = []
    produced = 0
    while not sequencer.is_empty() and produced < limit:
        buf = synth.generate(WAV_CHUNK)
        chunks.append(np.frombuffer(buf, dtype=np.float32).copy())
        produced += WAV_CHUNK

    tail_samples = int(max(tail_seconds, 0.0) * sample_rate)
    while tail_samples > 0:
        size = min(WAV_CHUNK, tail_samples)
        chunks.append(np.frombuffer(synth.generate(size), dtype=np.float32).copy())
        tail_samples -= size

    if not chunks:
        raise RuntimeError(f"tinysoundfont produced no audio: {midi_path}")

    data = np.concatenate(chunks).reshape(-1, 2)
    peak_before = float(np.max(np.abs(data))) if data.size else 0.0
    # Raw peaks vary widely by bank and track (observed 0.06–0.47).
    # Normalize to a shared peak to reduce jumps between levels.
    if normalize_to > 0 and peak_before > 1e-8:
        data = data * (normalize_to / peak_before)
    peak = float(np.max(np.abs(data))) if data.size else 0.0
    pcm = (np.clip(data, -1.0, 1.0) * 32767.0).astype("<i2")

    if wav_path.exists():
        wav_path.unlink()
    with wave.open(str(wav_path), "wb") as fh:
        fh.setnchannels(2)
        fh.setsampwidth(2)
        fh.setframerate(sample_rate)
        fh.writeframes(pcm.tobytes())

    if not wav_path.exists() or wav_path.stat().st_size == 0:
        raise RuntimeError(f"Missing or empty WAV output: {wav_path}")

    return {
        "engine": "tinysoundfont",
        "events": len(events),
        "last_event_s": round(last_event, 3),
        "seconds": round(len(data) / sample_rate, 3),
        "peak": round(peak, 4),
        "peak_before": round(peak_before, 4),
        "normalize_to": round(normalize_to, 4) if normalize_to > 0 else None,
    }


def _bitrate_kbps(bitrate: str) -> int:
    text = str(bitrate).strip().lower().rstrip("k")
    try:
        return max(32, int(float(text)))
    except ValueError:
        return 192


def export_mp3(segment, mp3_path: Path, bitrate: str = "192k", encoder: str = "auto") -> dict:
    """Encode a pydub segment to MP3 and require nonempty output from every backend."""
    if mp3_path.exists():
        mp3_path.unlink()

    failures: list[str] = []

    if encoder in ("auto", "lameenc"):
        try:
            import lameenc

            seg = segment if segment.sample_width == 2 else segment.set_sample_width(2)
            enc = lameenc.Encoder()
            enc.set_bit_rate(_bitrate_kbps(bitrate))
            enc.set_in_sample_rate(seg.frame_rate)
            enc.set_channels(seg.channels)
            enc.set_quality(2)
            mp3_path.write_bytes(enc.encode(seg.raw_data) + enc.flush())
            if mp3_path.stat().st_size > 0:
                return {"encoder": "lameenc", "ffmpeg": None, "ffprobe": None}
            failures.append("lameenc produced an empty MP3")
        except Exception as exc:  # noqa: BLE001 - Try ffmpeg next in auto mode
            failures.append(f"lameenc: {exc}")
            if encoder == "lameenc":
                raise RuntimeError(f"MP3 encoding failed ({'; '.join(failures)})") from exc

    if encoder in ("auto", "ffmpeg"):
        ffmpeg, ffprobe = patch_pydub_converters()
        if ffmpeg is None:
            failures.append("No working ffmpeg. Install imageio-ffmpeg with pip or set MSP_FFMPEG")
        else:
            try:
                segment.export(mp3_path, format="mp3", bitrate=bitrate)
                if mp3_path.stat().st_size > 0:
                    return {"encoder": "pydub+ffmpeg", "ffmpeg": ffmpeg, "ffprobe": ffprobe}
                failures.append("pydub+ffmpeg produced an empty MP3")
            except Exception as exc:  # noqa: BLE001
                failures.append(f"pydub+ffmpeg: {exc}")

    raise RuntimeError(f"MP3 encoding failed: {'; '.join(failures) or 'no encoder available'}")


def render_audio(
    source: Path,
    out_dir: Path,
    slug: str,
    soundfont: str | None = None,
    sample_rate: int = 44100,
    gain: float = 0.6,
    bitrate: str = "192k",
    fade_out_ms: int = 0,
    tail_seconds: float = 0.0,
    normalize_to: float = 0.0,
    mp3_encoder: str = "auto",
    manifest: str | None = None,
) -> dict:
    source = Path(source).expanduser().resolve()
    if not source.exists():
        raise SystemExit(f"Input score not found: {source}")

    # SoundFont and normalization precedence runs from CLI to explicit manifest, tags, environment and defaults.
    cfg = resolve_audio_config(manifest, soundfont, normalize_to if normalize_to > 0 else None)
    soundfont = cfg["soundfont"]
    normalize_to = cfg["normalize_to"]

    midi_path = out_dir / f"{slug}.mid"
    midi_info = _to_midi(source, midi_path)

    font = find_soundfont(soundfont)
    if font is None:
        raise SystemExit(
            "No GM SoundFont found. Cannot render WAV.\n"
            f'  Run python3 "{Path(__file__).resolve().with_name("setup_env.py")}" to download a bank to assets/soundfonts/basic/\n'
            "  Or run: export MSP_SOUNDFONT=/path/to/your.sf2"
        )

    wav_path = out_dir / f"{slug}.wav"
    wav_info = render_wav(
        midi_path, wav_path, font,
        sample_rate=sample_rate, gain=gain, tail_seconds=tail_seconds,
        normalize_to=normalize_to,
    )

    AudioSegment = load_pydub()

    segment = AudioSegment.from_wav(wav_path)
    if fade_out_ms > 0:
        segment = segment.fade_out(min(fade_out_ms, len(segment)))
    mp3_path = out_dir / f"{slug}.mp3"
    mp3_info = export_mp3(segment, mp3_path, bitrate=bitrate, encoder=mp3_encoder)

    info = {
        "source": str(source),
        "midi": {"path": str(midi_path), "bytes": midi_path.stat().st_size, "conversion": midi_info},
        "wav": {"path": str(wav_path), "bytes": wav_path.stat().st_size, **wav_info},
        "mp3": {"path": str(mp3_path), "bytes": mp3_path.stat().st_size, "bitrate": bitrate, **mp3_info},
        "audio": {
            "duration_ms": len(segment),
            "duration_s": round(len(segment) / 1000, 3),
            "channels": segment.channels,
            "frame_rate": segment.frame_rate,
            "sample_width": segment.sample_width,
        },
        "engine": {
            "wav_engine": wav_info["engine"],
            "mp3_encoder": mp3_info["encoder"],
            "soundfont": str(font),
            "soundfont_source": cfg["soundfont_source"],
            "soundfont_reason": cfg["soundfont_reason"],
            "manifest": cfg.get("manifest"),
            "sample_rate": sample_rate,
            "gain": gain,
            "tail_seconds": tail_seconds,
            "normalize_to": normalize_to if normalize_to > 0 else None,
            "normalize_source": cfg["normalize_source"],
            "normalize_reason": cfg["normalize_reason"],
            "ffmpeg": mp3_info.get("ffmpeg"),
        },
    }
    if cfg.get("notes"):
        info["notes"] = cfg["notes"]
    # Save relative paths and return absolute paths for the pipeline.
    write_json(out_dir / f"{slug}.audio.json", relativize_paths(info, out_dir))
    return info


def audio_markdown(info: dict) -> list[str]:
    audio = info["audio"]
    engine = info["engine"]
    return [
        "## Audio",
        "",
        f"- MIDI: `{info['midi']['path']}` ({human_size(info['midi']['bytes'])}, "
        f"conversion confidence {info['midi']['conversion'].get('confidence', '-')})",
        f"- WAV: `{info['wav']['path']}` ({human_size(info['wav']['bytes'])}, rendered by {engine['wav_engine']})",
        f"- MP3: `{info['mp3']['path']}` ({human_size(info['mp3']['bytes'])}, bitrate {info['mp3']['bitrate']}, "
        f"encoded by {engine['mp3_encoder']})",
        f"- Duration {audio['duration_s']} s, {audio['channels']} channels, {audio['frame_rate']} Hz",
        f"- SoundFont: `{engine['soundfont']}` (source: {engine['soundfont_source']}, {engine['soundfont_reason']})",
        f"- Peak: {info['wav'].get('peak')} (before normalization {info['wav'].get('peak_before')}, "
        f"target {engine.get('normalize_to') or 'disabled'}, source: {engine['normalize_source']})",
        *([f"- Note: {n}" for n in info.get("notes", [])]),
        "",
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description="Score → MIDI → WAV → MP3 using Python libraries")
    parser.add_argument("--input", required=True, help="Input score or MIDI")
    add_audio_args(parser)
    add_out_dir_arg(parser)
    parser.add_argument("--name", help="Output filename without extension")
    parser.add_argument("--json", action="store_true", help="Print JSON")
    args = parser.parse_args()

    ensure_runtime()
    slug = slugify(args.name or Path(args.input).stem)
    out_dir = ensure_music_dir(args.out_dir, slug)

    info = render_audio(
        Path(args.input),
        out_dir,
        slug,
        soundfont=args.soundfont,
        sample_rate=args.sample_rate,
        gain=args.gain,
        bitrate=args.bitrate,
        fade_out_ms=args.fade_out_ms,
        tail_seconds=args.tail_seconds,
        normalize_to=args.normalize_to,
        mp3_encoder=args.mp3_encoder,
        manifest=args.manifest,
    )

    if args.json:
        import json

        print(json.dumps(info, ensure_ascii=False, indent=2))
    else:
        print(f"MIDI: {info['midi']['path']}")
        print(f"WAV: {info['wav']['path']} ({info['audio']['duration_s']} s, {info['engine']['wav_engine']})")
        print(
            f"MP3: {info['mp3']['path']} ({human_size(info['mp3']['bytes'])}, "
            f"{info['engine']['mp3_encoder']})"
        )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

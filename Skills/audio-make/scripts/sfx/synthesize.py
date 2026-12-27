"""Resolve source files relative to the effect manifest, never to the output directory."""
from pathlib import Path

from msp_common import find_soundfont
from sfx.effects import RATE, fields, number, run_audio


def resolve(base, value, extensions):
    if not isinstance(value, str) or not value.strip():
        raise ValueError("expected a local file path")
    path = (base / Path(value).expanduser()).resolve()
    if not path.is_file() or path.suffix.lower() not in extensions:
        raise ValueError(f"expected an existing {'/'.join(extensions)} file: {path}")
    return path


def score(source, base, work):
    import tinysoundfont as ts
    from render_audio import _to_midi, render_wav

    fields(source, ["score", "soundfont", "tail_seconds"], "score")
    path = resolve(base, source["score"], [".mid", ".midi", ".abc", ".musicxml", ".xml", ".mxl"])
    font = (resolve(base, source["soundfont"], [".sf2", ".sf3"])
            if "soundfont" in source else find_soundfont())
    if not font:
        raise ValueError("no SoundFont found for score source")
    if path.suffix.lower() not in (".mid", ".midi"):
        from compose import load_score, save_score
        path = save_score(load_score(path), work / "source.musicxml")
    midi = work / "source.mid"
    _to_midi(path, midi)
    out = work / "source.wav"
    release = number(source.get("tail_seconds", 0.4), "tail_seconds", 0, 5)
    if max((event.t for event in ts.midi.load(str(midi))), default=0) + release > 30:
        raise ValueError("use a short score for an event sound (maximum 30 seconds)")
    render_wav(midi, out, font, sample_rate=RATE, tail_seconds=release, normalize_to=0.8)
    return out


def synthesize(source, base, work):
    if not isinstance(source, dict):
        raise ValueError("source must be an object")
    if not ("wav" in source or "score" in source):
        raise ValueError("expected a local wav or score source. Render synthesized layers to WAV before mixing")
    if "score" in source:
        path = score(source, base, work)
    else:
        fields(source, ["wav"], "WAV")
        path = resolve(base, source.get("wav"), [".wav"])
    with path.open("rb") as stream:
        data = stream.read(64 * 1024 * 1024 + 1)
    if len(data) > 64 * 1024 * 1024:
        raise ValueError("WAV exceeds 64 MiB")
    return run_audio(data, f"aresample={RATE}", wav=True)

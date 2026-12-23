#!/usr/bin/env python3
"""Render an event manifest to a checked stereo WAV and production report."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from msp_common import DEFAULT_OUT_DIR, ensure_runtime, slugify


def render(manifest, root, name=None):
    from sfx.effects import RATE, fields, process
    from sfx.mixer import mix
    from sfx.quality import finish

    manifest = manifest.expanduser().resolve()
    spec = json.loads(manifest.read_text(encoding="utf-8"))
    fields(spec, ["name", "notes", "tracks", "master"], "manifest")
    tracks = spec.get("tracks")
    if not isinstance(tracks, list) or not tracks:
        raise ValueError("tracks must be a non-empty list")
    title = name or spec.get("name", manifest.stem)
    if not isinstance(title, str) or not slugify(title, ""):
        raise ValueError("invalid effect name")
    slug = slugify(title)
    master = spec.get("master", {})
    fields(master, ["effects", "ceiling_dbtp", "target_lufs"], "master")
    root = root.expanduser().resolve()
    root.mkdir(parents=True, exist_ok=True)
    folder = root / slug
    wav, report = folder / f"{slug}.wav", folder / "Report.md"
    header = f"# Event sound — {slug}"
    if folder.is_symlink() or wav.is_symlink() or report.is_symlink():
        raise ValueError("refusing to replace a symlink")
    if folder.exists() and any(folder.iterdir()):
        if (not report.is_file() or not report.read_text(encoding="utf-8").startswith(header + "\n")
                or any(folder.glob("*.musicxml"))):
            raise ValueError("output directory already in use. Choose a different name or --out-dir")
        for track in tracks:
            source = track.get("source") if isinstance(track, dict) else None
            sample = source.get("wav") if isinstance(source, dict) else None
            if isinstance(sample, str) and (manifest.parent / Path(sample).expanduser()).resolve() == wav:
                raise ValueError("output WAV is also an input. Choose a different name or --out-dir")
    with TemporaryDirectory(prefix=".sfx-", dir=root) as tmp:
        work = Path(tmp)
        audio, timeline = mix(tracks, manifest.parent, work)
        audio = process(audio, master.get("effects", []))
        metrics = finish(audio, master, work / wav.name)
        lines = [header, "", f"Source manifest: `{manifest}`", "", str(spec.get("notes", "")),
                 "", "## Tracks", ""]
        for track in timeline:
            lines.append(f"- {track['name']} ({track['start_frame']} to {track['end_frame']} frames)")
        lines += ["", "## Final WAV", "", f"- `{wav.name}` · {RATE} Hz stereo PCM16",
                  f"- Duration {metrics['duration_ms']} ms",
                  f"- Maximum momentary loudness {metrics['momentary_max_lufs']} LUFS",
                  f"- True peak {metrics['true_peak_dbtp']} dBTP",
                  f"- Master adjustment {metrics['gain_db']} dB",
                  f"- Maximum absolute channel DC {metrics['max_dc']}",
                  *[f"- Warning: {item}" for item in metrics["warnings"]],
                  "", "## Listening", "", "Pending. Check attack, decay and repeated triggers in context.",
                  "", "## Production settings", "", "```json",
                  json.dumps(spec, indent=2, ensure_ascii=False, allow_nan=False), "```", ""]
        (work / report.name).write_text("\n".join(lines), encoding="utf-8")
        folder.mkdir(exist_ok=True)
        (work / wav.name).replace(wav)
        (work / report.name).replace(report)
    return {"wav": str(wav), "report": str(report), "tracks": timeline, **metrics}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, required=True, help="Event JSON manifest")
    parser.add_argument("--name", help="Override the effect name")
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR / "sfx", help="Output root")
    parser.add_argument("--json", action="store_true", help="Print machine-readable results")
    args = parser.parse_args()
    ensure_runtime()
    try:
        result = render(args.input, args.out_dir, args.name)
    except (ValueError, RuntimeError, OSError, subprocess.TimeoutExpired) as exc:
        parser.error(str(exc))
    if args.json:
        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(f"WAV: {result['wav']} ({result['duration_ms']} ms, "
              f"{result['momentary_max_lufs']} LUFS, {result['true_peak_dbtp']} dBTP)")
        print(f"Report: {result['report']}")
        for warning in result["warnings"]:
            print("Warning:", warning)


if __name__ == "__main__":
    main()

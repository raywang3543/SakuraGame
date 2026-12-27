#!/usr/bin/env python3
"""Fetch or load a score, arrange it, repair and engrave it, then export MIDI, WAV, MP3 and a report.

Three entry points
  # 1) Local ABC or MusicXML
  python3 "$S/scripts/pipeline.py" --input tune.abc --out-dir out --harmonize arpeggio
  # 2) Keyword search on thesession.org and music21
  python3 "$S/scripts/pipeline.py" --query "drowsy maggie" --source session --out-dir out
  # 3) List candidates
  python3 "$S/scripts/pipeline.py" --query "cooley's" --list
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from compose import add_compose_args, apply_ops, has_compose_ops, load_score, save_score  # noqa: E402
from fetch_score import add_fetch_args, fetch  # noqa: E402
from msp_common import (  # noqa: E402
    add_out_dir_arg,
    ensure_music_dir,
    ensure_runtime,
    human_size,
    music21_version,
    now_iso,
    relativize_paths,
    scoreproof_version,
    slugify,
)
from render_audio import add_audio_args, audio_markdown, render_audio  # noqa: E402
from repair_render import add_repair_args, repair_and_render, repair_markdown  # noqa: E402

# Keep six deliverable types. Multipage scores use multiple SVG files.
FINAL_OUTPUT_KINDS = ("musicxml", "svg", "mid", "wav", "mp3", "report_md")
REPORT_NAME = "Report.md"
OUTPUT_LABELS = {
    "musicxml": "Final score (MusicXML)",
    "svg": "Sheet music (SVG)",
    "mid": "MIDI",
    "wav": "WAV",
    "mp3": "MP3",
    "report_md": "Report",
}


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Score pipeline: retrieve, arrange, repair, engrave and render audio",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    source = parser.add_argument_group("Input (choose one)")
    source.add_argument("--input", help="Local score: .abc / .musicxml / .mxl / .mid")
    add_fetch_args(parser)
    add_compose_args(parser)
    add_repair_args(parser)
    add_audio_args(parser)
    add_out_dir_arg(parser)
    parser.add_argument("--name", help="Output filename without extension")
    parser.add_argument(
        "--keep-intermediates",
        action="store_true",
        help="Keep intermediate scores, JSON reports and PNG previews. By default only the six deliverable types remain",
    )
    parser.add_argument("--json", action="store_true", help="Print JSON")
    return parser


def _source_section(input_info: dict) -> list[str]:
    lines = ["## Source", ""]
    if input_info["mode"] == "local":
        lines += [f"- Local file: `{input_info['path']}` ({input_info['format']})", ""]
        return lines
    lines += [
        f"- Query: {input_info.get('query')}",
        f"- Source: {input_info.get('source')}  {input_info.get('url')}",
        f"- Title: {input_info.get('title')} · Type: {input_info.get('kind') or '-'} · "
        f"Key: {input_info.get('key') or '-'} · Meter: {input_info.get('meter') or '-'} · "
        f"Tempo: {input_info.get('tempo') or 'unspecified'}",
        f"- Retrieved score: {input_info.get('parts')} parts / {input_info.get('measures')} bars / "
        f"{input_info.get('notes')} notes (incorporated into the final score)",
    ]
    if input_info.get("setting_id"):
        lines.append(
            f"- Selected setting #{input_info.get('setting_id')} ({input_info.get('setting_count')} available, "
            f"contributor {input_info.get('setting_member') or 'unknown'})"
        )
    if input_info.get("license_note"):
        lines.append(f"- Rights: {input_info['license_note']}")
    lines.append("")
    return lines


def _arrangement_section(entries: list[dict]) -> list[str]:
    lines = ["## Arrangement", ""]
    if not entries:
        lines += ["No arrangement requested. Normalized part names and empty bars before repair and engraving.", ""]
        return lines
    lines += [f"Applied {len(entries)} operations in the following order.", ""]
    lines += [f"{i}. **[{e['op']}]** {e['detail']}" for i, e in enumerate(entries, 1)]
    lines.append("")
    return lines


def _outputs_section(report: dict, base_dir: Path) -> list[str]:
    def _size(path: str) -> int:
        target = Path(path)
        target = target if target.is_absolute() else (base_dir / target)
        return target.stat().st_size if target.exists() else 0

    lines = ["## Deliverables", "", "| Type | File | Size |", "| --- | --- | --- |"]
    for kind, path in report["outputs"].items():
        # The report is still pending, so show a dash for its size instead of 0 B.
        size = "—" if kind == "report_md" else human_size(_size(path))
        lines.append(f"| {OUTPUT_LABELS.get(kind, kind)} | `{path}` | {size} |")
    # Remaining score pages
    svg_files = report["repair"]["render"]["svg"]["files"]
    for page, path in enumerate(svg_files[1:], start=2):
        lines.append(f"| SVG (page {page}) | `{path}` | {human_size(_size(path))} |")
    lines.append("")
    return lines


def _notes_section(notes: list[str]) -> list[str]:
    if not notes:
        return []
    return ["## Notes", ""] + [f"- {n}" for n in notes] + [""]


def finalize_output(out_dir: Path, slug: str, report: dict, keep_intermediates: bool = False) -> dict:
    """Keep only deliverables in the track directory.

    Six files for a single-page score
      <name>.musicxml / <name>.svg / <name>.mid / <name>.wav / <name>.mp3 / Report.md
    Multipage scores have one SVG per page and one file of each other type.

    Remove source, arrangement, repair, step reports and preview intermediates after reporting.
    Redirect intermediate score references to the final score to avoid broken links.
    """
    import shutil

    final_score = out_dir / f"{slug}.musicxml"
    repaired = Path(report["outputs"]["repaired"])
    if final_score.resolve() != repaired.resolve():
        if keep_intermediates:
            shutil.copy2(repaired, final_score)
        else:
            if final_score.exists():
                final_score.unlink()
            repaired.replace(final_score)

    svg_files = [str(p) for p in report["repair"]["render"]["svg"]["files"]]
    report_md = out_dir / REPORT_NAME

    # Redirect intermediate score paths before cleanup.
    final_str = str(final_score)
    repair = report["repair"]
    repair["input"]["path"] = final_str
    repair["input"]["format"] = "musicxml"
    repair["repaired_score"] = final_str
    report["audio"]["source"] = final_str
    if report["input"].get("mode") == "retrieved":
        report["input"]["path"] = final_str
    if not keep_intermediates:
        # Omit the temporary PNG preview from the report.
        repair["render"]["png"] = None

    report["outputs"] = {
        "musicxml": final_str,
        "svg": svg_files[0],
        "mid": report["audio"]["midi"]["path"],
        "wav": report["audio"]["wav"]["path"],
        "mp3": report["audio"]["mp3"]["path"],
        "report_md": str(report_md),
    }

    # Write relative paths to keep the delivery portable.
    report_rel = relativize_paths(report, out_dir)
    md_lines = [
        f"# Score processing report for {slug}",
        "",
        f"Generated {report['generated_at']} · Tools: scoreproof {report['tools']['scoreproof']} / "
        f"music21 {report['tools']['music21']}",
        "",
        "> Deliverables include the final score, SVG sheet music, WAV, MIDI, MP3 and this report. "
        f"Score paths refer to the final score `{final_score.name}`."
        + (" Kept intermediate files with --keep-intermediates." if keep_intermediates else " Removed intermediate files."),
        "",
    ]
    md_lines += _source_section(report_rel["input"])
    md_lines += _arrangement_section(report_rel["arrangement"])
    md_lines += repair_markdown(report_rel["repair"])
    md_lines += audio_markdown(report_rel["audio"])
    md_lines += _outputs_section(report_rel, out_dir)
    md_lines += _notes_section(report_rel["notes"])
    report_md.write_text("\n".join(md_lines), encoding="utf-8")

    # Delete only generated intermediates. Preserve hidden files and all SVG pages.
    keep = {Path(p).resolve() for p in report["outputs"].values()}
    keep |= {Path(p).resolve() for p in svg_files}
    removed: list[str] = []
    if not keep_intermediates:
        for path in sorted(out_dir.iterdir()):
            if not path.is_file() or path.name.startswith("."):
                continue
            if path.resolve() in keep:
                continue
            if not (path.name.startswith(slug) or path.name == REPORT_NAME):
                continue
            path.unlink()
            removed.append(path.name)

    # Verify deliverables after cleanup.
    for kind in FINAL_OUTPUT_KINDS:
        target = Path(report["outputs"][kind])
        if not target.exists() or target.stat().st_size == 0:
            raise RuntimeError(f"Missing or empty deliverable: {kind} -> {target}")
    for path in svg_files:
        if not Path(path).exists() or Path(path).stat().st_size == 0:
            raise RuntimeError(f"Missing or empty SVG page: {path}")

    report["cleanup"] = {"kept_intermediates": keep_intermediates, "removed": removed}
    return report


def run(args) -> dict:
    notes: list[str] = []

    # 1) Input
    if args.input:
        source = Path(args.input).expanduser().resolve()
        if not source.exists():
            raise SystemExit(f"Input score not found: {source}")
        slug = slugify(args.name or source.stem)
        out_dir = ensure_music_dir(args.out_dir, slug)
        input_info = {"mode": "local", "path": str(source), "format": source.suffix.lstrip(".").lower()}
    else:
        fetched = fetch(args)
        if fetched.get("listed"):
            return fetched
        slug = fetched["slug"]
        source = Path(fetched["path"])
        # Reuse the directory containing the fetched source.
        out_dir = ensure_music_dir(args.out_dir, slug)
        input_info = {"mode": "retrieved", **{k: v for k, v in fetched.items() if k not in ("candidates", "out_dir")}}
        input_info["candidates"] = len(fetched.get("candidates") or [])
        notes += fetched.get("warnings", [])

    # 2) Arrange and check tempo markings
    from music21 import tempo as tempo_mod

    score = load_score(source)
    if not list(score.recurse().notes):
        raise SystemExit(f"No notes found after parsing {source}. Check the source format")
    arrangement: list[dict] = []
    if has_compose_ops(args):
        score, arrangement = apply_ops(score, args)
        if any(e["op"] == "harmonize" for e in arrangement):
            notes.append("Chords were selected heuristically. Listen to the arrangement before public use.")

    # Replace placeholder names such as MusicXML Part to avoid recurring scoreproof repairs.
    parts = list(score.parts)
    for index, part in enumerate(parts):
        if not part.partName:
            part.partName = "Melody" if len(parts) == 1 else f"Part {index + 1}"

    # Normalize even unchanged scores before repair and engraving.
    arranged_path = save_score(score, out_dir / f"{slug}.arranged.musicxml")
    if not list(score.recurse().getElementsByClass(tempo_mod.MetronomeMark)):
        notes.append("No tempo marking. Rendered at 120 BPM. Use --tempo to override.")

    # 3) Repair, report and render SVG via scoreproof
    repair = repair_and_render(arranged_path, out_dir, slug, args.page_size, args.png)

    # 4) Render MIDI, WAV and MP3 from the repaired score to match notation
    audio = render_audio(
        Path(repair["repaired_score"]),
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
    notes += audio.get("notes", [])

    outputs = {
        "source": str(source),
        "arranged": str(arranged_path),
        "repaired": repair["repaired_score"],
        "svg": repair["render"]["svg"]["files"][0],
        "mid": audio["midi"]["path"],
        "wav": audio["wav"]["path"],
        "mp3": audio["mp3"]["path"],
    }
    missing = [kind for kind in ("mid", "svg", "wav", "mp3") if not Path(outputs[kind]).exists()]
    if missing:
        raise RuntimeError(f"The pipeline did not produce required files: {', '.join(missing)}")

    report = {
        "generated_at": now_iso(),
        "slug": slug,
        "tools": {"scoreproof": scoreproof_version(), "music21": music21_version()},
        "input": input_info,
        "arrangement": arrangement,
        "repair": repair,
        "audio": audio,
        "outputs": outputs,
        "notes": notes,
    }
    # Name final outputs, rewrite paths, write the report, clean intermediates and verify.
    return finalize_output(out_dir, slug, report, keep_intermediates=args.keep_intermediates)


def _summary_lines(report: dict) -> list[str]:
    info = report["input"]
    lines = []
    if info["mode"] == "retrieved":
        lines.append(f"Source: {info.get('source')} {info.get('url')} ({info.get('title')})")
    else:
        lines.append(f"Source: local file {info['path']}")

    arrangement = report["arrangement"]
    lines.append(
        "Arrangement: " + (", ".join(e["op"] for e in arrangement) if arrangement else "none")
    )
    summary = report["repair"]["summary"]
    lines.append(
        f"Repair: status {summary['validate_status']}, {summary['issues']} issues, "
        f"{summary['fix_rules']} repair rules, confidence {summary['confidence']}, "
        f"note recall {summary['note_recall']}"
    )
    svg = report["repair"]["render"]["svg"]
    lines.append(f"Sheet music: {svg['files'][0]} ({svg['pages']} pages)")
    audio = report["audio"]
    lines.append(
        f"Audio: {audio['audio']['duration_s']} s · MIDI {human_size(audio['midi']['bytes'])} / "
        f"WAV {human_size(audio['wav']['bytes'])} / MP3 {human_size(audio['mp3']['bytes'])}"
    )
    lines.append(f"Report: {report['outputs']['report_md']}")
    cleanup = report.get("cleanup") or {}
    if cleanup.get("kept_intermediates"):
        lines.append("Intermediate files retained (--keep-intermediates)")
    else:
        lines.append(f"Removed {len(cleanup.get('removed', []))} intermediate files. Kept six deliverable types")
    for note in report.get("notes", []):
        lines.append(f"Note: {note}")
    return lines


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    ensure_runtime()

    if not args.input and not args.query:
        parser.error("Specify a local score with --input or search by keyword with --query")

    result = run(args)

    if result.get("listed"):
        if args.json:
            import json

            print(json.dumps(result, ensure_ascii=False, indent=2))
        else:
            from fetch_score import _print_candidates

            _print_candidates(result["candidates"])
        return 0

    if args.json:
        import json

        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print("\n".join(_summary_lines(result)))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

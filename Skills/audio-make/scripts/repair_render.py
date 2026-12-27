#!/usr/bin/env python3
"""Repair scores, report validation and export SVG notation with scoreproof.

Examples
  python3 "$S/scripts/repair_render.py" --input tune.abc --out-dir out --name my-tune --png
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from msp_common import (  # noqa: E402
    add_out_dir_arg,
    ensure_music_dir,
    ensure_runtime,
    human_size,
    log,
    music21_version,
    now_iso,
    relativize_paths,
    run_scoreproof_json,
    scoreproof_version,
    slugify,
    write_json,
)

SVG_MARKERS = ("<svg", "<path", "<g")


def add_repair_args(parser: argparse.ArgumentParser) -> None:
    group = parser.add_argument_group("Repair and engraving (scoreproof)")
    group.add_argument("--page-size", choices=["a4", "letter"], default="a4", help="Page size (default a4)")
    group.add_argument("--png", action="store_true", help="Also export a PNG preview for visual checks")


def _convert_to_musicxml(source: Path, destination: Path) -> dict:
    """Convert to MusicXML with the scoreproof Python API and collect note-level checks."""
    import scoreproof

    destination.parent.mkdir(parents=True, exist_ok=True)
    if destination.exists():
        destination.unlink()  # Clear stale output even when the path is explicit
    result = scoreproof.convert(str(source), str(destination))
    return result.to_dict()


def _render(source: Path, target: Path, fmt: str, page_size: str) -> dict:
    if target.exists():
        target.unlink()
    payload = run_scoreproof_json(
        ["render", str(source), "--to", fmt, "--page-size", page_size, "-o", str(target)]
    )
    files = [Path(f) for f in payload.get("files", [])]
    files = [f if f.is_absolute() else (target.parent / f) for f in files]
    files = [f for f in files if f.exists()]
    if not files and target.exists():
        files = [target]
    return {"pages": payload.get("pages", len(files)), "files": files}


def _svg_is_real(path: Path) -> bool:
    try:
        head = path.read_text(encoding="utf-8", errors="ignore")[:4000]
    except OSError:
        return False
    return all(marker in head for marker in SVG_MARKERS[:1]) and any(m in head for m in SVG_MARKERS[1:])


def repair_and_render(
    source: Path,
    out_dir: Path,
    slug: str,
    page_size: str = "a4",
    want_png: bool = False,
) -> dict:
    source = Path(source).expanduser().resolve()
    if not source.exists():
        raise SystemExit(f"Input score not found: {source}")

    repaired = out_dir / f"{slug}.repaired.musicxml"
    validate = run_scoreproof_json(["validate", str(source)])
    repair = _convert_to_musicxml(source, repaired)
    # Revalidate after repair to check for unresolved issues.
    validate_after = run_scoreproof_json(["validate", str(repaired)])

    svg_target = out_dir / f"{slug}.svg"
    svg = _render(repaired, svg_target, "svg", page_size)
    svg_files = svg["files"]
    svg_info = {
        "pages": svg["pages"],
        "files": [str(f) for f in svg_files],
        "sizes": [f.stat().st_size for f in svg_files],
        "valid": all(_svg_is_real(f) for f in svg_files) and bool(svg_files),
    }
    if not svg_info["valid"]:
        raise RuntimeError(f"SVG export did not contain valid sheet music: {svg_target}")

    png_info = None
    if want_png:
        png = _render(repaired, out_dir / f"{slug}.png", "png", page_size)
        png_info = {
            "pages": png["pages"],
            "files": [str(f) for f in png["files"]],
            "sizes": [f.stat().st_size for f in png["files"]],
        }

    report = {
        "generated_at": now_iso(),
        "tools": {"scoreproof": scoreproof_version(), "music21": music21_version()},
        "input": {"path": str(source), "format": source.suffix.lstrip(".").lower()},
        "repaired_score": str(repaired),
        "validate": validate,
        "validate_after": validate_after,
        "repair": repair,
        "render": {"page_size": page_size, "svg": svg_info, "png": png_info},
        "summary": {
            "validate_status": validate.get("status"),
            "issues": len(validate.get("issues") or []),
            "issues_after": len(validate_after.get("issues") or []),
            "fix_rules": len(repair.get("fixes") or []),
            "confidence": repair.get("confidence"),
            "note_recall": repair.get("note_recall"),
            "note_precision": repair.get("note_precision"),
            "irregular_bars": len(repair.get("irregular_bars") or []),
            "warnings": len(repair.get("warnings") or []),
        },
    }
    # Write report-relative paths and return absolute paths to callers.
    write_json(out_dir / f"{slug}.repair.json", relativize_paths(report, out_dir))
    return report


def _md_table(rows: list[list[str]], header: list[str]) -> list[str]:
    lines = ["| " + " | ".join(header) + " |", "| " + " | ".join("---" for _ in header) + " |"]
    for row in rows:
        lines.append("| " + " | ".join(str(cell) for cell in row) + " |")
    return lines


def repair_markdown(report: dict) -> list[str]:
    validate = report["validate"]
    validate_after = report.get("validate_after") or {}
    repair = report["repair"]
    svg = report["render"]["svg"]
    lines = [
        "## scoreproof repair and validation",
        "",
        f"- Input: `{report['input']['path']}` ({report['input']['format']})",
        f"- Repaired score: `{report['repaired_score']}`",
        f"- Before repair: {validate.get('status', 'unknown')}, {len(validate.get('issues') or [])} issues",
        f"- After repair: {validate_after.get('status', 'unknown')}, {len(validate_after.get('issues') or [])} issues",
        f"- Conversion confidence: {repair.get('confidence')}, note recall {repair.get('note_recall')}, precision {repair.get('note_precision')}",
        "",
    ]

    issues = validate.get("issues") or []
    if issues:
        lines += ["### Validation issues", ""]
        lines += _md_table(
            [[i.get("severity", "-"), i.get("check", "-"), i.get("detail", ""), i.get("count", "")] for i in issues],
            ["Severity", "Check", "Description", "Count"],
        )
        lines.append("")

    fixes = repair.get("fixes") or []
    if fixes:
        lines += ["### Applied repair rules", ""]
        lines += _md_table(
            [[f.get("rule", "-"), f.get("count", ""), f.get("description", "")] for f in fixes],
            ["Rule", "Count", "Description"],
        )
        lines.append("")

    losses = repair.get("expected_losses") or []
    if losses:
        lines += ["### Expected losses", "", "The target format cannot represent the following content.", ""]
        lines += [f"- {item}" for item in losses]
        lines.append("")

    irregular = repair.get("irregular_bars") or []
    if irregular:
        lines += ["### Irregular measures", ""]
        lines += [f"- {item}" for item in irregular]
        lines.append("")

    warnings = repair.get("warnings") or []
    if warnings:
        lines += ["### Warnings", ""]
        lines += [f"- {item}" for item in warnings]
        lines.append("")

    source, result = repair.get("source") or {}, repair.get("result") or {}
    if source or result:
        lines += ["### Score size comparison", ""]
        keys = ["parts", "measures", "notes", "duration", "tempos", "chord_symbols", "lyrics"]
        lines += _md_table([[k, source.get(k, "-"), result.get(k, "-")] for k in keys], ["Metric", "Source", "Result"])
        lines.append("")

    lines += ["### Sheet music (SVG)", ""]
    for path, size in zip(svg["files"], svg["sizes"]):
        lines.append(f"- `{path}` ({human_size(size)})")
    lines.append(f"- Pages: {svg['pages']} · Score content validation: {'Passed' if svg['valid'] else 'Failed'}")
    png = report["render"].get("png")
    if png:
        for path, size in zip(png["files"], png["sizes"]):
            lines.append(f"- Preview `{path}` ({human_size(size)})")
    lines.append("")
    return lines


def main() -> int:
    parser = argparse.ArgumentParser(description="Repair a score with scoreproof, generate a report and export SVG sheet music")
    parser.add_argument("--input", required=True, help="Input score (.abc / .musicxml / .mxl / .mid)")
    add_repair_args(parser)
    add_out_dir_arg(parser)
    parser.add_argument("--name", help="Output filename without extension")
    parser.add_argument("--json", action="store_true", help="Print JSON")
    args = parser.parse_args()

    ensure_runtime()
    slug = slugify(args.name or Path(args.input).stem)
    out_dir = ensure_music_dir(args.out_dir, slug)

    report = repair_and_render(Path(args.input), out_dir, slug, args.page_size, args.png)
    md_path = out_dir / f"{slug}.repair.md"
    md_path.write_text(
        f"# Repair and engraving report for {slug}\n\nGenerated {report['generated_at']}\n\n"
        + "\n".join(repair_markdown(relativize_paths(report, out_dir))),
        encoding="utf-8",
    )

    if args.json:
        import json

        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        summary = report["summary"]
        print(f"Repaired score: {report['repaired_score']}")
        print(
            f"Validation: {summary['validate_status']}, {summary['issues']} issues, "
            f"confidence {summary['confidence']}, note recall {summary['note_recall']}"
        )
        for path in report["render"]["svg"]["files"]:
            print(f"SVG: {path}")
        print(f"Report: {md_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

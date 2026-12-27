# scoreproof API and report fields

scoreproof (PyPI `scoreproof`, pinned to `0.2.0`) **repairs export defects**, **validates individual notes** and **renders notation**.
Dependencies include `music21>=10`, `verovio`, `typst` and `pretty_midi`. Use Python ≥3.12.

> Module `__version__` and `--version` report `0.1.0` while the PyPI release is `0.2.0`.
> Use the version in the report, taken from distribution metadata via `importlib.metadata`.

## Command line

Set `S` to the absolute directory of the audio-make skill and [prepare its environment](../SKILL.md#first-use). Use the same virtual environment for the CLI and Python API. The scripts call `sys.executable -m scoreproof`. In PowerShell, use `& "$S\scripts\.venv\Scripts\python.exe" -m scoreproof` with the same arguments.

```bash
P="$S/scripts/.venv/bin/python"
"$P" -m scoreproof validate  tune.abc --json          # Detect incomplete bars, range errors and export defects
"$P" -m scoreproof convert   tune.abc out.musicxml    # Convert and check each note
"$P" -m scoreproof convert   tune.abc --to midi
"$P" -m scoreproof render    out.musicxml --to svg -o out.svg --page-size a4 --json
"$P" -m scoreproof render    out.musicxml --to png -o out.png
"$P" -m scoreproof render    out.musicxml --to wav -o preview.wav    # Built-in preview, separate from skill WAV production
"$P" -m scoreproof inspect   out.musicxml --bars 1-8
"$P" -m scoreproof transpose out.musicxml --key "Bb major"
"$P" -m scoreproof extract   score.mxl --each-part
"$P" -m scoreproof formats                                    # Unsupported features by format
```

Keep these constraints in mind.

- **Use CLI `render` for SVG/PNG/PDF/WAV.** The Python function `convert()` supports only
  `musicxml, mxl, midi, abc, mei, humdrum`. Passing `to="svg"` raises `ScoreError: Unknown format 'svg'`.
- `render --json` returns `{"output", "pages", "files": [...]}`. Multiple pages produce several `files` entries.
- Default output uses a fresh name beside the input. An explicit output path allows overwriting. Scripts remove stale outputs before conversion for clarity.
- Add `--json` to any command for machine-readable results.

## Python API

```python
from scoreproof import convert, load, detect_format, FORMATS

result = convert("song.musicxml", "song.mid")
data = result.to_dict()      # Dictionary consumed by the scripts
```

`convert(source, destination=None, to=None, source_format=None) -> ConversionResult`
`ConversionResult` exposes `software` and `to_dict()`.

## `to_dict()` report fields

| Field | Meaning |
| --- | --- |
| `confidence` | `exact` / `high` / `medium` / `low` |
| `note_recall` / `note_precision` | Note-level round-trip comparison. 1.0 means lossless |
| `fixes` | Applied repairs as `[{rule, count, description}]` |
| `expected_losses` | Unsupported features such as MIDI loss of lyrics, chord symbols, dynamics, slurs and layout |
| `irregular_bars` | Irregular measures |
| `warnings` | Warnings |
| `source` / `result` | Compare `parts, measures, notes, duration, lyrics, chord_symbols, dynamics, tempos` |
| `software` | Underlying music21 version |

`validate --json` returns `{"file", "status", "issues": [{severity, check, detail, count}]}`.
Common `status` values are `clean` and `repaired`.

## Usage in this skill

`scripts/repair_render.py` uses the following **intermediate filenames**. During cleanup `pipeline.py` names the repaired score
`<name>.musicxml` and the report `Report.md` and removes other intermediates. See Six deliverable types in SKILL.md.

1. Run `validate --json` and record issues.
2. Run `convert()` to produce `<name>.repaired.musicxml` and obtain note checks.
3. Run `render --to svg` for `<name>.svg` and optionally `--to png` for preview.
4. Require `<svg` and either `<path` or `<g` in the SVG. Fail on empty notation.
5. Write `<name>.repair.json` and the Markdown excerpt.

The audio step (`scripts/render_audio.py`) uses the same `convert()` for repaired MusicXML to MIDI,
so MIDI `confidence` is also recorded in `<name>.audio.json`.

**Repeat** `validate --json` on `<name>.repaired.musicxml` after repair (reported as `validate_after`).
Compare issue counts (`summary.issues` / `summary.issues_after`). Disclose unresolved issues.

The pipeline first writes normalized MusicXML with part names and empty measures filled in.
This avoids repeated repairs triggered by the `"MusicXML Part"` placeholder.

**MIDI export expands repeats.** In scores with `|:` and `:|` the note count and duration grow with repetitions
as indicated in the score.

## Limitations

- Export native Sibelius, Dorico, Finale or MuseScore files to MusicXML first.
- MIDI cannot carry chord symbols, lyrics or layout. `expected_losses` lists format limitations.
- Despite available hosted MCP and web upload options this skill **uses only the local package** and never uploads user scores.

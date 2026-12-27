# Troubleshooting

If a command fails, use the optional diagnostic from [first use](../SKILL.md#first-use). Add `--full` only when checking corpus and network access.

```bash
P="$S/scripts/.venv/bin/python"
"$P" "$S/scripts/env_check.py"
```

`FAIL` blocks the selected workflow. The default checks both music and event sounds. Use `--mode score` for music or `--mode sfx` for unscored effects. Missing FFmpeg blocks event sounds. For music alone it produces a warning when `lameenc` works. If both encoders are unavailable, the music check fails.

## Environment

| Symptom | Cause | Action |
| --- | --- | --- |
| Missing interpreter or `ModuleNotFoundError` | Missing environment or dependencies | Run `python3.12 -B "$S/scripts/setup_env.py"` and retry |
| Cannot install `scoreproof` / `music21` | Python < 3.12 | `setup_env.py` finds Python ≥3.12 and installs `requirements.txt` with pip in the local venv |
| `No GM SoundFont found` | Missing `.sf2/.sf3` in `assets/soundfonts/` | Download locally via `python3.12 -B "$S/scripts/setup_env.py"` or set `export MSP_SOUNDFONT=/path/to.sf2` |
| `tinysoundfont unavailable` | Incomplete dependencies | `python3.12 -B "$S/scripts/setup_env.py"` |
| `MP3 encoding failed` | Neither lameenc nor usable ffmpeg | `python3.12 -B "$S/scripts/setup_env.py"` or `export MSP_FFMPEG=/path/to/ffmpeg` |
| Missing dependencies after moving | `scripts/.venv` launchers contain old absolute paths | Rebuild with `python3.12 -B "$S/scripts/setup_env.py" --force-venv` from the project root |
| Slow initial music21 search | Corpus indexing | Allow tens of seconds initially. Later queries use cache |
| `../…` or broken report paths | Paths are relative to the report. External inputs or banks use `../…` | Moving output alone breaks external paths. Regenerate with `--out-dir` at the final location |
| Absolute paths in report | Old scripts | Update and rerun for relative paths |

## Export and rendering

| Symptom | Cause | Action |
| --- | --- | --- |
| Missing or empty WAV/MP3 | Overlooked rendering or encoding failure | Scripts require nonempty files for both. Inspect the error |
| MP3 slightly longer than WAV | LAME padding | Tens of milliseconds are normal |
| WAV longer than notation | Expanded MIDI repeats (`\|:` `:\|`) or `--tail-seconds > 0` | Expected. Set tail to zero for default behavior |
| Silent audio or near-zero peak | SoundFont/channel mismatch or low `--gain` | Use standard GM in `assets/soundfonts/` or increase `--gain` |
| Empty SVG | Failed rendering | Scripts require `<svg` and `<path` or `<g>`. Inspect with `--png` |
| `ScoreError: Unknown format 'svg'` | Python `convert(..., to="svg")` | Use the [virtual environment's render command](scoreproof.md#command-line) for SVG/PNG/WAV |
| Doubled length or misalignment | Flat parts exported directly | Scripts use `makeMeasures` and preserve part structure |
| Empty accompaniment | Rebuild lost flat notes when copying measures | Preserve the fix copying all top-level elements |
| Longer audio and doubled notes | MIDI repeats (`\|:` `:\|`) | Check visible repeat signs. This is expected |
| Slow audio | No marking gives 120 BPM, especially slow in 6/8 | Fetched tunes receive `Q:` by form. For local files set `--tempo` |
| Remaining issues after repair | Irregular source measures or similar | Check `issues_after` and confirm acceptability before delivery |
| Recurring `name_parts` repair | Placeholder `"MusicXML Part"` | Pipeline supplies part names. Do likewise in custom workflows |
| `ModuleNotFoundError: No module named 'pyaudioop'` | Python 3.13+ removed `audioop` and pydub 0.25.1 declares no dependencies | `requirements.txt` includes `audioop-lts; python_version >= "3.13"`. Does not apply on 3.12 |
| One very tall SVG | Verovio paginates PNG/PDF only here | Compare `<g class="measure">` count with bars and print via PNG/PDF |

## Search

| Symptom | Cause | Action |
| --- | --- | --- |
| `Could not find a work that met this criterion` | Search entry parsed with `corpus.parse(path)` | Prefer the result's `entry.parse()` as implemented |
| `No tunes found for` | Narrow query or wrong source | Use `--list`, switch `--source session` / `corpus` or broaden `--type` |
| `Unknown tune type … Assuming meter 4/4` | Missing mapping | Confirm meter and override with `--meter` |
| `--setting` out of range | Limited settings | Check `settings` count first |

## Composition

| Symptom | Cause | Action |
| --- | --- | --- |
| `--to-key` reports `is not a supported accidental type` | Missing quotes or invalid format | Use `--to-key "G major"` or `--transpose` |
| `--form` fails | Missing `--section-bars` | Provide both or use `--sections` |
| Awkward rhythm after `--meter` | Meter changes rebar existing rhythms | Rewrite idiomatically by hand as needed |
| Unsatisfactory chords | Heuristic selection | Change `--chord-per-bar`, accompaniment pattern or chords manually |

## If problems persist

Retain `--json` output and `Report.md` and add `--keep-intermediates` to preserve intermediate files
(`<name>.repair.json` / `.audio.json` / `.source.abc` / `.arranged.musicxml` / `.repaired.musicxml` and others).
They capture actual arguments and scoreproof checks at each step in greater detail than the terminal summary.

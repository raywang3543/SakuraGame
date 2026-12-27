---
name: audio-make
description: Design game and UI effects with original PlinkFX recipes, WAV samples, optional scored layers and multitrack mixing. Study reference scores before composing original music unless instructed otherwise. Listen to, score, and report on each track without automatically reworking low scores. Supports game BGM, full soundtracks, exploration and boss music, looping, adaptive layers, reviews, music21 and thesession.org searches, accompaniment, transposition, and conversion of ABC, MusicXML, or MIDI to audio and notation.
---

# Game music and sound effects (audio-make)

Set `S` to the absolute directory containing this `SKILL.md`. Run commands from the selected project root. The virtual environment, scripts and bundled assets belong to `S`. The default output is `Tools/Agent/audio-make/` under the working directory. Follow the host's temporary workspace rules and pass `--out-dir` for other destinations. Resolve repository guides and PlinkFX from the project root. Never search parent directories.

For music, turn a description or score into six deliverable types — **final MusicXML, SVG sheet music, WAV, MIDI, MP3, and Report.md**. By default, the pipeline removes source, arranged, and repaired intermediates and per-step JSON reports before completion.

For event effects, use the [independent stereo WAV pipeline](#create-event-sounds). It produces a WAV and a production report. All score setup, arrangement, six-file delivery and music review rules below apply to music.

## Choose the task and music guides

**Music production requires listening and scoring.** For composition, accompaniment, adaptation, rearrangement, and music refinement, [listen to and score each track](references/game-music/08-quality-review.md) once. Deliver the current version and verdict. A low score does not trigger automatic rework. If listening is impossible, disclose the gap without estimating a score. Exclude search alone, format-only conversion, mechanical parameter changes, and event effects from track scoring.

**Use this skill independently.** The skill directory contains its standards and instructions. Work from requirements, assets, and parameters supplied by the user or caller. Avoid searching or rewriting unrelated project files.

**Study references before original composition by default.** For regular compositions, new melodies, game music, or full soundtracks, follow [original composition](#compose-an-original-score-from-a-description) without waiting for a separate search request. Read the relevant game guides for game music. Skip references if explicitly requested and use only local sources for offline work.

**Search PlinkFX first for new event sounds by default.** Follow [event sound creation](#create-event-sounds) separately for clicks, pickups, jumps, collisions, and similar effects without waiting for a search request. Skip reference score searches for effects. Skip composition for direct reuse or conversion of existing audio.

Use the direct workflows for search alone, accompanying an existing melody, theme-preserving adaptations, conversion, and specified parameter changes. For plans, analysis, reviews, or candidates alone, answer without generating or modifying works. For music review alone, follow guide 08 and give the verdict in the reply. Require all six deliverables only for actual score production and rendering.

Combine guides as needed. All paths are relative to this skill.

| Task | Guides and actions |
| --- | --- |
| Original game music, rearrangement, project scoring, full OST | Extract scene requirements with [01 Workflow](references/game-music/01-design-workflow.md). For original work, study references with 07. Write using [02 Composition](references/game-music/02-composition-theory.md) and [05 Orchestration](references/game-music/05-orchestration.md), then review with 08. |
| Town, exploration, stealth, puzzles, and similar scenes | Read [03 Scenes](references/game-music/03-scene-recipes.md) and select by player action. |
| Encounters, bosses, chases, battle phases | Read [04 Battle](references/game-music/04-battle-music.md). Check the first five seconds of active combat. |
| Loops, synchronized layers, state changes | Read [06 Adaptive music](references/game-music/06-adaptive-music.md). Distinguish scored behavior from engine recommendations. |
| Original compositions, reference study, adaptations retaining a theme | Read [07 Score study](references/game-music/07-score-study.md). Distinguish independent writing from retaining original material. |
| Producing, reviewing, or delivering music | Read [08 Listening and scoring](references/game-music/08-quality-review.md), consulting other guides for specific issues. |

For game music, complete an internal design brief using scene descriptions and research. Natural language is sufficient. No mandatory configuration or step-by-step approval is needed. `--manifest` controls only SoundFont selection and peak targets. For a full OST, share research, establish an original theme, then write, render, and review each track.

For fully orchestrated sources, default to `pipeline.py --input`. Avoid duplicate `--harmonize`, `--vary`, introductions, endings, or rewriting protected parts. After rendering, listen and score according to 08. Append to the existing `Report.md`, preserving technical results and all six deliverable types. Multipart scores can support layering designs. The music pipeline renders a full mix without automatic WAV stem export or in-engine switching.

## Pipeline

For original work, select and study references and compare candidates outside the pipeline. Pass only the independently written score to `pipeline.py --input`. For existing works, use `--input` for local files or `--query` to retrieve the source score. The pipeline never infers intent from filenames.

```text
Local score
    ↓
compose.py (arrange with music21)
    ↓ .arranged.musicxml
repair_render.py (scoreproof repair, report and SVG)
    ↓ .repaired.musicxml + .svg + report
render_audio.py (MIDI → tinysoundfont → WAV → lameenc → MP3)
    ↓
pipeline.py (finalize_output)
    Rename the repaired score to <name>.musicxml and the report to Report.md.
    Remove intermediates and validate the six deliverable types.
```

Render audio from the **repaired** score so playback matches the notation. Deliver that score as `<name>.musicxml`.

## Portability

The score rendering pipeline requires **only Python and pip packages**. Only effect tracks synthesized with PlinkFX need its built CLI and Node. Normal rendering requires no system fluidsynth, ffmpeg, or brew commands. It avoids machine-specific paths like `~/Library`, `~/.fluidsynth`, and `/usr/share/sounds`. Use skill-local SoundFonts or `MSP_SOUNDFONT`.

| Stage | Implementation | Details |
| --- | --- | --- |
| WAV | `tinysoundfont` | Load the SoundFont in process and render by MIDI event timing. |
| MP3 | `lameenc` | Encode PCM in process. Fall back to `pydub` and the binary bundled with `imageio-ffmpeg`. |
| SoundFont | `assets/soundfonts/basic/GeneralUser-GS.sf2` | Default bank travels with the skill directory. If missing, `setup_env.py` downloads it. Put optional banks in `assets/soundfonts/advanced/`. |

To move machines, copy the skill directory, run `python3 "$S/scripts/setup_env.py"`, then `python3 "$S/scripts/env_check.py"`. Exclude `scripts/.venv` from the copy because it contains absolute paths. Let setup recreate it.

## Check the virtual environment before every script

`ensure_runtime()` switches to `scripts/.venv` when the current interpreter is too old or dependencies are missing. If the environment is absent, the script exits with code 2 without recreating it. Run this check from the project root first.

```bash
test -x "$S/scripts/.venv/bin/python" || python3 "$S/scripts/setup_env.py"
python3 "$S/scripts/env_check.py"   # Optional check of interpreter, dependencies, engines and bank
```

For `Runtime requirements not met`, run `setup_env.py` before retrying the original script. If the skill moved with an old environment, run `python3 "$S/scripts/setup_env.py" --force-venv`. Setup detects existing SoundFonts and skips unnecessary downloads.

## First use

```bash
python3 "$S/scripts/setup_env.py"          # Create a Python 3.12 venv, install dependencies and download the default bank
python3 "$S/scripts/env_check.py" --full   # Check Python, packages, WAV, SoundFont, MP3, corpus and API
```

Use `python3 "$S/scripts/pipeline.py"` for scripts and `"$S/scripts/.venv/bin/python"` for direct `music21` imports. Both scoreproof and music21 ≥10 require Python ≥3.12.

Setup defaults to Python 3.12. Override with `setup_env.py --python 3.13`. The setup script creates `scripts/.venv` with Python's `venv` and installs [requirements.txt](requirements.txt) with the environment's pip. Rerun setup after changes to the dependency list. Python 3.13 and 3.14 also work. The version-specific `audioop-lts` dependency in `requirements.txt` supplies the `audioop` shim required by pydub 0.25.1 on 3.13+.

## Search sources

Treat requests to search the skill's music library as searches of the **built-in music21 corpus**. Explicitly pass `--source corpus`. This is a caller convention. The script needs the flag.

## Create event sounds

1. **Search for a matching effect.** Use the trigger, material, and desired feedback to search by category and English keywords with PlinkFX MCP `list_sounds` (`category`, `query`) or the installed CLI. If no exact match exists, broaden categories, try synonyms, or seek separate attack, body, and tail references.
2. **Extract useful characteristics.** Inspect the closest candidate's recipe and measurements with `show_sound(name="coin-soft")` and `measure_sound(sound="coin-soft")` or CLI equivalents. Substitute the chosen name. Account for trigger frequency. For repeated coin pickups, for example, study a quick rising pair of notes and shorten the tail to reduce overlap. Names or descriptions alone are insufficient.
3. **Design independent layers.** Follow [Event sound mixing](references/event-sounds.md). Choose original PlinkFX recipes for synthesized attacks, sweeps, textures and tails, permitted local WAVs for sampled detail and optional original short scores or MIDI for pitched accents. Combine only the layers needed. Keep catalogue presets and their renders as references. Do not convert synthesized or sampled layers to MIDI.
4. **Mix and render.** Write an event JSON manifest and run `python3 "$S/scripts/sfx/pipeline.py" --input <event.json> --name <effect>`. Edit timing, pitch, speed, balance and effects in the manifest and rerender as needed. A scored layer may use the existing score tools for arrangement first. Keep music on `scripts/pipeline.py`.
5. **Review the final WAV.** Inspect stereo loudness, true peak, timing and warnings in `Report.md`. When available, compare the mono fold-down with PlinkFX `measure <output.wav> --like <reference>` and run `check <output.wav> --cat <category>`. Listen at the event cadence. Check attack, overlap, tail and mix with gameplay. Resolve problems and repeat. Record sources, reference characteristics and original decisions in manifest `notes`. Update the listening section after the last render and disclose any missing checks.

For a soft coin pickup, try `list_sounds(category="pickup", query="coin")`, then inspect a chosen recipe and measurements. CLI equivalents include `list pickup`, `show coin-soft`, and `measure coin-soft --json`. Respect explicit source restrictions and requests to skip references. If references are unavailable, record the limitation and design from the brief with available sources.

## Compose an original score from a description

1. **Set goals and find scores.** Define research questions from purpose, mood, duration, and performance limits. Follow [07 Score study](references/game-music/07-score-study.md) and read supplied materials first. Otherwise search, filter, and fetch scores with `fetch_score.py`. Titles alone are insufficient.
2. **Study techniques and select a theme.** Use `study_score.py` or readable notation to cite specific bars. Compare rhythm, harmony, parts, and form across pieces. Record applicable techniques in the design brief. Independently draft different themes and compare by listening under 07 before expanding bass, sections, and orchestration.
3. **Write and render independently.** Start with an empty `music21` score and write new MusicXML part by part. New ABC is suitable for a single melody. Use `pipeline.py --input` and add parameters only if the new score needs accompaniment or other processing. Never pass off variations, transpositions, splices, or reinstrumentation of retrieved scores as original.
4. **Compare, listen, and score.** Compare the final score with references under 07. Listen, score each criterion, and update `Report.md` under 08. Note retrieval limits. Flag overly similar passages and risks. Never deliver a work that maps phrase by phrase to a reference as independently original.

Run from the project root with the completed multipart source.

```bash
python3 "$S/scripts/pipeline.py" --input original.musicxml --name original
```

## Three ways to work with an existing score

```bash
# 1) Local score (.abc / .musicxml / .mxl / .mid)
python3 "$S/scripts/pipeline.py" --input tune.abc --name my-tune

# 2) Search by keyword (default order is thesession.org, then the music21 corpus)
python3 "$S/scripts/pipeline.py" --query "drowsy maggie" --source session
python3 "$S/scripts/pipeline.py" --query "bach" --source corpus --limit 5 --pick 0

# 3) List candidates without writing files
python3 "$S/scripts/pipeline.py" --query "cooley's" --list

# Change the output root while keeping subdirectories with --out-dir "$WORK"
# Keep intermediates for debugging with --keep-intermediates
```

Common combinations include the following.

```bash
# Transpose to A major, add arpeggios, introduction and ending, and request a PNG
python3 "$S/scripts/pipeline.py" --input tune.abc \
  --to-key "A major" --harmonize arpeggio --intro 1 --outro 1 --png

# Extract bars 1–8, switch to violin and increase tempo
python3 "$S/scripts/pipeline.py" --input tune.abc \
  --bars 1-8 --instrument Violin --tempo 132

# Join two pieces into a suite
python3 "$S/scripts/pipeline.py" --input a.abc --append b.abc --suite-title "Set"
```

Individual scripts include `fetch_score.py` for retrieval, `compose.py` for arrangement, `repair_render.py` for repair, SVG, and reporting, and `render_audio.py` for MIDI/WAV/MP3. Each supports `--json` and `--help`. **Only `pipeline.py` finalizes outputs.** Set individual scripts' `--out-dir` to a temporary location when debugging to keep intermediates out of final delivery.

## Game music SoundFonts and peak alignment

Banks affect style, timbre, and raw loudness. Align peaks as needed and check perceived loudness separately.

### Select a SoundFont by genre

| Game or scene | Recommended bank | Reason |
| --- | --- | --- |
| General, mixed styles, undecided | `FluidR3 GM` (~148 MB, MIT) | Warm piano, rich strings, balanced instruments |
| Retro, pixel art, 8–16 bit | `TimGM6mb` (6 MB), SC-55-style SF2 | Compact vintage sound |
| JRPG, anime, J-pop | `SGM_V2_01.sf2` (~97 MB) | Tuned for Japanese pop and game timbres |
| Rock, action, shooter | `Arachno SoundFont - Version 1.0.sf2` (~148 MB) | Punchy dynamics from classic game MIDI sounds |
| Epic, fantasy, full orchestra | `Timbres of Heaven` (~430 MB), `MuseScore General` | Detailed strings and orchestral textures |
| Limited resources or fast iteration | `GeneralUser-GS.sf2` (~31 MB, default) | Fast loading, many GS variations |

Under `assets/soundfonts/`, keep only the default `GeneralUser-GS.sf2` in `basic/`. Put additional banks like `FluidR3_GM_GS`, `TimGM6mb`, `SGM_V2_01`, and `Arachno` in `advanced/`.

Specify `--soundfont "assets/soundfonts/advanced/<filename>.sf2"`, quoting spaces, or use a bare filename such as `--soundfont TimGM6mb.sf2` to search advanced before basic. Use `MSP_SOUNDFONT` across runs. **Adding files to advanced alone never switches banks.** Select explicitly or through manifest inference. Only `.sf2` and `.sf3` are supported. Kontakt and SFZ are unsupported.

### Optional manifest inference

If the caller provides configuration, pass it via `--manifest` to infer bank and normalization. Otherwise skip configuration discovery.

```bash
python3 "$S/scripts/pipeline.py" --input level1.mid --name level1 \
  --manifest manifest.json
```

Explicit audio settings take precedence within the manifest.

```json
{
  "audio": {
    "soundfont": "TimGM6mb.sf2",
    "normalizeTo": 0.89
  }
}
```

Without explicit audio settings, infer from project tags, preferring `artStyle` over `genre`. Examples include `pixel` → `TimGM6mb`, `anime` → `SGM_V2_01`, `action`/`shooter` → `Arachno`, `rpg` → `SGM_V2_01`, and `casual`/`puzzle` → `GeneralUser-GS`. Matching tags select normalization at `0.89`. If the inferred file is absent from both SoundFont directories, fall back to the default bank.

**Priority from highest to lowest** is CLI `--soundfont` / `--normalize-to`, explicit manifest `audio`, tag inference, `MSP_SOUNDFONT`, then `basic/GeneralUser-GS.sf2`. Verify origins in `audio.engine.soundfont_source` and `normalize_source`.

### Peak normalization

Raw peaks can vary sevenfold (measured SGM_V2_01 at 0.067 and Arachno at 0.468), causing abrupt volume changes across levels. Use `--normalize-to` for consistent WAV peaks.

```bash
# Normalize BGM to 0.89, leaving 11% headroom
python3 "$S/scripts/pipeline.py" --input level1.mid --name level1 \
  --soundfont "assets/soundfonts/advanced/SGM_V2_01.sf2" \
  --normalize-to 0.89 --tail-seconds 0
```

- Range 0–1. Recommended `0.89`. Default `0` disables normalization.
- Check `audio.wav.peak_before`, `peak`, and target `audio.engine.normalize_to`.
- Normalize before writing the WAV. MP3 encoding from it may shift peaks. Aligned peaks do not guarantee equal perceived loudness. The pipeline performs no LUFS matching.
- `--gain` controls synthesizer volume and dynamics. `--normalize-to` scales the final waveform. Both can be used together. Use the latter to align peaks.
- `--fade-out-ms` affects MP3 after normalization and leaves WAV peaks unchanged.
- Use `--tail-seconds 0` (default) for loops. This only disables the extra tail. Check WAV frame counts and listen across the seam under 06 before claiming seamless playback.

## Arrangement options

| Category | Parameters | Effect |
| --- | --- | --- |
| Basic | `--transpose +2` / `--to-key "G major"` / `--octave -1` | Transpose by semitones, interval, key, or octave |
| Basic | `--tempo 132` / `--tempo-scale 1.15` | Set or scale tempo |
| Basic | `--meter 3/4` | Rebar without changing pitch or duration |
| Basic | `--bars 1-8` | Extract bars, also `5-` or `-16` |
| Basic | `--instrument Violin` | Change instrument, optionally for one part with `--instrument-part N` |
| Harmony | `--harmonize block\|arpeggio\|alberti\|waltz\|bass` | Add chord symbols and accompaniment |
| Harmony | `--chord-per-bar 2` / `--accompaniment-instrument "Acoustic Guitar"` | Chord density and instrument |
| Variation | `--vary ornament\|rhythm\|motif\|octave` (repeatable) | Neighbor notes, subdivision, motif transformations, octave doubling |
| Variation | `--vary-density 0.4` / `--seed 42` | Density and reproducible seed |
| Variation | `--motif-bars 2` / `--motif-transforms sequence,inversion,retrograde` | Motif length and transformation sequence |
| Structure | `--intro N` / `--outro N` | Intro and ending length in bars |
| Structure | `--form AABA --section-bars 4` / `--sections "1-8,9-16"` | Reorder and repeat sections |
| Structure | `--append b.abc c.abc --suite-title "Set"` | Assemble a suite |

The fixed order is `append → sections → meter → transpose → tempo → instrument → vary → harmonize → intro → outro`. Order matters. Extracting before transposing, for instance, changes the log. See [arrangement options](references/compose-ops.md) for semantics, limits, and examples.

## Six deliverable types

Each piece goes in its own `<name>/` directory. Set the root with `--out-dir`, resolving relative paths from the command's working directory. Otherwise use the returned path. The caller selects and integrates deliverables.

Finalization renames the repaired score and report and **removes all intermediates**. A single-page score leaves exactly six files.

| File | Contents |
| --- | --- |
| `<name>.musicxml` | Final score after scoreproof repair, shared by audio and notation |
| `<name>.svg` | Sheet music engraved by Verovio, one SVG per page |
| `<name>.wav` | tinysoundfont 16-bit stereo audio without an extra tail by default |
| `<name>.mid` | MIDI converted from the validated final score by scoreproof |
| `<name>.mp3` | lameenc MP3 at 192k by default. Select pydub + ffmpeg with `--mp3-encoder ffmpeg`. |
| `Report.md` | Sources, arrangement, repairs, confidence, audio settings, and deliverables |

**Multipage scores** require `<name>.svg`, `<name>-2.svg`, and so on. Each other type has one file. The report lists every page. Keep all pages for complete notation.

Cleanup removes `<name>.source.abc/.musicxml`, `<name>.arranged.musicxml`, the intermediate `<name>.repaired.musicxml`, per-step `<name>.repair.json`, `.audio.json`, `.report.json`, `.repair.md`, `.compose.json`, and `--png` previews. Use `--keep-intermediates` for diagnostics. Final MusicXML and Report.md are still produced.

Report paths are relative to the report directory. Sibling files use filenames alone. Moving the directory can break links to external inputs and SoundFonts. Terminal summaries and `--json` use absolute paths.

## Before delivery

1. **Completeness.** `pipeline.py` checks each file exists and is nonempty after cleanup. Never claim completion after failure. Check the six files and any extra SVG pages.
2. **Real notation.** Require `Score content validation: Passed` under Sheet music (SVG) in `Report.md`. For a visual check use `--png --keep-intermediates`, open the previews, then remove diagnostic files before delivery.
3. **Confidence and revalidation.** Check `repair.confidence` (`exact`, `high`, `medium`, `low`), `note_recall`, `repair.summary.issues`, and `issues_after` in the report or JSON. Disclose confidence below `high` or outstanding issues.
4. **Duration.** MIDI export expands repeats. Audio can legitimately be longer than written notation with `|:` and `:|`.
5. **Tempo.** Retrieved scores get a typical `Q:` by form. Local scores with no tempo render at 120 BPM with a report note. Override with `--tempo`.
6. **Harmony.** When using `--harmonize`, disclose heuristic chord selection and listen for compatibility with the melody.
7. **Rights.** Rights vary by piece in thesession.org and music21. Remind users to verify them before publication.
8. **Engine.** The Audio section or `audio.engine` lists the actual WAV engine (tinysoundfont), MP3 encoder (lameenc or pydub+ffmpeg), and SoundFont path. Disclose any ffmpeg fallback.
9. **Paths.** Open all six deliverable types relative to `Report.md`.
10. **Music review.** Under 08 check listening coverage, scores, evidence, and verdict for each track. State evidence gaps. Technical checks cannot replace listening.

## Known limits and troubleshooting

- **SoundFont redistribution.** Redistribution terms for GeneralUser GS have not been confirmed. The upstream repository lacks a LICENSE file according to the skill notes. Setup can download the bank to `assets/soundfonts/basic/` as needed. Check authorization before bundling it for others.
- **MP3 fallback.** Default `lameenc` runs in process. If unavailable, use `pydub` with ffmpeg from `imageio-ffmpeg`, then PATH. Every path requires nonempty output or raises an error.
- **Broken system ffmpeg.** A missing `libx265.215.dylib` previously caused a local crash. The script probes with `-version`. Default lameenc normally avoids this path.
- **Tail.** With `--tail-seconds 0`, WAV length still depends on MIDI events and rendering blocks. Set 1–2 extra seconds for natural decay and expect a slightly longer file.
- **Flat parts.** MusicXML round trips can double their duration. Run `makeMeasures` on synthesized parts before export. Preserve structure when rebuilding and avoid mixing measures with flat elements.
- **ABC body only.** Infer meter from tune type, convert keys such as `Edorian` and `Dmajor` to ABC `K:`, and add `Q:` by form (e.g. `Q:3/8=116` for jigs). See [The Session rules](references/thesession-api.md). Failed inference produces a warning.
- **Revalidation.** Reports include issue counts before and after repair. Do not claim a complete fix if issues remain.
- **Indexing.** Initial music21 corpus search can take tens of seconds to build an index.
- **Parsing.** Some entries require the result's own `parse()` instead of `corpus.parse(path)`. The script handles this.

See [troubleshooting](references/troubleshooting.md) and the [scoreproof API and report fields](references/scoreproof.md).

## Directory layout

```text
audio-make/
├── SKILL.md
├── requirements.txt
├── scripts/
│   ├── .venv/             # Local environment created by setup_env.py, ignored by Git
│   ├── msp_common.py      # Runtime, scoreproof, SoundFont and encoder selection
│   ├── setup_env.py       # Environment setup, dependencies and bank download
│   ├── env_check.py       # Dependency checks
│   ├── fetch_score.py     # Score search and retrieval
│   ├── study_score.py     # Read-only bar inspection and melody comparison
│   ├── compose.py         # Arrangement
│   ├── repair_render.py   # scoreproof repair, report and SVG
│   ├── render_audio.py    # MIDI → WAV (tinysoundfont) → MP3 (lameenc)
│   ├── pipeline.py        # Music entry point
│   └── sfx/               # Independent event WAV pipeline, effects and metering
├── assets/
│   └── soundfonts/
│       ├── basic/
│       │   └── GeneralUser-GS.sf2 # Default bank, downloaded as needed
│       └── advanced/              # Optional FluidR3_GM_GS, TimGM6mb, SGM_V2_01, Arachno
├── references/
│   ├── game-music/        # Eight guides and ATTRIBUTION.md
│   ├── event-sounds.md    # Event manifest and mixing guide
│   ├── compose-ops.md     # Arrangement parameters
│   ├── scoreproof.md      # API and report fields
│   ├── thesession-api.md  # API and ABC header construction
│   └── troubleshooting.md # Environment and common issues
└── examples/
    └── drowsy-maggie.abc  # Example for local checks
```

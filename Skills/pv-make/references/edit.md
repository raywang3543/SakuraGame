# Editing and review

After probing footage follow [direction and storyboarding](directing.md) to choose shots and [quality standards](quality.md) to set review questions. Use these tools for locating footage, editing, mixing, exporting and preserving evidence.

Study only editing and camera technique in reference videos. Timestamp references and candidates. Compare first meaningful action, strongest continuous action, direction, climax and closing line. Replace specific weaker shots and compare again. Never claim superiority over unavailable references.

## Tools

Use [the skill and workspace paths](../SKILL.md#paths-and-workspace) for `S` and `W`. Use `P` for the Python executable. Keep the local environment, source inventory, contact sheets, edit plans, drafts and audit files in `W`. Existing editing tools are fine. For the bundled tools, create or reuse a Python 3.12 virtual environment and install [requirements.txt](../requirements.txt) with its own pip.

```sh
python3.12 -m venv "$W/venv"
P="$W/venv/bin/python"
"$P" -m pip install -r "$S/requirements.txt"
"$P" -B "$S/scripts/media.py" scan "$SOURCE_DIR" > "$W/sources.json"
"$P" -B "$S/scripts/media.py" sheet "$CLIP" "$W/overview.jpg" --count 24
"$P" -B "$S/scripts/media.py" sheet "$CLIP" "$W/detail.jpg" --start 12.5 --end 15 --count 20
```

Set footage variables or substitute quoted paths. `scan` accepts files or directories and skips output, cache and hidden directories recursively. Check errors and manually exclude references, proxies, old versions and other projects. `sheet` samples by source timestamp. Use thumbnails to locate material, then inspect nearby frames and normal-speed playback for cuts and sound. If FFmpeg libraries fail, the tool tries imageio-ffmpeg. Override with `PV_FFMPEG`.

## Find a game by ID

For a supplied `gameId`, use the host's game catalog. In a workspace with `Products/index.json`, look up the exact UUID there (case-insensitive) to get the release slug. Check `Products/<slug>/plans/manifest.json` for `projectSlug` and `title`, and verify the published build's `gameId` and `name` in `GameHub/apps/<slug>/.build-deployment.json` against the ID and slug. Resolve conflicts before using any footage. Never substitute a similarly named game or the current working project.

Inspect the matched archive and supplied materials for recordings and authorized audio. If footage is missing or insufficient, capture actual play from the matching published build where authorized. Keep the archive and release read-only. Do not start a remake or replace the working project. If the ID cannot be resolved, explain what is missing and ask for a corrected ID, game link or source path. Skip catalog lookup for footage-only requests.

## From shot selection to the mix

### Make the cut work before adding movement

1. Check only supplied or authorized projects and assets. Inspect the project's `plans/manifest.json` when available, actual gameplay and audio directories for version, track names and provenance. Filenames alone cannot establish features.
2. Cut first at normal speed with original sound and simple transitions. Check states around each action against the [shot list](directing.md). Replace unsupported shots before adjusting rhythm. Match direction and object position across cuts. Extend truncated responses and inspect adjacent frames for flashes, duplicates or mismatches.
3. Establish wide, follow action at medium range and isolate subtle changes close up. Preserve natural motion where it guides attention. Before enlarging identify focus, start and return. Ease in and hold through the result before backing out. Avoid following every touch.
4. Show normal-speed evidence before slow motion or replay. Label replay and actual speed. Retiming can affect setup, travel and follow-through. Preserve decision time. Check source frame density and avoid forced interpolation. Use transitions for run, time or viewpoint changes. Avoid flashes masking action, repeated zooms and empty transitions.
5. Prefer matching aspect ratios. Check target, input and outcome throughout every crop. For vertical to wide, retain full height against a quiet background. For wide to vertical, combine overview and synchronized detail labeled Zoom if necessary. Keep them clearly one event. Hide capture controls, notifications, private information and room codes.

### Captions and sound

Add short captions only for missing goals, constraints, costs or jumps. When UI says “1 left,” say “Save only one side.” Start with up to 14 Chinese characters per line and two lines. Test contrast, duration and placement around changes on phones. Shorten, retime or move obstructive text.

1. Lay down gameplay audio first. Mark essential buttons, collisions, failure cues and arrivals. Investigate offsets of about two frames or more against source, timing and cuts. Preserve intentional delays. Let ambience lead or trail transitions. Never borrow another run's cues to imply outcomes.
2. Match music to character. Leave opening space, establish pulse and build layers. Pull back before decisions, duck briefly for hits, scores and unlocks and restore after feedback. Preserve tails. Avoid doubling recorded music. Lowering mixed audio also reduces effects, so prefer clean clips.
3. Listen alone, watch muted and combine. Check masking bass and sharp transients on headphones and small speakers. Identify untested hardware. Retain stems and sourcing records for revisions.
4. Favor original audio and authorized project music. Keep one continuous music line with clean effects, no duplication or sudden cuts. Realign each retimed beat. Without music seek the same track in the project or cut to original audio. Default to no narration. Add short captions only for unclear play, turns or invitations. Keep controls and results visible.
5. Check the approved title character by character. Published cuts may close with a brief Bilibili Toy invitation. Avoid unsupported release claims in local versions. Design end cards and submission covers separately.

## Basic renderer

`scripts/cut.py` supports precise ranges, constant speed changes, static framing, keyframed movement, endings and multitrack sound. Replace this six-second example's files, duration and parameters. Frames start at zero. `file` is absolute or relative to the JSON. `start` is source seconds and `frames` counts output frames. Shots concatenate and audio `at` sets the output start frame.

```json
{
  "title": "Game title", "seconds": 6, "fps": 60, "size": [1920,1080],
  "shots": [
    {"file":"opening.mov","start":10,"frames":90},
    {"file":"action.mp4","start":26,"frames":180,"fit":"crop",
     "camera":[[0,1,0.5,0.5],[42,1.15,0.6,0.45],[120,1.15,0.6,0.45],[179,1,0.5,0.5]]},
    {"file":"end-card.png","frames":90}
  ],
  "audio":[{"file":"music.wav","at":0,"start":4,"frames":360,"db":-8,"fade":0.25,
            "envelope":[[150,0],[166,-6],[190,-6],[218,0]]}],
  "master_db": 0
}
```

- Default framing preserves the full image proportionally. `fit: "crop"` fills the target and can trim edges. Use `zoom` and `anchor` for static shots. For movement use `camera` entries [local output frame, zoom 1–3, horizontal 0–1, vertical 0–1]. Position within available travel from left/top (0) through center (0.5) to right/bottom (1). Even 1× fills the target and can crop mismatched ratios. Verify resolution first.
- `speed` accepts 0.5–2× and consumes `frames / fps × speed` seconds. `mute` silences original sound. `db` sets base gain. `fade` specifies seconds at each end, zero disables. Layers never loop automatically. `envelope` entries [local output frame, extra dB] apply to audible shots or extra layers. Music totals −14 dB at frames 166–190 here without affecting gameplay. Locate events in output then subtract layer start.
- Both keyframe types use local time after retiming. Frames increase strictly below segment length. Points ease smoothly, holding outside their range. Specify holds and returns explicitly. Test short segments. Dynamic camera uses FFmpeg `perspective` and volume uses `aeval`. Use other tools for ramps, compositing, grading and captions. Split long work to limit concurrent decoders.

```sh
mkdir -p "$W/delivery"
FINAL_MP4="$W/delivery/GameName_实机演示PV.mp4"
"$P" -B "$S/scripts/cut.py" "$W/cuts.json" "$FINAL_MP4"
"$P" -B "$S/scripts/media.py" audit "$FINAL_MP4" --seconds 6 --fps 60 --width 1920 --height 1080 > "$W/check.json"
```

Match `audit` to actual targets. Check H.264, yuv420p, Rec.709, AAC 48 kHz stereo, frames, duration and full decode. Aim near −14 LUFS integrated and at most −1 dBTP true peak. Adjust measured deficits and retest. Fix distortion in the mix first. Inspect `review` flags for black, frozen or silent sections and intentional pauses. Script results cover technical checks only. Convert HDR, rotation or abnormal timestamps correctly before tagging.

Play the exported MP4 through. Step around cuts, title animation and edges. Preview on mobile and verify muted comprehension. Recheck affected segments after repairs and repeat full final review. Deliver timecoded notes, preferably `review.html` with relative playback, chapters and frame stepping. Log issues, fixes, retests and gaps. Treat `$W/delivery` as staging. Transfer only the current accepted files to the [final output directory](../SKILL.md#production-and-delivery).

### Offline review page

Stage the final named MP4 separately and generate notes from its `audit`. Use fresh names or workspaces per version to preserve pending evidence.

```sh
"$P" -B "$S/scripts/review.py" --template "$W/check.json" > "$W/notes.json"
```

Follow [quality standards](quality.md). Use current output frames for navigation and source timecodes in evidence text.

- `title` holds the verified game name. Example `chapters` are `[[0,"Opening"],[90,"Action feedback"]]`. Put overall findings, limits and untested devices in `review`.
- The template takes `quality.sha256` from current checks. Regenerate and recheck evidence for changed cuts. Never relabel old notes with a new checksum.
- Use [frame, marks, evidence] per `scores` entry, e.g. `"Gameplay":[115,"111","Press lever. Gate rises at frame 150 and vehicle crosses at 210."]`. Enter 1, 0 or ? in rubric order. Missing frames or evidence earn no points.
- Record actual findings for four `rounds`. Leave `blockers` null until checked. Use [] only for verified clearance or list issue strings. Explain each black, silence or freeze flag and resolution in `flags_review`. Include only real tests in `audience` and leave empty without participants.
- Each `fixes` entry is [current frame, problem, change, retest], e.g. `[150,"Early cut","Held through feedback at normal speed","Confirmed illumination frame by frame"]`. Leave the last field empty pending retest. Keep unresolved disqualifiers in `blockers`. Examples supply structure only.

```sh
"$P" -B "$S/scripts/review.py" "$FINAL_MP4" "$W/check.json" "$W/notes.json"
```

The script matches MP4 and results then creates `review.html` alongside. Legacy notes without detail show creative review pending. The summary cannot replace viewing or detect fabricated evidence. Open it and check chapter, score and revision links. Preview opening, muted beginning, first action, ending and small screen. Verify real devices separately. Hand off the checked HTML alongside the unchanged MP4 filename.

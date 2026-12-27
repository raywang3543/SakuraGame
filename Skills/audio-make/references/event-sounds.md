# Event sound mixing

Use this path for one-shot effects. Keep music composition, arrangement, loops and six-file delivery on the [music workflow](../SKILL.md#pipeline). Follow the [event reference and listening steps](../SKILL.md#create-event-sounds) when producing new assets. Reuse permitted existing assets directly when they need no edits.

## Run

From the project root, use the same Python environment as the score tools. Audio processing uses NumPy and FFmpeg via the existing `imageio-ffmpeg` dependency. The mixer uses floating-point stereo at 48 kHz. Only PlinkFX tracks need Node and a built CLI. In SakuraGame see [PlinkFX setup](../../../Books/thirdParty/plinkfx.md#startup). Elsewhere set `PLINKFX_CLI` to the absolute path of the built `dist/cli.js`. Only score tracks load a SoundFont.

```sh
P="$S/scripts/.venv/bin/python"
"$P" "$S/scripts/sfx/pipeline.py" --input path/to/event.json --json
```

Replace `path/to/event.json` with your [manifest](#manifest). The default outputs are `Tools/Agent/audio-make/sfx/<name>/<name>.wav` and `Report.md` relative to the repository. Follow workspace registration and cleanup rules for temporary outputs. Override the root with `--out-dir` and the slug with `--name`. Use separate names for variations. A successful rerender replaces both files for that effect. Keep editable inputs outside its output directory. Copy only the chosen WAV into game assets.

See [first use](../SKILL.md#first-use) for Windows commands and optional diagnostics for scored and unscored effects.

## Manifest

The manifest is UTF-8 JSON. Resolve all source paths relative to its directory. Set `name` or use the filename stem. Use `notes` for the design brief, reference characteristics, changes and source credits. The required `tracks` array holds one or more clips. Each `source` selects exactly one type.

| Source | Settings |
| --- | --- |
| `{"plinkfx":{"gain":0.4,"layers":[{"wave":"sine","freq":780,"to":190,"d":0.12}]}}` | Original recipe inline or a path such as `{"plinkfx":"sweep.json","variant":2}`. PlinkFX layer times use seconds. Seed 0 is the default. Use conservative recipe gain to avoid clipping before mixing. See [recipe fields](../../../ThirdParty/PlinkFX/src/core/types.ts). |
| `{"wav":"samples/stone.wav"}` | Local WAV up to 64 MiB. Resampled and mixed in stereo. Use clean samples with permission. |
| `{"score":"accent.mid","tail_seconds":0.35}` | MIDI, ABC, MusicXML or MXL. Existing MIDI plays directly through TinySoundFont. Other scores pass through MusicXML and scoreproof. Defaults to the existing bank selection, a peak of 0.8 and 0.4 s release. Set `soundfont` to a local SF2 or SF3 path. For advanced arrangement use the music pipeline separately and reference the resulting MIDI or WAV. |

Keep each source, processed clip and complete event under or equal to 30 seconds. Use a separate track for each independent placement. For example, a sampled hit can precede a scored sparkle. Replace paths with existing files.

```json
{
  "name": "gem-hit",
  "tracks": [
    {"name": "Impact", "source": {"wav": "hit.wav"}, "duration_ms": 150, "fade_out_ms": 20},
    {"name": "Chime", "source": {"score": "chime.mid"}, "at_ms": 45, "gain_db": -5, "pan": 0.25,
     "effects": [{"type": "reverb", "seconds": 0.36, "wet": 0.15}]}
  ],
  "master": {"target_lufs": -18, "ceiling_dbtp": -1.5}
}
```

## Processing order

1. Select the source range with `trim_ms` (skip from the start) and `duration_ms` (maximum length before retiming). Both default to using the whole clip.
2. Set `pitch` in semitones from −12 to 12 and independent `speed` from 0.5 to 2. Defaults are 0 and 1. Time stretching can soften percussive attacks. Keep dry contact separate from stretched tails.
3. Apply linear `fade_in_ms` and `fade_out_ms` before effects. Default 0. Fade cropped clips to prevent clicks.
4. Apply the optional ordered `effects` array. Reverb extends the clip. Use `gain_db` from −100 to 36 and `pan` from −1 (left) to 1 (right) for final level and stereo balance. Both default to 0. Place the result at `at_ms` from the start of the event, default 0. Overlaps sum without per-track normalization.
5. Apply optional `master.effects` to the sum. The same effect types are available on tracks and the master.

| `type` | Parameters |
| --- | --- |
| `highpass`, `lowpass` | Required `hz` 20–22000, optional `q` 0.1–20 (default 0.707) |
| `eq` | Same frequency and Q, required `db` −24 to 24 |
| `compressor` | `threshold_db` −60 to 0, `ratio` 1–20, `attack_ms` 0.1–100, `release_ms` 1–2000. Defaults −16, 3, 5 and 80 |
| `distortion` | Soft saturation with `drive_db` 0–36, default 6 |
| `reverb` | Stereo convolution with a deterministic room response. `seconds` 0.05–5, `wet` 0–1. Defaults 0.5 and 0.2 |

## Verification

Set optional `master.target_lufs` (−60 to −5) for maximum momentary stereo loudness. Without it, preserve level unless attenuation is required. The `ceiling_dbtp` limit (−12 to −1, default −1.2) takes priority. A single gain adjustment preserves dynamics. The meter pads only the analysis signal for 400 ms windows. It checks the quantized stereo PCM before writing the WAV. Silent mixes, excessive DC, abrupt edges and peak violations block export. Review warnings about tail cuts, padding, level and long duration. PlinkFX CLI averages stereo to mono for its own measurements, so loudness can differ. Check both stereo playback and mono compatibility.

Record listening results after the last render. Automated metrics cannot assess material realism or audibility during play. Source and report links may depend on the original working directory. Keep required source credits in the game documentation.

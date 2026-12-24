# Game audio planning

In `audio-plan.md`, list every music and effect file by target filename with “Use and expected effect.” Separate music and effects or list files directly for short plans. Register identical final filenames in `asset-scope.audio`.

Choose the music GameHub loops when a player selects the game in this order.

1. Use the same track as the game's start screen (cover, title screen or opening menu). A track that starts after the first player interaction still counts. For an existing game, check which asset the screen uses before carrying forward an older `mainBgm` value.
2. Only when the game has no start screen or that screen has no music, select another representative loopable track from the game.
3. If the game has no music, omit `mainBgm`.

Identify the GameHub track in `audio-plan.md` and set `mainBgm` in `manifest.json` to its exact packaged path relative to GameAsset's `assets/shared/audio/`, e.g. `music/Title.mp3`. MP3, WAV, and OGG are supported. Keep the plan, asset list and manifest in sync when the start-screen track or its path changes.

Choose a source and format for each item.

1. **Reuse existing assets.** Prefer user-supplied WAV, MP3, or OGG music and effects. For playable files retain the format, mark as reused, and give a readable source path. Resolve `references/…` from the plan directory and other relative paths from the workspace root. If conversion is needed, keep originals, explain why and specify final format. Document conversion and integration in the development plan.
2. **New production.** Follow approved methods and target formats. Otherwise plan to use [audio-make](../../audio-make/SKILL.md) during implementation for original melodies and arrangements exported as `.mp3` and effects exported as `.wav`, both lowercase. Include a standalone, ready-to-submit generation prompt describing the intended sound for each new file. Names, paths, and titles only identify assets. Use the original wording in `artStyleNotes` or `themeNotes` to describe custom style or theme. Resolve method and format compatibility before proceeding.

- **Use and expected effect.** Identify when the player needs the sound through observable action or visuals. Describe the mood or feedback.
- **Music prompts.** By default request a scene-specific score from `audio-make`. Describe player actions, intended feeling, where to build or leave space, and effects that must remain audible. Specify style, tempo, instrumentation, vocals, length, sections, and loops as needed. Identify shared themes and variations across tracks.

  Example — “Use `audio-make` to write about 60 seconds of original chase music for a floating city. The player jumps and dodges repeatedly. Open with a short string motif to convey speed. Thin out high parts in the middle to keep jump cues clear. Loop back to the opening without losing the running pulse.”

- **Effect prompts.** Describe the event, recognizable timbre, pitch or intensity changes, duration, tail, and intended sound.

For `audio-make` describe the attack, material, movement and decay of each event. Suggest synth layers, permitted samples or short scored accents as appropriate. A confirmation could use two quick ascending xylophone notes with a slightly stronger second note and natural decay.

For playable games, default to one looping track and effects where gameplay needs feedback. Explicitly note intentional silence or excluded music in the relevant section.

## Audio acceptance

In `audio-plan.md` link tracks, events, transitions, and loop points per scene. Explain intentional silence and omitted categories. In the acceptance section of `development-plan.md` plan recording, playback, scoring by dimension, and disqualifier checks under the [audio criteria](../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria). Cover peak mix density, natural loop seams, and restart. Silent games require a working recording channel, confirmed silence, and playability.

Audible music and recognizable effects establish basic playback only. Rhythm, duration, and tails in prompts guide production. Add any user-specified or gameplay-critical precision as mandatory checks.

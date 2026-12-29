# Orchestration, texture, and performance

Check SoundFonts and constraints per SKILL.md. Establish melody and center with a few parts before adding purposeful layers.

## Points, lines, and planes

- Points mark attacks and positions, such as pizzicato, xylophone or short harp notes. Place them inside sustained notes or between phrases clear of cues.
- Lines carry theme, answer and bass direction. Stagger entrances and reserve brief unison for peaks. Anticipate the next chord during lead rests.
- Planes connect harmony and space through soft strings or distributed sustained notes. Retain common tones, stagger releases and remove repeated triggers if every beat reattacks the keyboard.

## Write it into the score

1. Give each independent role a named music21 Part, instrument, register, onset and rests. Check sounding pitches, especially transposing instruments. Verify percussion MIDI channels and actual sounds beyond staff labels.
2. Separate bass from the lowest chord voice. Avoid sustained close thirds down low. Reduce rhythmic and register competition at crossings. Small ensembles can rotate roles.
3. Leave breaths for winds, connect strings across bars, respect plucked and piano decay and allow recovery after loud brass. Tie sustained notes and separate repeated attacks.
4. Shape dynamics by phrase, for example 62 to 78 to 55 over four beats. Start backing parts lower. Syncopation may outweigh downbeats. Avoid independent random jitter and retain state-synced beats.
5. Verify parts, durations, velocities and instruments in repaired MusicXML and MIDI. Expressions, articulations and pedals may render imperfectly. For stiff legato shorten support, sustain common tones or change presets.

## SoundFont auditions

Before arranging, use the [bank catalogs](../soundfonts/) to find the requested instruments. Confirm names and zero-based bank and program numbers across installed banks, advanced first. Search aliases, instrument families and program numbers when a name misses. A failed scan leaves coverage unknown. With no arguments the tool lists presets in banks 0–128.

```bash
"$P" -B "$S/scripts/audition_soundfonts.py" --query violin fiddle strings
"$P" -B "$S/scripts/audition_soundfonts.py" --program 40 45 48
```

Keep intentional synth parts. For a missing acoustic instrument, check all advanced banks and the basic bank, then audition plausible acoustic alternatives in the intended register. Use a synthetic substitute only if the brief permits it and the available alternatives fail by ear. Disclose searches, substitutes and audible compromises. If an exact instrument is required and unavailable, flag the unmet requirement. Never silently change the instrument.

Once the arrangement is ready, run the following comparison per track. Set `WORK` to the track's temporary workspace outside delivery. Choose candidates for this scene and match the production settings. Replace the example score and banks as needed.

```bash
"$P" -B "$S/scripts/pipeline.py" --input original.musicxml --name original \
  --soundfont FluidR3_GM_GS.sf2 --normalize-to 0.89 --out-dir "${WORK:?Set the track workspace}/score"
"$P" -B "$S/scripts/audition_soundfonts.py" --midi "$WORK/score/original/original.mid" \
  --soundfonts FluidR3_GM_GS.sf2 "Arachno SoundFont - Version 1.0.sf2" TimGM6mb.sf2 \
  --normalize-to 0.89 --out-dir "$WORK/auditions"
```

- Use the same repaired MIDI, gain, sample rate, tail and peak target for every candidate. Use a fresh audition directory. The tool prints the bank path, requested presets and WAV for each candidate, skipping missing presets. Check drum kits, articulations and actual playback too. Preset presence alone cannot verify the sound.
- Hear the same opening, exposed melody, densest passage and release or loop seam in every usable WAV. Hear short cues in full. Match perceived loudness during playback. Compare the scene's emotional arc, attack and decay, clarity, balance and room for cues. Record time ranges and audible differences for each bank. Try further suitable banks if fewer than two are usable.
- Select the best fit under [the per-track rules](../../SKILL.md#choose-by-ear-for-each-track). Rerun the original pipeline command at the delivery location with the winning absolute path as `--soundfont`. Preserve the input, arrangement options, seed and audio settings. Verify the reported bank and compare the final WAV with the audition. Resolve any differences before [final review](08-quality-review.md).

## Quick diagnosis

For thin sound check middle connections and bass anchors. For mud raise inner voices, shorten bass tails and remove root doubling. For harshness reduce high unisons and persistent accents. For heaviness release parts before beats. For mechanical loops vary answer onset and length. Preserve intentional gameplay space.

Report actual SoundFont and rendering method. Describe approximations for soft dynamics, glissandi, subtle bowing or choral diction.

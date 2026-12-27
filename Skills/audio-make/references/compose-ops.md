# Arrangement parameters

`scripts/compose.py` implements all operations. `pipeline.py` forwards identically named arguments.
Operations run in a fixed order that affects their meaning.

```
append → sections → meter → transpose → tempo → instrument → vary → harmonize → intro → outro
```

For example, extracting bars 1–8 before transposition produces a different log than transposing first. `--append` runs first
because it defines the material for every later operation.

Each operation adds an entry to Arrangement in `Report.md`.

---

## Basic transformations

| Argument | Values | Behavior and limits |
| --- | --- | --- |
| `--transpose` | `+2`, `-3`, `M2`, `P5` | Numbers count semitones. Other values use music21 interval names. Update key signature too. |
| `--to-key` | `"G major"`, `"E minor"`, `"Bb"` | Identify the original key from its signature or `analyze('key')`, then transpose. **Quote keys containing spaces.** If detection fails use `--transpose`. |
| `--octave` | `1`, `-1` | Shift by whole octaves. |
| `--tempo` | Numeric BPM | Replace tempo markings with a MetronomeMark. |
| `--tempo-scale` | `1.15` | Scale existing tempi, using 120 when absent. |
| `--meter` | `3/4`, `6/8` | **Rebar without changing pitch or duration.** Split and tie crossing notes. Rhythm stays unchanged even if unidiomatic in the new meter. |
| `--bars` | `1-8`, `5-`, `-16`, `8` | Extract one-based inclusive bars. Out-of-range values raise errors. |
| `--instrument` | `Violin`, `Flute`, `Acoustic Guitar`, `Violoncello` … | Parse with `music21.instrument.fromString`. Unknown names raise an error with examples. |
| `--instrument-part` | Zero-based part index | Change a single part. Default is all. |

## Harmonization

| Argument | Values | Behavior |
| --- | --- | --- |
| `--harmonize` | `block` / `arpeggio` / `alberti` / `waltz` / `bass` | Analyze melody, write ChordSymbol markings and generate accompaniment |
| `--chord-per-bar` | Positive integer, default 1 | Chords per bar |
| `--accompaniment-instrument` | Instrument, default `Acoustic Guitar` | Fall back to guitar if unavailable |

`choose_chord` scores 12 roots × five qualities (major, minor, diminished, dominant seventh and minor seventh).
Melody match +3, miss −1.5, diatonic root +1, all tones diatonic +0.8, strong-beat root +0.6,
previous chord +0.2, final tonic +2, seventh −0.4. Highest score wins.

`block` / `waltz` / `bass` use E2–D3 and bass clef.
`arpeggio` / `alberti` use G3–G4 and treble clef to limit ledger lines.

Disclose heuristic chord selection. During [track listening](game-music/08-quality-review.md) check strong beats, changes and phrase endings.

## Melodic variations

| Argument | Values | Behavior |
| --- | --- | --- |
| `--vary` | `ornament` / `rhythm` / `motif` / `octave`, repeatable | See below |
| `--vary-density` | 0–1, default 0.5 | Probability for `ornament` / `rhythm` |
| `--seed` | Integer, default 42 | Reproducible random seed |
| `--motif-bars` | Default 2 | Opening bars to use as motif |
| `--motif-transforms` | `sequence,inversion,retrograde` | Variations appended in order |
| `--doubling-octave` | Default `1` | Doubling direction |
| `--doubling-instrument` | Default `Flute` | Doubling instrument |

- `ornament` replaces notes lasting at least one beat with a diatonic neighbor and original note, audible in MIDI.
- `rhythm` splits long notes into two repeated pitches to increase density.
- `motif` takes a motif and applies `sequence` (diatonic shifts), `inversion` (mirror around first note) or `retrograde` (reverse order).
  Append variations to the melody and pad other parts with rests.
- `octave` adds an octave-shifted copy of the melody as a new part.

## Structure

| Argument | Values | Behavior |
| --- | --- | --- |
| `--intro` | Bars | Eighth-note tonic arpeggio ending on tonic. Pad other parts with rests |
| `--outro` | Bars | Descending arpeggio then final tonic chord with fermata. Pad other parts with rests |
| `--form` + `--section-bars` | `AABA` + `4` | Divide into fixed-length A/B/C… sections, reorder by letter and mark sections |
| `--sections` | `"1-8,9-16,1-8"` | Specify arbitrary bar ranges directly |
| `--append` | One or more scores | Join as a suite by part index and pad missing parts with rests |
| `--suite-title` | Text | Suite title |

Intros, endings and motif variations use melody only. Rest padding keeps other parts aligned.

---

## Combined examples

```bash
P="$S/scripts/.venv/bin/python"
# Arrange a 3/4 waltz by changing meter before adding accompaniment
"$P" "$S/scripts/pipeline.py" --input tune.abc --meter 3/4 --harmonize waltz

# AABA form with motif variations and arpeggios
"$P" "$S/scripts/pipeline.py" --input tune.abc \
  --form AABA --section-bars 4 --vary motif --harmonize arpeggio

# Transpose, ornament, add an intro and ending, and export a PNG preview
"$P" "$S/scripts/pipeline.py" --input tune.abc \
  --transpose +2 --vary ornament --vary-density 0.4 --intro 2 --outro 2 --png
```

## Implementation notes

- Apply `makeMeasures` to generated parts before export. **Flat parts written directly to MusicXML can double in length on round-trip.**
- Preserve measured or flat structure on rebuild. Avoid mixing measures with flat events.
- Reuse only nonnumeric part IDs to avoid music21 warnings about possible memory addresses.

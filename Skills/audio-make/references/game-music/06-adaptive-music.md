# Loops and adaptive music

## Choose playback behavior first

Distinguish one-shots, full loops, intro plus loop, synchronized layers and section changes. Specify tempo and unit, entries, exits, first and last bars, start-inclusive and end-exclusive loop boundaries, pickups and tails. Keep one-time intros and victory cadences outside loops.

## Synchronized layers

Use named parts sharing tempo map, meter, origin and bar count. Insert rests for gaps. Verify positions after conversion beyond track lengths. Consider this four-bar example.

| Layer | Explore | Alert | Combat | Function |
|---|---|---|---|---|
| Base | On | On | On | Tonal center and shared notes |
| Exploration lead | On | Soft | Off | Long phrases and gaps |
| Pulse | Off | On | On | Anticipate downbeat |
| Conflict theme | Off | Off | On | Respond to bass signature |

Check solo base, adjacent combinations and simultaneous notes in crossfades. Avoid resolutions present in only one layer and conflicting leads. Reserve mix headroom. Reduce state flutter with distinct entry and exit thresholds or minimum dwell times.

## Sections and events

Specify trigger, quantization, maximum delay, destination and transition. On encounter sound a cue immediately, add pulse next beat and enter combat next bar. Return at phrase end. Bridge tempo changes with a fill or shared note. Never delay immediate action feedback for music scheduling.

This pipeline delivers multipart MusicXML, MIDI and a full mix. Record states and transitions in the report. Distinguish scored changes from engine suggestions. Promise separate WAV stems, loop markers or runtime behavior only if separately implemented.

## Verify the loop

1. At constant tempo, seconds = bars × tempo beats per bar × 60 / BPM. In 6/8 count two dotted quarters or three quarters per bar according to tempo unit. Sum expanded sections for tempo, meter, pickup and repeat changes.
2. Verify actual WAV sample frames using the Python standard library with a real path and calculated target seconds.

```python
import wave
def check_length(path, seconds):
    with wave.open(str(path), "rb") as wav:
        rate, frames = wav.getframerate(), wav.getnframes()
    return dict(rate=rate, frames=frames, seconds=frames/rate,
                delta_frames=frames-round(rate*seconds))
```

3. Even without extra tails check final events, rests, render block offsets and sustain. For frame accuracy report offsets and check score and output. Before trimming verify complete sound. Avoid chopping sustains to hit duration.
4. Compare last and first bass, chords, pickups, accents and ambience tails. Per [08 Listening and scoring](08-quality-review.md) listen through the actual file's final-to-first phrase once. Log the seam and check broken beats, pops, doubled impacts and level jumps. Start near the end if useful. Mark the seam Unverified when measuring duration alone.

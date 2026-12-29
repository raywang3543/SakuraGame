# From player actions to a score

## Define the musical task

Extract constraints from levels, gameplay, art, existing themes and audio needs. Separate facts from assumptions. Respect duration, instruments and retained passages. Infer reasonable defaults and ask only about critical conflicts.

Describe player action, change and intended feeling in one sentence. “The player pauses to solve a puzzle in ruins, and successful interaction should stand out above the accompaniment.” Try sparse rhythms, delayed answers and gaps for cues. Consider location, camera distance, speed, danger and dwell time separately. Distinguish pursuit from sightseeing even in one place.

## Internal design brief

For original work first select and analyze scores per [07 Score study](07-score-study.md). Record bars, useful techniques and planned departures in the brief. Design independently if references are explicitly excluded. For plans alone deliver the brief and sample phrases.

- Purpose, scene, action, emotional arc, sounds to accommodate, one-shot or loop and expected continuous play time.
- Meter, tempo and beat unit, mode and characteristic tones, bars, calculated duration and section boundaries. Preserve hard constraints when duration conflicts with the grid, adjust flexible parameters and explain differences.
- Theme intervals and rhythm, response and variation points, harmonic rhythm, bass movement, inner voices, density changes and handoffs.
- Per-track SoundFont shortlist from [05 SoundFont auditions](05-orchestration.md#soundfont-auditions). Match the scene, emotional arc and instruments to available advanced presets. Note exposed parts, dense passages, loop seam, optional layers, retained material and risks to test.

Example in D Dorian, 4/4, quarter note at 88 BPM, 32 bars lasting about 87.27 seconds. Use eight-bar sections. A asks D–F–A–G short-short-long-long. A′ gives the answer to bass. B emphasizes B natural with G major. Shorten the final phrase on return and lead from A in the bass to D. Fit interaction cues into lead rests.

## Sketch before orchestrating

For originals audition candidate themes and bass briefly per 07. Test whether simplified sounds still evoke the action and phrases connect naturally. Write complete parts, meter, tempo, rests, dynamics and instruments in music21 and export MusicXML. For revisions mark notes or rhythms to keep and compare the final score. Self-review once per [08 Listening and scoring](08-quality-review.md).

## Full soundtracks

List triggers, duration, theme sources, variations and endings by track. Design a rhythmic or interval signature recognizable across tempi. Stretch it in town, keep the onset but compress durations in battle and restore it with a delayed cadence in the ending. Change at least one structural feature across tracks.

Preserve supplied themes. Record pitches, lengths, mode, orchestration and relationships in each report. Run the pipeline under unique names. Audition banks independently for every finished arrangement, even when tracks share a motif or manifest. Check family resemblance, dynamic contrast and transitions while listening to each track. Avoid redundant suite scoring.

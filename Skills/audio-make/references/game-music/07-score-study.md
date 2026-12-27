# Study reference music and existing scores

Follow this workflow for original music, new melodies and game composition. For analysis do only the required research. For adaptations mark requested material and verify preservation afterward. Preserve scores during conversion alone.

## From requirements to readable scores

1. Turn requirements into score questions. For a chase with audible jump cues look for steady propulsion and upper-register gaps separately. Prioritize supplied and named works and respect source restrictions.
2. If needed search by title, composer or form. Default `--source auto` checks The Session then music21. Use `session` for traditional dances and `corpus` for multipart study or offline work. Submit public search terms only. Inspect candidates and fetch relevant versions, changing terms or sources as needed. Prefer two or three complementary works. Count variants of one piece once.
3. Check readable notes and required parts first. Single lines show phrasing but cannot establish original bass or orchestration. Timestamp audible evidence in recordings. Use descriptions as leads only. Try alternate sources on failure. Without suitable scores explain limits and compose independently from evidence. Identify missing mandatory references.

Use [the skill interpreter](../../SKILL.md#first-use) from the project root. Adapt search terms, indices and filenames below. Set `WORK` to a dedicated temporary directory. Separate research, audition drafts and new scores outside delivery.

```bash
P="$S/scripts/.venv/bin/python"
# List candidates first, then fetch with the same search parameters and a zero-based index
"$P" "$S/scripts/fetch_score.py" --query "Drowsy Maggie" --source session --list
"$P" "$S/scripts/fetch_score.py" --query "Drowsy Maggie" --source session --pick 0 --setting 0 \
  --name ref-a --out-dir "${WORK:?Set the research directory first}" --json
"$P" "$S/scripts/study_score.py" "$WORK/ref-a/ref-a.source.abc" --start 1 --bars 4
"$P" "$S/scripts/fetch_score.py" --query "bwv66.6" --source corpus --list
"$P" "$S/scripts/fetch_score.py" --query "bwv66.6" --source corpus --pick 0 \
  --name ref-b --out-dir "$WORK" --json
"$P" "$S/scripts/study_score.py" "$WORK/ref-b/ref-b.source.musicxml" --bars 4
```

`fetch_score.py --json` returns paths and sources. Record The Session setting link, corpus ID or user filename. Distinguish inferred meter and typical tempo from explicit notation. Use `pipeline.py --query` only for direct delivery of an existing work. Keep research renders outside deliverables.

## Make a reduction

1. Read meter, tempo, parts, repeats and sections from notation or music21. Mark inferred time ranges for unreliable MIDI bars or rubato. For audio alone record audible events and flag uncertain chords or instruments.
2. Extract theme onset, interval direction, rhythmic ratios, accents, endings and rests. Mark first response, distinctive variation and return.
3. Isolate melody and bass to identify pedals, harmonic rhythm and destinations. Use chordify as needed and account for nonchord tones before interpreting passing notes as changes.
4. Restore accompaniment to locate handoffs, layers changing tension and gaps for cues. Identify loop seams, transitions and possible gameplay conditions.

## Turn observations into decisions

Record evidence location, mechanism, application and new approach. For example, in bars 5–8 bass continues the resting lead's pulse, maintaining motion without new colors. For a puzzle pause pass the answer to plucked strings with a fresh rhythm.

Explain each selection or rejection. Transfer principles and redesign onset, contour, bass, harmonic destinations and orchestration. Avoid copying phrases, splicing melodies or presenting transposition as a new theme.

## Compare original sketches

- Start from blank scores and write at least two audibly different rhythmic or melodic sketches, usually 4–8 bars each. Add answers, bass and returns as needed. Keep monophonic work single-line and short cues at real length. For ambience compare evolving textures.
- Audition each once with the same simple sound. Compare identity, emotion, space and continuity. Note decisions without full draft scores. Disclose missing auditions and distinguish notation inferences. An OST may share a chosen original motif.

## Compare the finished work

Check theme, responses, distinctive rhythms, bass and section endings against each reference at draft stage and again in repaired MusicXML after final render. Use this example to locate similarities with verified part indices.

```bash
"$P" "$S/scripts/study_score.py" "$WORK/ref-b/ref-b.source.musicxml" --part 0 \
  --compare "${FINAL_SCORE:?Set the final score path}" --compare-part 0
```

The tool compares full selected monophonic lines in score order and returns one longest shared interval sequence with onset intervals in quarter notes. It allows transposition, ignores grace notes, tied continuations and duration differences and leaves repeats folded. Select corresponding parts explicitly and reduce chords or overlapping voices first. Common patterns can match and small changes can evade detection. Compare actual phrases and rhythms by ear. Match length cannot prove originality.

If distinctive openings, responses or extended sections map directly onto references, identify locations and risks without claiming independent originality. Per [08 Listening and scoring](08-quality-review.md) summarize sources, evidence, techniques, new locations, differences, candidate choices and coverage in the existing report. Exclude reference scores and temporary links.

For analysis only deliver findings, locations, transferable techniques and evidence limits without generating files.

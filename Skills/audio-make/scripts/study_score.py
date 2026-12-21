#!/usr/bin/env python3
"""Inspect bars by part or locate shared interval sequences in two melodies, allowing transposition."""
from __future__ import annotations

import argparse
from difflib import SequenceMatcher
from itertools import pairwise

from compose import load_score
from msp_common import ensure_runtime


def select_part(score, index, option):
    parts = list(score.parts)
    if index is None and len(parts) == 1:
        return parts[0]
    if index is None or not 0 <= index < len(parts):
        names = ", ".join(f"{i} {p.partName or 'untitled'}" for i, p in enumerate(parts))
        raise ValueError(f"Select a zero-based part index with {option}: {names}")
    return parts[index]


def show_part(part, start, bars):
    from music21 import harmony, key, meter, stream, tempo

    measures = list(part.getElementsByClass(stream.Measure))
    if not measures:
        measures = list(part.makeMeasures().getElementsByClass(stream.Measure))
    if start > len(measures):
        raise ValueError(f"Starting position outside the score ({len(measures)} bars)")
    for i, measure in enumerate(measures[start - 1:start - 1 + bars], start):
        marks = []
        for item in measure.recurse():
            if isinstance(item, meter.TimeSignature):
                marks.append(item.ratioString)
            elif isinstance(item, key.Key):
                marks.append(str(item))
            elif isinstance(item, key.KeySignature):
                marks.append(f"Key signature {item.sharps:+d}")
            elif isinstance(item, tempo.MetronomeMark) and item.number is not None:
                marks.append(f"{item.referent.type}={item.number}")
        events = []
        for event in measure.flatten().notesAndRests:
            if isinstance(event, harmony.Harmony):
                label = event.figure
            elif event.isRest:
                label = "Rest"
            else:
                label = "+".join(p.nameWithOctave for p in event.pitches) or "Percussion"
            events.append(f"{event.offset}:{label}/{event.quarterLength}")
        label = f"#{i} (m.{measure.number}{measure.numberSuffix or ''})"
        print("  " + "  ".join([label, *marks, *events]))


def melody(part):
    from music21 import harmony, instrument, note

    instruments = part.recurse().getElementsByClass(instrument.Instrument)
    if any(i.midiChannel == 9 or isinstance(i, instrument.UnpitchedPercussion) for i in instruments):
        raise ValueError("Compare percussion parts manually by rhythm")
    notes = []
    for event in part.flatten().notes:
        if isinstance(event, harmony.Harmony) or event.duration.isGrace:
            continue
        if not isinstance(event, note.Note) or (
            notes and event.offset < notes[-1].offset + notes[-1].quarterLength
        ):
            raise ValueError("Reduce chords or overlapping parts to a single melody before comparing")
        if event.tie is None or event.tie.type == "start":
            notes.append(event)
    if len(notes) < 2:
        raise ValueError("At least two comparable note onsets are required")
    return notes


def compare(reference, draft):
    def intervals(notes):
        return [b.pitch.ps - a.pitch.ps for a, b in pairwise(notes)]

    def span(notes, start, size):
        segment = notes[start:start + size + 1]
        gaps = [b.offset - a.offset for a, b in pairwise(segment)]
        first, last = segment[0].measureNumber, segment[-1].measureNumber
        location = f"m.{first}–{last}, " if first is not None and last is not None else ""
        preview = ", ".join(map(str, gaps[:16])) + (" …" if len(gaps) > 16 else "")
        return f"{location}onsets {start + 1}–{start + size + 1}, inter-onset intervals (quarter notes) {preview}"

    a, b, size = SequenceMatcher(None, intervals(reference), intervals(draft), autojunk=False).find_longest_match()
    if not size:
        print("No matching adjacent intervals. Review rhythm and phrasing separately.")
        return
    print(f"Longest matching interval sequence spans {size + 1} notes (transposition allowed, durations ignored, one match shown).")
    print("Reference", span(reference, a, size))
    print("Draft    ", span(draft, b, size))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", help="Reference score file")
    parser.add_argument("--part", type=int, help="Zero-based reference part index (default all for inspection)")
    parser.add_argument("--start", type=int, default=1, help="First bar to display, counting from 1 in score order")
    parser.add_argument("--bars", type=int, default=4, help="Bars to display (default 4)")
    parser.add_argument("--compare", help="Compare the selected parts in full against this draft score")
    parser.add_argument("--compare-part", type=int, help="Zero-based draft part index")
    args = parser.parse_args()
    if args.start < 1 or args.bars < 1:
        parser.error("--start and --bars must be positive integers")
    if args.compare_part is not None and not args.compare:
        parser.error("--compare-part requires --compare")
    ensure_runtime()
    score = load_score(args.reference)
    try:
        if args.compare:
            ref = select_part(score, args.part, "--part")
            draft = select_part(load_score(args.compare), args.compare_part, "--compare-part")
            compare(melody(ref), melody(draft))
            return
        print("Position in bar:pitch/duration in quarter notes. # starts at 1. Original bar numbers appear in parentheses.")
        if args.part is not None:
            select_part(score, args.part, "--part")
        for i, part in enumerate(score.parts):
            if args.part is None or i == args.part:
                print(f"[{i}] {part.partName or 'untitled'}")
                show_part(part, args.start, args.bars)
    except ValueError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()

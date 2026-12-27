#!/usr/bin/env python3
"""Arrange scores reproducibly with music21 and export MusicXML and a change log.

Combine operations in the order specified by ORDER.
  Basic transformations include transposition, key, octave, tempo, meter, bars and instrumentation.
  Harmonization analyzes melody and adds chord symbols and block, arpeggio, Alberti, waltz or bass patterns.
  Melodic variations include neighbor tones, rhythmic subdivision, motif transformations and octave doubling.
  Structural operations add introductions and endings, reorder sections or append pieces to form a suite.

Examples
  python3 "$S/scripts/compose.py" --input tune.abc --out-dir out --transpose +2 --harmonize arpeggio
"""
from __future__ import annotations

import argparse
import copy
import random
import re
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from msp_common import (  # noqa: E402
    add_out_dir_arg,
    ensure_music_dir,
    ensure_runtime,
    log,
    slugify,
    write_json,
)

SHARP_NAMES = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
FLAT_NAMES = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]

CHORD_QUALITIES = {
    "major": (0, 4, 7),
    "minor": (0, 3, 7),
    "diminished": (0, 3, 6),
    "dominant": (0, 4, 7, 10),
    "minor-seventh": (0, 3, 7, 10),
}
# music21 ChordSymbol kinds
CHORDSYMBOL_KIND = {
    "major": "major",
    "minor": "minor",
    "diminished": "diminished",
    "dominant": "dominant",
    "minor-seventh": "minor-seventh",
}
TRIAD_BY_MODE = {
    "major": (0, 4, 7),
    "ionian": (0, 4, 7),
    "lydian": (0, 4, 7),
    "mixolydian": (0, 4, 7),
    "minor": (0, 3, 7),
    "aeolian": (0, 3, 7),
    "dorian": (0, 3, 7),
    "phrygian": (0, 3, 7),
    "locrian": (0, 3, 6),
}


# --------------------------------------------------------------------------- #
# Loading, saving and structural helpers
# --------------------------------------------------------------------------- #
def load_score(path: str | Path):
    from music21 import converter, stream

    src = Path(path).expanduser()
    if not src.exists():
        raise SystemExit(f"Input score not found: {src}")
    fmt = {
        ".abc": "abc",
        ".musicxml": "musicxml",
        ".xml": "musicxml",
        ".mxl": "musicxml",
        ".mid": "midi",
        ".midi": "midi",
    }.get(src.suffix.lower())
    parsed = converter.parse(str(src), format=fmt) if fmt else converter.parse(str(src))
    return as_score(parsed, stream)


def as_score(obj, stream_mod=None):
    """Normalize any Stream to a Score for part-based processing."""
    from music21 import stream

    if isinstance(obj, stream.Score):
        if obj.parts:
            return obj
        wrapper = stream.Score()
        wrapper.insert(0, _stream_to_part(obj))
        return wrapper
    wrapper = stream.Score()
    wrapper.insert(0, obj if isinstance(obj, stream.Part) else _stream_to_part(obj))
    return wrapper


def _stream_to_part(src):
    from music21 import stream

    part = stream.Part()
    for element in src:
        part.insert(element.offset, copy.deepcopy(element))
    return part


def save_score(score, path: Path) -> Path:
    """Export MusicXML.

    Add measures before export to avoid doubling the length of flat parts on round-trip.
    """
    from music21 import stream

    for part in score.parts:
        if not part.getElementsByClass(stream.Measure):
            part.makeMeasures(inPlace=True)
    path.parent.mkdir(parents=True, exist_ok=True)
    score.write("musicxml", fp=str(path))
    return path


def parts_of(score) -> list:
    return list(score.parts)


def melody_part(score):
    parts = parts_of(score)
    return max(parts, key=lambda p: len(p.recurse().notes))


def melody_index(score) -> int:
    parts = parts_of(score)
    mel = melody_part(score)
    return next(i for i, p in enumerate(parts) if p is mel)


def part_index_map(score) -> dict[int, int]:
    """Map object identities to part indices. Stream equality is expensive and unreliable."""
    return {id(part): index for index, part in enumerate(parts_of(score))}


def assign_part_identity(new_part, source_part, suffix: str = "") -> None:
    """Copy part identifiers.

    Parsed music21 part IDs are often numeric and trigger warnings about possible memory addresses.
    Reuse only plausible identifiers.
    """
    raw = getattr(source_part, "id", None)
    if raw and not str(raw).isdigit():
        new_part.id = f"{raw}{suffix}"
    part_name = getattr(source_part, "partName", None)
    if part_name:
        new_part.partName = f"{part_name}{suffix}" if suffix else part_name


def measure_len(measure) -> float:
    duration = float(measure.duration.quarterLength)
    if duration > 0:
        return duration
    bar = measure.barDuration
    return float(bar.quarterLength) if bar else 4.0


def first_time_signature(part):
    from music21 import meter

    found = part.recurse().getElementsByClass(meter.TimeSignature)
    return found[0] if len(found) else None


def bar_length(part, default: float = 4.0) -> float:
    ts = first_time_signature(part)
    return float(ts.barDuration.quarterLength) if ts else default


def detect_key(score):
    from music21 import key as key_mod

    explicit = score.recurse().getElementsByClass(key_mod.Key)
    if len(explicit):
        return explicit[0]
    try:
        return score.analyze("key")
    except Exception:  # noqa: BLE001 - Continue if analysis fails
        return None


def uses_sharps(k) -> bool:
    if k is None:
        return True
    sharps = getattr(k, "sharps", 0) or 0
    return sharps >= 0


def pc_pitch(pc: int, octave: int, sharps: bool):
    from music21 import pitch

    names = SHARP_NAMES if sharps else FLAT_NAMES
    p = pitch.Pitch(names[pc % 12])
    p.octave = octave
    return p


def map_parts(score, fn):
    """Apply fn to each part and rebuild the Score in the original order."""
    from music21 import stream

    rebuilt = stream.Score()
    if score.metadata is not None:
        rebuilt.metadata = copy.deepcopy(score.metadata)
    for part in parts_of(score):
        result = fn(part)
        if result is not None:
            rebuilt.insert(0, result)
    return rebuilt


def rebuild_part(part, leading=(), trailing=()):
    """Return a new part with measures added at either end.

    Preserve measured structure or flatten added measures for flat parts.
    Mixed structures break MusicXML export.
    """
    from music21 import instrument, stream

    new = stream.Part()
    assign_part_identity(new, part)
    for inst in part.getElementsByClass(instrument.Instrument):
        new.insert(0, copy.deepcopy(inst))

    src_has_measures = bool(part.getElementsByClass(stream.Measure))

    def place(measure, at: float) -> float:
        if src_has_measures:
            new.insert(at, measure)
        else:
            for element in measure:
                new.insert(at + float(element.offset), copy.deepcopy(element))
        return at + measure_len(measure)

    offset = 0.0
    for measure in leading:
        offset = place(measure, offset)
    leading_len = offset

    for element in part:
        if isinstance(element, instrument.Instrument):
            continue
        new.insert(leading_len + float(element.offset), copy.deepcopy(element))
    offset = leading_len + float(part.duration.quarterLength)

    for measure in trailing:
        offset = place(measure, offset)

    if src_has_measures:
        for number, measure in enumerate(new.getElementsByClass(stream.Measure), 1):
            measure.number = number
    return new


def pad_stream(target, limit: float, bar: float):
    """Pad the part to limit while preserving its structure."""
    from music21 import note, stream

    covered = float(target.duration.quarterLength)
    if covered >= limit - 1e-6:
        return target
    if target.getElementsByClass(stream.Measure):
        while float(target.duration.quarterLength) < limit - 1e-6:
            remaining = limit - float(target.duration.quarterLength)
            measure = stream.Measure()
            measure.append(note.Rest(quarterLength=min(bar, remaining)))
            target.insert(float(target.duration.quarterLength), measure)
    else:
        target.insert(covered, note.Rest(quarterLength=limit - covered))
    return target


def rest_measures(count: int, bar: float, start_number: int = 1):
    from music21 import note, stream

    measures = []
    for i in range(count):
        measure = stream.Measure(number=start_number + i)
        measure.append(note.Rest(quarterLength=bar))
        measures.append(measure)
    return measures


def layout_measures(elements, bar: float, start_number: int = 1, label: str | None = None):
    """Fit notes and rests to measures, splitting and tying notes across bar lines."""
    from music21 import expressions, note, stream

    measures: list = []
    current = stream.Measure(number=start_number)
    if label:
        current.insert(0, expressions.TextExpression(label))
    position = 0.0
    queue = [copy.deepcopy(e) for e in elements]

    while queue:
        element = queue.pop(0)
        duration = float(element.duration.quarterLength)
        space = bar - position
        if duration <= space + 1e-9:
            current.insert(position, element)
            position += duration
        else:
            head, tail = element.splitAtQuarterLength(space)
            current.insert(position, head)
            position += space
            queue.insert(0, tail)
        if position >= bar - 1e-9:
            measures.append(current)
            current = stream.Measure(number=start_number + len(measures))
            position = 0.0

    if position > 1e-9:
        current.append(note.Rest(quarterLength=bar - position))
        measures.append(current)
    return measures


def append_content(target, source, limit: float, bar: float, label: str | None = None):
    """Append source to target and pad to limit."""
    from music21 import expressions, instrument, stream

    start = float(target.duration.quarterLength) if len(target) else 0.0
    if not target.getElementsByClass(instrument.Instrument):
        for inst in source.getElementsByClass(instrument.Instrument):
            target.insert(0, copy.deepcopy(inst))
        if source.partName:
            target.partName = source.partName

    source_measures = list(source.getElementsByClass(stream.Measure))
    if source_measures and target.getElementsByClass(stream.Measure):
        for measure in source_measures:
            target.insert(start + float(measure.offset), copy.deepcopy(measure))
    else:
        for element in source.flatten():
            if isinstance(element, instrument.Instrument):
                continue
            target.insert(start + float(element.offset), copy.deepcopy(element))

    if label:
        _insert_label(target, start, label)

    return pad_stream(target, limit, bar)


def _insert_label(part, offset: float, text: str):
    from music21 import expressions, stream

    label = expressions.TextExpression(text)
    for measure in part.getElementsByClass(stream.Measure):
        start = float(measure.offset)
        if start <= offset < start + measure_len(measure):
            measure.insert(offset - start, label)
            return
    part.insert(offset, label)


def insert_into_part(part, offset: float, element):
    """Insert at an absolute offset, preferably within the matching measure."""
    from music21 import stream

    for measure in part.getElementsByClass(stream.Measure):
        start = float(measure.offset)
        if start <= offset < start + measure_len(measure):
            measure.insert(offset - start, element)
            return
    part.insert(offset, element)


# --------------------------------------------------------------------------- #
# Basic transformations
# --------------------------------------------------------------------------- #
def parse_range(spec: str, total: int) -> tuple[int, int]:
    """Parse '1-8', '5-', or '-16' as a one-based inclusive (start, end) pair."""
    spec = spec.strip()
    match = re.match(r"^(\d*)\s*-\s*(\d*)$", spec)
    if not match:
        if spec.isdigit():
            return int(spec), int(spec)
        raise SystemExit(f"Cannot parse bar range {spec!r}. Examples: 1-8, 5-, -16")
    start = int(match.group(1)) if match.group(1) else 1
    end = int(match.group(2)) if match.group(2) else total
    if start < 1 or end > total or start > end:
        raise SystemExit(f"Bar range {spec!r} is outside the score (1-{total})")
    return start, end


def op_sections(score, args, entries: list):
    """Reorder, extract or repeat ranges of measures."""
    from music21 import stream

    ranges: list[tuple[int, int]] = []
    labels: list[str] = []
    if args.sections:
        for spec in args.sections.split(","):
            spec = spec.strip()
            if not spec:
                continue
            ranges.append(spec)  # Resolve against each part's measure count later
    elif args.form:
        if not args.section_bars:
            raise SystemExit("--form requires --section-bars")
        for letter in args.form.strip().upper():
            idx = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".index(letter)
            ranges.append(f"{idx * args.section_bars + 1}-{(idx + 1) * args.section_bars}")
            labels.append(letter)
    elif args.bars:
        ranges.append(args.bars)

    if not ranges:
        return score

    def transform(part):
        measures = list(part.getElementsByClass(stream.Measure))
        if not measures:
            # Add measures to flat MIDI or joined parts before reordering.
            part.makeMeasures(inPlace=True)
            measures = list(part.getElementsByClass(stream.Measure))
        if not measures:
            entries.append({"op": "sections", "detail": f"Cannot build measures for part {part.id}. Skipping it"})
            return part
        total = len(measures)
        new = stream.Part()
        assign_part_identity(new, part)
        from music21 import instrument

        for inst in part.getElementsByClass(instrument.Instrument):
            new.insert(0, copy.deepcopy(inst))

        offset = 0.0
        for i, spec in enumerate(ranges):
            start, end = parse_range(spec, total)
            section_start = offset
            for measure in measures[start - 1 : end]:
                clone = copy.deepcopy(measure)
                new.insert(offset, clone)
                offset += measure_len(clone)
            if labels and i < len(labels):
                _insert_label(new, section_start, labels[i])
        for number, measure in enumerate(new.getElementsByClass(stream.Measure), 1):
            measure.number = number
        return new

    rebuilt = map_parts(score, transform)
    entries.append(
        {
            "op": "sections",
            "detail": f"Reordered sections: {', '.join(ranges)}" + (f" (labels {'/'.join(labels)})" if labels else ""),
        }
    )
    return rebuilt


def op_meter(score, args, entries: list):
    """Rebar in the new meter, splitting and tying notes to preserve pitch and duration."""
    from music21 import clef, instrument, key as key_mod, meter, note, stream

    if not args.meter:
        return score
    ts = meter.TimeSignature(args.meter)
    bar = float(ts.barDuration.quarterLength)

    def transform(part):
        flat = part.flatten()
        new = stream.Part()
        assign_part_identity(new, part)
        for inst in part.getElementsByClass(instrument.Instrument):
            new.insert(0, copy.deepcopy(inst))

        current = stream.Measure(number=1)
        current.insert(0, copy.deepcopy(ts))
        for cls in (clef.Clef, key_mod.Key, key_mod.KeySignature):
            found = flat.getElementsByClass(cls)
            if len(found):
                current.insert(0, copy.deepcopy(found[0]))
        current.sort()

        position = 0.0
        measure_offset = 0.0
        queue = [copy.deepcopy(e) for e in flat.notesAndRests]
        while queue:
            element = queue.pop(0)
            duration = float(element.duration.quarterLength)
            space = bar - position
            if duration <= space + 1e-9:
                current.insert(position, element)
                position += duration
            else:
                head, tail = element.splitAtQuarterLength(space)
                current.insert(position, head)
                position += space
                queue.insert(0, tail)
            if position >= bar - 1e-9:
                new.insert(measure_offset, current)
                measure_offset += bar
                current = stream.Measure(number=len(new.getElementsByClass(stream.Measure)) + 1)
                position = 0.0
        if position > 1e-9:
            new.insert(measure_offset, current)
        return new

    entries.append(
        {
            "op": "meter",
            "detail": f"Rebarred in {args.meter} without changing pitches, durations or rhythm",
        }
    )
    return map_parts(score, transform)


def set_key(score, key_obj):
    from music21 import key as key_mod, stream

    def transform(part):
        for container in list(part.recurse()):
            if not isinstance(container, stream.Stream):
                continue
            for element in list(container.getElementsByClass((key_mod.Key, key_mod.KeySignature))):
                container.remove(element)
        target = part.getElementsByClass(stream.Measure)
        holder = target[0] if len(target) else part
        holder.insert(0, copy.deepcopy(key_obj))
        holder.sort()
        return part

    return map_parts(score, transform)


def transpose_score(score, interval_obj):
    from music21 import key as key_mod

    original = score.recurse().getElementsByClass((key_mod.Key, key_mod.KeySignature))
    orig_key = original[0] if len(original) else None
    transposed = score.transpose(interval_obj)

    tonic = getattr(orig_key, "tonic", None) if orig_key is not None else None
    if tonic is not None:
        mode = orig_key.mode if isinstance(orig_key, key_mod.Key) else "major"
        new_tonic = tonic.transpose(interval_obj)
        transposed = set_key(transposed, key_mod.Key(new_tonic.name, mode or "major"))
    return transposed


def parse_key(spec: str):
    """Parse 'G major', 'Bb' or 'f# minor' for music21 Key, which rejects embedded spaces."""
    from music21 import key as key_mod

    tokens = spec.replace("-", " ").split()
    if not tokens:
        raise SystemExit("--to-key cannot be empty")
    tonic = tokens[0]
    mode = tokens[1].lower() if len(tokens) > 1 else "major"
    try:
        return key_mod.Key(tonic, mode)
    except Exception as exc:  # noqa: BLE001
        raise SystemExit(f"Cannot parse key {spec!r} (examples: 'G major', 'E minor', 'Bb'): {exc}")


def op_transpose(score, args, entries: list):
    from music21 import interval, key as key_mod

    if args.transpose:
        spec = args.transpose.strip()
        try:
            iv = interval.Interval(int(spec)) if re.fullmatch(r"[+-]?\d+", spec) else interval.Interval(spec)
        except Exception as exc:  # noqa: BLE001
            raise SystemExit(f"Cannot parse transposition {spec!r} (examples: +2, -3, M2, P5): {exc}")
        score = transpose_score(score, iv)
        entries.append({"op": "transpose", "detail": f"Transposed by {iv.name} ({spec})"})

    if args.octave:
        score = transpose_score(score, interval.Interval(12 * args.octave))
        entries.append({"op": "octave", "detail": f"Shifted all parts by {args.octave:+d} octaves"})

    if args.to_key:
        current = detect_key(score)
        target = parse_key(args.to_key)
        if current is None:
            raise SystemExit("Could not identify the original key. Specify the interval with --transpose")
        iv = interval.Interval(current.tonic, target.tonic)
        score = transpose_score(score, iv)
        score = set_key(score, target)
        entries.append({"op": "to-key", "detail": f"Transposed to {target.name} from {current.name} ({iv.name})"})
    return score


def op_tempo(score, args, entries: list):
    from music21 import stream, tempo

    bpm = args.tempo
    if bpm is None and args.tempo_scale:
        marks = score.recurse().getElementsByClass(tempo.MetronomeMark)
        base = marks[0].number if len(marks) and marks[0].number else 120
        bpm = base * args.tempo_scale
    if bpm is None:
        return score

    def transform(part):
        for container in list(part.recurse()):
            if not isinstance(container, stream.Stream):
                continue
            for mark in list(container.getElementsByClass(tempo.MetronomeMark)):
                container.remove(mark)
        return part

    score = map_parts(score, transform)
    first = parts_of(score)[0]
    mark = tempo.MetronomeMark(number=round(bpm))
    insert_into_part(first, 0.0, mark)
    entries.append({"op": "tempo", "detail": f"Set tempo to {round(bpm)} BPM"})
    return score


def op_instrument(score, args, entries: list):
    from music21 import instrument

    if not args.instrument:
        return score
    try:
        inst = instrument.fromString(args.instrument)
    except Exception as exc:  # noqa: BLE001
        raise SystemExit(
            f"music21 does not recognize instrument {args.instrument!r} ({exc}). "
            "Examples: Violin, Flute, Clarinet, Trumpet, Acoustic Guitar, Piano, Violoncello"
        )

    parts = parts_of(score)
    targets = parts if args.instrument_part is None else [parts[args.instrument_part]]
    for part in targets:
        for old in list(part.getElementsByClass(instrument.Instrument)):
            part.remove(old)
        part.insert(0, copy.deepcopy(inst))
        if inst.partName:
            part.partName = inst.partName
    scope = "All parts" if args.instrument_part is None else f"Part {args.instrument_part}"
    entries.append({"op": "instrument", "detail": f"{scope} changed to {inst.partName or args.instrument}"})
    return score


# --------------------------------------------------------------------------- #
# Harmonization
# --------------------------------------------------------------------------- #
def choose_chord(pcs: list[int], scale_pcs: set[int], key_obj, prev_root, is_last: bool) -> dict:
    best = None
    for root in range(12):
        for quality, intervals in CHORD_QUALITIES.items():
            tones = {(root + i) % 12 for i in intervals}
            hits = sum(1 for pc in pcs if pc in tones)
            misses = len(pcs) - hits
            score = 3.0 * hits - 1.5 * misses
            if root in scale_pcs:
                score += 1.0
            if tones <= scale_pcs:
                score += 0.8
            if pcs and root == pcs[0]:
                score += 0.6  # Favor roots on strong beats for stability
            if prev_root is not None and root == prev_root:
                score += 0.2
            if is_last and key_obj is not None and root == key_obj.tonic.pitchClass:
                score += 2.0  # Favor a final tonic
            if len(intervals) == 4:
                score -= 0.4  # Prefer triads unless a seventh fits substantially better
            candidate = (score, root, quality)
            if best is None or candidate[0] > best[0]:
                best = candidate
    _, root, quality = best
    return {
        "root": root,
        "quality": quality,
        "tones": [(root + i) % 12 for i in CHORD_QUALITIES[quality]],
    }


def bass_pitch(pc: int, sharps: bool):
    for octave in (2, 3):
        p = pc_pitch(pc, octave, sharps)
        if 40 <= p.midi <= 50:  # E2–D3
            return p
    return pc_pitch(pc, 2, sharps)


def chord_pitch(pc: int, sharps: bool):
    for octave in (3, 4):
        p = pc_pitch(pc, octave, sharps)
        if 55 <= p.midi <= 67:  # G3–G4
            return p
    return pc_pitch(pc, 4, sharps)


def _arp_pattern(root, triad):
    """Ascend to the root an octave above and descend for arpeggios."""
    from music21 import pitch

    midis = sorted({root.midi} | {p.midi for p in triad})
    up = [pitch.Pitch(midi=m) for m in midis]
    return up + [up[0].transpose(12)] + list(reversed(up[1:]))


def _alberti_pattern(root, triad):
    """Use low–high–middle–high for Alberti bass."""
    from music21 import pitch

    midis = sorted({root.midi} | {p.midi for p in triad})
    low, high = midis[0], midis[-1]
    middle = midis[len(midis) // 2]
    return [pitch.Pitch(midi=m) for m in (low, high, middle, high)]


def accompaniment_events(start: float, duration: float, chord: dict, style: str, sharps: bool, ts):
    """Return (offset, element) pairs with durations clipped to the interval."""
    from music21 import chord as chord_mod, note

    # Keep block, waltz and bass low and broken chords midrange to limit ledger lines.
    uses_bass = style in ("block", "waltz", "bass")
    root = bass_pitch(chord["root"], sharps) if uses_bass else chord_pitch(chord["root"], sharps)
    triad = [chord_pitch(pc, sharps) for pc in chord["tones"][:3]]
    events: list = []

    def add(offset: float, element, length: float):
        length = min(length, duration - offset)
        if length <= 1e-6:
            return
        element.duration.quarterLength = length
        events.append((start + offset, element))

    if style == "block":
        block = chord_mod.Chord([root] + triad)
        add(0.0, block, min(duration, 4.0))
    elif style == "arpeggio":
        pattern = _arp_pattern(root, triad)
        step = 0.5 if duration >= 1.0 else 0.25
        offset, i = 0.0, 0
        while offset < duration - 1e-6:
            add(offset, note.Note(pattern[i % len(pattern)]), step)
            offset += step
            i += 1
    elif style == "alberti":
        pattern = _alberti_pattern(root, triad)
        step = 0.5 if duration >= 1.0 else 0.25
        offset, i = 0.0, 0
        while offset < duration - 1e-6:
            add(offset, note.Note(pattern[i % len(pattern)]), step)
            offset += step
            i += 1
    elif style == "waltz":
        beat = float(ts.beatDuration.quarterLength) if ts is not None else 1.0
        add(0.0, note.Note(root), beat)
        offset = beat
        while offset < duration - 1e-6:
            add(offset, chord_mod.Chord(triad), beat)
            offset += beat
    elif style == "bass":
        half = duration / 2
        add(0.0, note.Note(root), half)
        fifth = root.transpose(7)
        add(half, note.Note(fifth), duration - half)
    else:  # pragma: no cover - argparse limits choices
        raise SystemExit(f"Unknown accompaniment style: {style}")

    # Pad remaining time
    covered = sum(float(e.duration.quarterLength) for _, e in events)
    if covered < duration - 1e-6:
        events.append((start + covered, note.Rest(quarterLength=duration - covered)))
    return events


def copy_repeat_structure(source_part, target_part) -> int:
    """Copy bar lines, repeats and endings between parts and return the number synchronized.

    Accompaniment comes from chord events. makeMeasures creates plain measures.
    Without repeats only the melody expands in MIDI, leaving it unaccompanied later.

    Match by measure offset. A pickup can start melody numbering at zero
    while rebuilt accompaniment starts at one, shifting repeat marks by a bar.

    music21 stores leftBarline in _elements at offset zero and
    rightBarline in _endElements. Endings use spanner.RepeatBracket
    on the part. Use properties and rebuild RepeatBracket separately.
    Copying only elements loses backward repeats when clearing right bar lines.
    Missing endings can extend accompaniment to 17 bars against 16 of melody.
    """
    from music21 import bar, repeat, spanner, stream

    source_measures = list(source_part.getElementsByClass(stream.Measure))
    target_measures = list(target_part.getElementsByClass(stream.Measure))
    if not source_measures or not target_measures:
        return 0

    by_offset: dict[float, object] = {}
    for measure in target_measures:
        by_offset.setdefault(round(float(measure.offset), 6), measure)

    changed = 0
    for source_measure in source_measures:
        target_measure = by_offset.get(round(float(source_measure.offset), 6))
        if target_measure is None:
            continue  # Skip unmatched measures to preserve alignment
        touched = False
        # Assigning None also clears the right bar line in _endElements.
        target_measure.leftBarline = None
        target_measure.rightBarline = None
        for cls in (bar.Barline, repeat.RepeatMark, repeat.RepeatExpression):
            for existing in list(target_measure.getElementsByClass(cls)):
                target_measure.remove(existing)
        for attr in ("leftBarline", "rightBarline"):
            value = getattr(source_measure, attr, None)
            if value is None:
                continue
            setattr(target_measure, attr, copy.deepcopy(value))
            touched = True
        # Copy signs such as Segno and Coda by offset. Properties handle bar lines.
        for cls in (repeat.RepeatMark, repeat.RepeatExpression):
            for element in source_measure.getElementsByClass(cls):
                target_measure.insert(element.offset, copy.deepcopy(element))
                touched = True
        if touched:
            changed += 1

    for bracket in list(source_part.getElementsByClass(spanner.RepeatBracket)):
        targets = []
        for element in bracket.getSpannedElements():
            if not isinstance(element, stream.Measure):
                targets = []
                break
            match = by_offset.get(round(float(element.offset), 6))
            if match is None:
                targets = []  # Skip entire endings with missing measures
                break
            targets.append(match)
        if not targets:
            continue
        target_part.insert(
            0,
            spanner.RepeatBracket(
                *targets,
                number=bracket.number,
                overrideDisplay=bracket.overrideDisplay,
            ),
        )
        changed += 1
    return changed


def op_harmonize(score, args, entries: list):
    from music21 import chord as chord_mod, clef, harmony, instrument, note, stream

    if not args.harmonize:
        return score
    melody = melody_part(score)
    ts = first_time_signature(melody)
    bar = bar_length(melody)
    total = float(melody.duration.quarterLength)
    key_obj = detect_key(score)
    sharps = uses_sharps(key_obj)
    scale_pcs = (
        {p.pitchClass for p in key_obj.getScale().getPitches()} if key_obj is not None else set(range(12))
    )

    flat_notes = list(melody.flatten().notes)
    per_bar = max(1, args.chord_per_bar)
    segment_length = bar / per_bar
    segments = []
    start = 0.0
    while start < total - 1e-6:
        end = min(start + segment_length, total)
        segment_notes = [n for n in flat_notes if start - 1e-6 <= float(n.offset) < end - 1e-6]
        segments.append((start, end - start, segment_notes))
        start = end

    chords = []
    prev_root = None
    for i, (_, _, segment_notes) in enumerate(segments):
        pcs: list[int] = []
        for element in segment_notes:
            if isinstance(element, note.Note):
                pcs.append(element.pitch.pitchClass)
            elif isinstance(element, chord_mod.Chord):
                pcs.extend(p.pitchClass for p in element.pitches)
        if pcs:
            chosen = choose_chord(pcs, scale_pcs, key_obj, prev_root, is_last=(i == len(segments) - 1))
        elif prev_root is not None:
            chosen = next(c for c in chords if c["root"] == prev_root)
        else:
            tonic_pc = key_obj.tonic.pitchClass if key_obj is not None else 0
            mode = (getattr(key_obj, "mode", "major") or "major") if key_obj is not None else "major"
            intervals = TRIAD_BY_MODE.get(mode, (0, 4, 7))
            chosen = {
                "root": tonic_pc,
                "quality": "diminished" if intervals == (0, 3, 6) else ("minor" if intervals == (0, 3, 7) else "major"),
                "tones": [(tonic_pc + i) % 12 for i in intervals],
            }
        chords.append(chosen)
        prev_root = chosen["root"]

    # Add chord symbols to the melody
    for (start, _, _), chord in zip(segments, chords):
        symbol = harmony.ChordSymbol(
            root=pc_pitch(chord["root"], 4, sharps).name,
            kind=CHORDSYMBOL_KIND[chord["quality"]],
        )
        insert_into_part(melody, start, symbol)

    # Accompaniment
    accompaniment = stream.Part()
    accompaniment.id = "accompaniment"
    try:
        inst = instrument.fromString(args.accompaniment_instrument)
    except Exception:  # noqa: BLE001
        inst = instrument.fromString("Acoustic Guitar")
    accompaniment.insert(0, inst)
    accompaniment.partName = inst.partName or "Accompaniment"
    accompaniment.insert(
        0,
        clef.BassClef() if args.harmonize in ("block", "waltz", "bass") else clef.TrebleClef(),
    )
    if ts is not None:
        accompaniment.insert(0, copy.deepcopy(ts))  # Otherwise makeMeasures assumes 4/4

    for (start, duration, _), chord in zip(segments, chords):
        for offset, element in accompaniment_events(start, duration, chord, args.harmonize, sharps, ts):
            accompaniment.insert(offset, element)

    # Pad with flat rests to melody length before adding measures.
    covered = float(accompaniment.duration.quarterLength)
    if covered < total - 1e-6:
        accompaniment.insert(covered, note.Rest(quarterLength=total - covered))
    accompaniment.makeMeasures(inPlace=True)

    # Chord-derived accompaniment lacks repeats. Copy them so MIDI expands
    # both parts and the melody stays accompanied.
    repeats = copy_repeat_structure(melody, accompaniment)

    score.append(accompaniment)
    names = sorted({f"{pc_pitch(c['root'], 4, sharps).name} {c['quality']}" for c in chords})
    entries.append(
        {
            "op": "harmonize",
            "detail": (
                f"Harmonized with {args.harmonize} accompaniment, {per_bar} chords per bar, "
                f"instrument {inst.partName or args.accompaniment_instrument}. "
                f"Chords: {', '.join(names)} (heuristic selection without manual verification)"
                + (f". Synchronized {repeats} repeat or ending marks with the melody" if repeats else "")
            ),
        }
    )
    return score


# --------------------------------------------------------------------------- #
# Melodic variations
# --------------------------------------------------------------------------- #
def scale_pool(key_obj):
    from music21 import pitch

    if key_obj is None:
        return []
    pool = []
    for octave in range(1, 8):
        for sp in key_obj.getScale().getPitches():
            p = pitch.Pitch(sp.name)
            p.octave = octave
            pool.append(p)
    pool.sort(key=lambda p: p.midi)
    return pool


def diatonic_neighbor(p, key_obj, direction: int):
    from music21 import interval

    pool = scale_pool(key_obj)
    if not pool:
        return p.transpose(interval.Interval("M2" if direction > 0 else "-M2"))
    if direction > 0:
        higher = [q for q in pool if q.midi > p.midi]
        return higher[0] if higher else p.transpose(interval.Interval("M2"))
    lower = [q for q in pool if q.midi < p.midi]
    return lower[-1] if lower else p.transpose(interval.Interval("-M2"))


def shift_diatonic(p, key_obj, steps: int):
    pool = scale_pool(key_obj)
    if not pool:
        return p.transpose(steps)
    idx = min(range(len(pool)), key=lambda i: abs(pool[i].midi - p.midi))
    return pool[max(0, min(len(pool) - 1, idx + steps))]


def _note_containers(part):
    from music21 import stream

    return [c for c in part.recurse() if isinstance(c, stream.Stream)]


def apply_ornament(part, density: float, rng: random.Random, key_obj) -> int:
    """Replace long notes with an audible neighbor and the original pitch in MIDI."""
    from music21 import note

    changed = 0
    for container in _note_containers(part):
        for element in list(container.getElementsByClass(note.Note)):
            length = float(element.duration.quarterLength)
            if length < 1.0 or rng.random() > density:
                continue
            grace = min(0.25, length / 4)
            neighbor = diatonic_neighbor(element.pitch, key_obj, 1 if rng.random() < 0.7 else -1)
            head = note.Note(neighbor)
            head.duration.quarterLength = grace
            tail = copy.deepcopy(element)
            tail.duration.quarterLength = length - grace
            offset = float(element.offset)
            container.remove(element)
            container.insert(offset, head)
            container.insert(offset + grace, tail)
            changed += 1
    return changed


def apply_rhythm(part, density: float, rng: random.Random) -> int:
    """Subdivide a sustained note into repeated notes of the same pitch."""
    from music21 import chord as chord_mod, note

    changed = 0
    for container in _note_containers(part):
        for element in list(container.getElementsByClass((note.Note, chord_mod.Chord))):
            length = float(element.duration.quarterLength)
            if length < 1.0 or rng.random() > density:
                continue
            half = length / 2
            head = copy.deepcopy(element)
            head.duration.quarterLength = half
            head.tie = None
            tail = copy.deepcopy(element)
            tail.duration.quarterLength = half
            tail.tie = None
            offset = float(element.offset)
            container.remove(element)
            container.insert(offset, head)
            container.insert(offset + half, tail)
            changed += 1
    return changed


def motif_elements(part, bars: int):
    from music21 import stream

    measures = list(part.getElementsByClass(stream.Measure))
    if len(measures) < bars:
        return None
    elements = []
    for measure in measures[:bars]:
        elements.extend(copy.deepcopy(e) for e in measure.notesAndRests)
    return elements


def transform_motif(elements, transform: str, key_obj, steps: int):
    from music21 import note

    out = [copy.deepcopy(e) for e in elements]
    if transform == "sequence":
        for element in out:
            if isinstance(element, note.Note):
                element.pitch = shift_diatonic(element.pitch, key_obj, steps)
    elif transform == "inversion":
        pitches = [e.pitch for e in out if isinstance(e, note.Note)]
        if pitches:
            axis = pitches[0].midi
            for element in out:
                if isinstance(element, note.Note):
                    mirrored = 2 * axis - element.pitch.midi
                    element.pitch.midi = max(36, min(88, mirrored))
    elif transform == "retrograde":
        out = list(reversed(out))
    else:  # pragma: no cover
        raise SystemExit(f"Unknown motif transformation: {transform}")
    return out


def op_vary(score, args, entries: list):
    from music21 import instrument, interval, stream

    modes = args.vary or []
    if not modes:
        return score
    rng = random.Random(args.seed)
    key_obj = detect_key(score)
    melody = melody_part(score)

    for mode in modes:
        if mode == "ornament":
            count = apply_ornament(melody, args.vary_density, rng, key_obj)
            entries.append({"op": "vary:ornament", "detail": f"Added {count} neighbor-note ornaments (density {args.vary_density})"})
        elif mode == "rhythm":
            count = apply_rhythm(melody, args.vary_density, rng)
            entries.append({"op": "vary:rhythm", "detail": f"Subdivided {count} notes (density {args.vary_density})"})
        elif mode == "octave":
            doubling = copy.deepcopy(melody)
            assign_part_identity(doubling, melody, suffix="-doubling")
            doubling.transpose(interval.Interval(12 * args.doubling_octave), inPlace=True)
            try:
                inst = instrument.fromString(args.doubling_instrument)
                for old in list(doubling.getElementsByClass(instrument.Instrument)):
                    doubling.remove(old)
                doubling.insert(0, inst)
                doubling.partName = inst.partName or args.doubling_instrument
            except Exception as exc:  # noqa: BLE001
                entries.append({"op": "vary:octave", "detail": f"Doubling instrument {args.doubling_instrument!r} unavailable. Kept the original ({exc})"})
            score.append(doubling)
            entries.append({"op": "vary:octave", "detail": f"Added a doubling part ({args.doubling_octave:+d} octaves)"})
        elif mode == "motif":
            elements = motif_elements(melody, args.motif_bars)
            if not elements:
                entries.append({"op": "vary:motif", "detail": f"Fewer than {args.motif_bars} bars. Skipped motif transformation"})
                continue
            bar = bar_length(melody)
            transforms = [t.strip() for t in args.motif_transforms.split(",") if t.strip()]
            appended = []
            for i, transform in enumerate(transforms):
                varied = transform_motif(elements, transform, key_obj, steps=2 * (i + 1))
                appended += layout_measures(varied, bar, start_number=1, label=f"Var. {i + 1} ({transform})")
            extra = sum(measure_len(m) for m in appended)
            new_total = float(melody.duration.quarterLength) + extra
            index_map = part_index_map(score)
            mel_index = melody_index(score)

            def transform_part(part, index):
                if index == mel_index:
                    return rebuild_part(part, trailing=appended)
                return pad_stream(part, new_total, bar)

            score = map_parts(score, lambda p: transform_part(p, index_map[id(p)]))
            entries.append(
                {
                    "op": "vary:motif",
                    "detail": f"Used the first {args.motif_bars} bars as a motif and appended {len(transforms)} variations ({', '.join(transforms)})",
                }
            )
    return score


# --------------------------------------------------------------------------- #
# Structural changes
# --------------------------------------------------------------------------- #
def tonic_triad(key_obj, sharps: bool):
    if key_obj is None:
        pcs = [0, 4, 7]
    else:
        mode = getattr(key_obj, "mode", "major") or "major"
        pcs = [(key_obj.tonic.pitchClass + i) % 12 for i in TRIAD_BY_MODE.get(mode, (0, 4, 7))]
    return pcs


def op_intro(score, args, entries: list):
    from music21 import note

    if not args.intro:
        return score
    melody = melody_part(score)
    bar = bar_length(melody)
    key_obj = detect_key(score)
    sharps = uses_sharps(key_obj)
    pcs = tonic_triad(key_obj, sharps)
    pattern = [
        chord_pitch(pcs[0], sharps),
        chord_pitch(pcs[1], sharps),
        chord_pitch(pcs[2], sharps),
        chord_pitch(pcs[0], sharps).transpose(12),
        chord_pitch(pcs[2], sharps),
        chord_pitch(pcs[1], sharps),
    ]
    total = args.intro * bar
    elements = []
    offset, i = 0.0, 0
    while offset < total - 1e-6:
        length = min(0.5, total - offset)
        element = note.Note(pattern[i % len(pattern)])
        element.duration.quarterLength = length
        elements.append(element)
        offset += length
        i += 1
    if elements:
        elements[-1].pitch = chord_pitch(pcs[0], sharps)  # Land on the tonic

    intro = layout_measures(elements, bar, start_number=1, label="Intro")
    filler = rest_measures(args.intro, bar)
    index_map = part_index_map(score)
    mel_index = melody_index(score)
    score = map_parts(
        score,
        lambda p: rebuild_part(p, leading=intro if index_map[id(p)] == mel_index else filler),
    )
    entries.append({"op": "intro", "detail": f"Added a {args.intro}-bar introduction (arpeggiated tonic chord resolving to the tonic)"})
    return score


def op_outro(score, args, entries: list):
    from music21 import chord as chord_mod, expressions, note

    if not args.outro:
        return score
    melody = melody_part(score)
    bar = bar_length(melody)
    key_obj = detect_key(score)
    sharps = uses_sharps(key_obj)
    pcs = tonic_triad(key_obj, sharps)
    descending = [
        chord_pitch(pcs[0], sharps).transpose(12),
        chord_pitch(pcs[2], sharps),
        chord_pitch(pcs[1], sharps),
        chord_pitch(pcs[0], sharps),
    ]

    elements = []
    body = (args.outro - 1) * bar
    offset, i = 0.0, 0
    while offset < body - 1e-6:
        length = min(0.5, body - offset)
        element = note.Note(descending[i % len(descending)])
        element.duration.quarterLength = length
        elements.append(element)
        offset += length
        i += 1

    final = chord_mod.Chord(
        [
            chord_pitch(pcs[0], sharps),
            chord_pitch(pcs[1], sharps),
            chord_pitch(pcs[2], sharps),
            chord_pitch(pcs[0], sharps).transpose(12),
        ]
    )
    final.duration.quarterLength = bar
    final.expressions.append(expressions.Fermata())
    elements.append(final)

    outro = layout_measures(elements, bar, start_number=1, label="Outro")
    filler = rest_measures(args.outro, bar)
    index_map = part_index_map(score)
    mel_index = melody_index(score)
    score = map_parts(
        score,
        lambda p: rebuild_part(p, trailing=outro if index_map[id(p)] == mel_index else filler),
    )
    entries.append({"op": "outro", "detail": f"Added a {args.outro}-bar ending (descending arpeggio and tonic chord with fermata)"})
    return score


def _score_title(score) -> str | None:
    meta = score.metadata
    return getattr(meta, "title", None) if meta is not None else None


def op_append(score, args, entries: list):
    from music21 import metadata as metadata_mod, note, stream

    files = args.append or []
    if not files:
        return score
    pieces = [(score, _score_title(score) or "Piece 1")]
    for path in files:
        piece = load_score(path)
        pieces.append((piece, _score_title(piece) or Path(path).stem))

    max_parts = max(len(p.parts) for p, _ in pieces)
    merged = [stream.Part() for _ in range(max_parts)]
    for piece, title in pieces:
        duration = float(piece.duration.quarterLength)
        bar = bar_length(parts_of(piece)[0])
        for index in range(max_parts):
            target = merged[index]
            source = parts_of(piece)[index] if index < len(piece.parts) else None
            if source is None:
                source = stream.Part()
                source.append(note.Rest(quarterLength=duration))
            append_content(target, source, duration, bar, label=title if index == 0 else None)

    rebuilt = stream.Score()
    rebuilt.metadata = copy.deepcopy(score.metadata) if score.metadata is not None else metadata_mod.Metadata()
    if args.suite_title:
        rebuilt.metadata.title = args.suite_title
    for part in merged:
        rebuilt.insert(0, part)

    entries.append({"op": "append", "detail": f"Joined {len(pieces)} pieces into a suite: {', '.join(t for _, t in pieces)}"})
    return rebuilt


# --------------------------------------------------------------------------- #
# Arguments and dispatch
# --------------------------------------------------------------------------- #
def add_compose_args(parser: argparse.ArgumentParser) -> None:
    basic = parser.add_argument_group("Arrangement · Basic transformations")
    basic.add_argument("--transpose", help="Transpose by semitones (+2/-3) or interval name (M2, P5)")
    basic.add_argument("--to-key", help="Transpose to a key such as 'G major' or 'E minor'")
    basic.add_argument("--octave", type=int, help="Shift all parts by octaves, e.g. 1 or -1")
    basic.add_argument("--tempo", type=float, help="Tempo in BPM")
    basic.add_argument("--tempo-scale", type=float, help="Scale the tempo by a factor such as 1.15")
    basic.add_argument("--meter", help="Change meter and rebar, e.g. 3/4 or 6/8")
    basic.add_argument("--bars", help="Extract bars, e.g. 1-8, 5-, -16")
    basic.add_argument("--instrument", help="Change instrument, e.g. Violin, Flute, Acoustic Guitar")
    basic.add_argument("--instrument-part", type=int, help="Change only this part (zero-based index)")

    harmony_group = parser.add_argument_group("Arrangement · Harmony")
    harmony_group.add_argument(
        "--harmonize",
        choices=["block", "arpeggio", "alberti", "waltz", "bass"],
        help="Add chord symbols and generate an accompaniment part",
    )
    harmony_group.add_argument("--chord-per-bar", type=int, default=1, help="Chords per bar (default 1)")
    harmony_group.add_argument("--accompaniment-instrument", default="Acoustic Guitar", help="Accompaniment instrument")

    vary = parser.add_argument_group("Arrangement · Melodic variations")
    vary.add_argument(
        "--vary",
        action="append",
        choices=["ornament", "rhythm", "motif", "octave"],
        help="Repeatable: ornament with neighbor notes, subdivide rhythm, transform a motif, or double at the octave",
    )
    vary.add_argument("--vary-density", type=float, default=0.5, help="Variation density from 0 to 1 (default 0.5)")
    vary.add_argument("--seed", type=int, default=42, help="Random seed for reproducibility (default 42)")
    vary.add_argument("--motif-bars", type=int, default=2, help="Opening bars to use as a motif (default 2)")
    vary.add_argument(
        "--motif-transforms",
        default="sequence,inversion",
        help="Comma-separated motif transformations: sequence,inversion,retrograde",
    )
    vary.add_argument("--doubling-octave", type=int, default=1, help="Octave shift for doubling (default +1)")
    vary.add_argument("--doubling-instrument", default="Flute", help="Doubling instrument")

    structure = parser.add_argument_group("Arrangement · Structure")
    structure.add_argument("--intro", type=int, help="Number of introduction bars to add")
    structure.add_argument("--outro", type=int, help="Number of ending bars to add")
    structure.add_argument("--form", help="Reorder sections, e.g. AABA (requires --section-bars)")
    structure.add_argument("--section-bars", type=int, help="Bars per section")
    structure.add_argument("--sections", help="Explicit section ranges, e.g. '1-8,9-16,1-8'")
    structure.add_argument("--append", nargs="+", help="Append other scores to form a suite")
    structure.add_argument("--suite-title", help="Suite title")


ORDER = [
    ("append", op_append),
    ("sections", op_sections),
    ("meter", op_meter),
    ("transpose", op_transpose),
    ("tempo", op_tempo),
    ("instrument", op_instrument),
    ("vary", op_vary),
    ("harmonize", op_harmonize),
    ("intro", op_intro),
    ("outro", op_outro),
]


def apply_ops(score, args) -> tuple[object, list[dict]]:
    """Run arrangement operations in fixed order and return (new score, change log)."""
    entries: list[dict] = []
    for name, func in ORDER:
        before = len(entries)
        score = func(score, args, entries)
        if len(entries) == before and name not in ("append", "sections"):
            continue
    return score, entries


def has_compose_ops(args) -> bool:
    flags = [
        "transpose", "to_key", "octave", "tempo", "tempo_scale", "meter", "bars", "instrument",
        "harmonize", "vary", "intro", "outro", "form", "sections", "append",
    ]
    return any(getattr(args, f, None) for f in flags)


def main() -> int:
    parser = argparse.ArgumentParser(description="Arrange a score and export MusicXML")
    parser.add_argument("--input", required=True, help="Input score (.abc / .musicxml / .mxl / .mid)")
    add_compose_args(parser)
    add_out_dir_arg(parser)
    parser.add_argument("--name", help="Output filename without extension")
    parser.add_argument("--json", action="store_true", help="Print JSON")
    args = parser.parse_args()

    ensure_runtime()
    slug = slugify(args.name or Path(args.input).stem)
    out_dir = ensure_music_dir(args.out_dir, slug)

    score = load_score(args.input)
    score, entries = apply_ops(score, args)

    path = save_score(score, out_dir / f"{slug}.arranged.musicxml")
    summary = {
        "input": str(Path(args.input).expanduser().resolve()),
        "output": str(path),
        "arrangement": entries,
        "parts": len(score.parts),
        "notes": len(score.recurse().notes),
        "duration_ql": float(score.duration.quarterLength),
    }
    write_json(out_dir / f"{slug}.compose.json", summary)

    if args.json:
        import json

        print(json.dumps(summary, ensure_ascii=False, indent=2))
    else:
        print(f"Output: {path}")
        print(f"Size: {summary['parts']} parts / {summary['notes']} notes / {summary['duration_ql']:.1f} quarter notes")
        if entries:
            print("Arrangement log:")
            for entry in entries:
                print(f"  - [{entry['op']}] {entry['detail']}")
        else:
            print("No arrangement requested. Converted format only")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

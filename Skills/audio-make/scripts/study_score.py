#!/usr/bin/env python3
"""只读查看各声部的小节证据，或定位两条单旋律中可移调的相同音程串。"""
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
        names = ", ".join(f"{i} {p.partName or '未命名'}" for i, p in enumerate(parts))
        raise ValueError(f"请用 {option} 指定声部序号（从 0 开始）：{names}")
    return parts[index]


def show_part(part, start, bars):
    from music21 import harmony, key, meter, stream, tempo

    measures = list(part.getElementsByClass(stream.Measure))
    if not measures:
        measures = list(part.makeMeasures().getElementsByClass(stream.Measure))
    if start > len(measures):
        raise ValueError(f"起始位置超出范围，共 {len(measures)} 小节")
    for i, measure in enumerate(measures[start - 1:start - 1 + bars], start):
        marks = []
        for item in measure.recurse():
            if isinstance(item, meter.TimeSignature):
                marks.append(item.ratioString)
            elif isinstance(item, key.Key):
                marks.append(str(item))
            elif isinstance(item, key.KeySignature):
                marks.append(f"调号 {item.sharps:+d}")
            elif isinstance(item, tempo.MetronomeMark) and item.number is not None:
                marks.append(f"{item.referent.type}={item.number}")
        events = []
        for event in measure.flatten().notesAndRests:
            if isinstance(event, harmony.Harmony):
                label = event.figure
            elif event.isRest:
                label = "休"
            else:
                label = "+".join(p.nameWithOctave for p in event.pitches) or "打击"
            events.append(f"{event.offset}:{label}/{event.quarterLength}")
        label = f"#{i} (m.{measure.number}{measure.numberSuffix or ''})"
        print("  " + "  ".join([label, *marks, *events]))


def melody(part):
    from music21 import harmony, instrument, note

    instruments = part.recurse().getElementsByClass(instrument.Instrument)
    if any(i.midiChannel == 9 or isinstance(i, instrument.UnpitchedPercussion) for i in instruments):
        raise ValueError("打击声部请按节奏人工对照")
    notes = []
    for event in part.flatten().notes:
        if isinstance(event, harmony.Harmony) or event.duration.isGrace:
            continue
        if not isinstance(event, note.Note) or (
            notes and event.offset < notes[-1].offset + notes[-1].quarterLength
        ):
            raise ValueError("请先将和弦或重叠声部缩成单旋律再比较")
        if event.tie is None or event.tie.type == "start":
            notes.append(event)
    if len(notes) < 2:
        raise ValueError("可比较的旋律起音不足两个")
    return notes


def compare(reference, draft):
    def intervals(notes):
        return [b.pitch.ps - a.pitch.ps for a, b in pairwise(notes)]

    def span(notes, start, size):
        segment = notes[start:start + size + 1]
        gaps = [b.offset - a.offset for a, b in pairwise(segment)]
        first, last = segment[0].measureNumber, segment[-1].measureNumber
        location = f"m.{first}–{last}，" if first is not None and last is not None else ""
        preview = ", ".join(map(str, gaps[:16])) + (" …" if len(gaps) > 16 else "")
        return f"{location}起音 {start + 1}–{start + size + 1}，起音间隔（四分音符）{preview}"

    a, b, size = SequenceMatcher(None, intervals(reference), intervals(draft), autojunk=False).find_longest_match()
    if not size:
        print("未找到相同的相邻音程，仍需复核节奏与句法。")
        return
    print(f"最长连续相同音程串覆盖 {size + 1} 个音（允许移调，忽略时值，仅列一处）。")
    print("参考谱", span(reference, a, size))
    print("新作  ", span(draft, b, size))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", help="参考谱文件")
    parser.add_argument("--part", type=int, help="参考声部序号，从 0 开始，查看时默认全部")
    parser.add_argument("--start", type=int, default=1, help="展示起始小节，按谱面顺序从 1 开始")
    parser.add_argument("--bars", type=int, default=4, help="展示小节数，默认 4")
    parser.add_argument("--compare", help="对照新作文件，比较所选声部全长")
    parser.add_argument("--compare-part", type=int, help="新作声部序号，从 0 开始")
    args = parser.parse_args()
    if args.start < 1 or args.bars < 1:
        parser.error("--start 与 --bars 须为正整数")
    if args.compare_part is not None and not args.compare:
        parser.error("--compare-part 需要 --compare")
    ensure_runtime()
    score = load_score(args.reference)
    try:
        if args.compare:
            ref = select_part(score, args.part, "--part")
            draft = select_part(load_score(args.compare), args.compare_part, "--compare-part")
            compare(melody(ref), melody(draft))
            return
        print("小节内位置:音高/时值，单位为四分音符。# 从 1 开始，括号内保留原小节编号。")
        if args.part is not None:
            select_part(score, args.part, "--part")
        for i, part in enumerate(score.parts):
            if args.part is None or i == args.part:
                print(f"[{i}] {part.partName or '未命名'}")
                show_part(part, args.start, args.bars)
    except ValueError as exc:
        parser.error(str(exc))


if __name__ == "__main__":
    main()

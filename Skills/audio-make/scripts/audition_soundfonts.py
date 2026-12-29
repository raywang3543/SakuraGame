"""Search local SoundFont presets or render the same MIDI with several explicit banks."""
from __future__ import annotations

import argparse
import filecmp
from pathlib import Path

from msp_common import SOUNDFONT_SEARCH_DIRS, run_cli
from render_audio import render_wav


def local_banks():
    for directory in SOUNDFONT_SEARCH_DIRS:
        for path in sorted(directory.glob("*")):
            if path.is_file() and path.suffix.lower() in (".sf2", ".sf3"):
                yield path


def search(banks, terms, programs):
    import tinysoundfont as ts

    failed = False
    for path in banks:
        print(f"{path.parent.name}/{path.name}")
        try:
            synth = ts.Synth()
            sfid = synth.sfload(str(path))
            matches = 0
            for bank in range(129):  # Includes drum kits in bank 128.
                for program in programs or range(128):
                    name = synth.sfpreset_name(sfid, bank, program)
                    if name and (not terms or any(t.casefold() in name.casefold() for t in terms)):
                        print(f"  {bank}:{program}  {name}")
                        matches += 1
            if not matches:
                print("  No matching presets")
        except (OSError, RuntimeError, ValueError, ts.SoundFontException) as exc:
            print(f"  Scan failed: {exc}")
            failed = True
    return int(failed)


def used_presets(events, synth):
    """Use the renderer's bank-select logic but retain the requested program on a miss."""
    from tinysoundfont.midi import ControlChange, NoteOn, ProgramChange

    programs = [0] * 16
    selected = [0] * 16
    used = set()
    for event in events:
        ch, action = event.channel, event.action
        if isinstance(action, ControlChange):
            synth.control_change(ch, action.control, action.control_value)
        elif isinstance(action, ProgramChange):
            programs[ch] = action.program
            selected[ch] = synth.program_info(ch)[1]
        elif isinstance(action, NoteOn) and action.velocity:
            used.add((128 if ch == 9 else selected[ch], programs[ch]))
    return sorted(used)


def audition(args, banks):
    import tinysoundfont as ts

    if len(args.soundfonts) < 2:
        raise ValueError("Select at least two distinct SoundFonts")
    paths = []
    for name in args.soundfonts:
        path = next((p for p in banks if p.name == name), Path(name).expanduser()).resolve()
        if not path.is_file() or path.suffix.lower() not in (".sf2", ".sf3"):
            raise ValueError(f"Missing or unsupported SoundFont: {name}")
        if any(path.samefile(other) or filecmp.cmp(path, other, shallow=False) for other in paths):
            raise ValueError(f"Repeated SoundFont: {name}")
        paths.append(path)

    events = ts.midi.load(str(args.midi))
    args.out_dir.mkdir(parents=True, exist_ok=False)
    rendered = 0
    for index, path in enumerate(paths, 1):
        print(f"Candidate {index}: {path}")
        try:
            synth = ts.Synth()
            sfid = synth.sfload(str(path))
            required = used_presets(events, synth)
            if not required:
                raise ValueError("MIDI contains no sounding notes")
            presets = {(b, p): synth.sfpreset_name(sfid, b, p) for b, p in required}
            del synth
            for (bank, program), name in presets.items():
                print(f"  {bank}:{program}  {name or 'MISSING'}")
            if not all(presets.values()):
                print("  Skipped to avoid implicit preset substitution")
                continue
            wav = args.out_dir / f"candidate-{index}.wav"
            info = render_wav(
                args.midi, wav, path, args.sample_rate, args.gain, args.tail_seconds, args.normalize_to
            )
            if not info["peak"]:
                print("  Silent render excluded")
                continue
            print(f"  {wav} ({info['seconds']} s, peak {info['peak']})")
            rendered += 1
        except (OSError, RuntimeError, ValueError, ts.SoundFontException) as exc:
            print(f"  Audition failed: {exc}")
    if rendered < 2:
        raise ValueError("Fewer than two usable renders. Try other suitable banks in a new directory.")
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--query", nargs="+", help="Preset name fragments (match any)")
    parser.add_argument("--program", nargs="+", type=int, help="Zero-based MIDI programs (0-127)")
    parser.add_argument("--midi", type=Path, help="Finished MIDI for candidate WAVs")
    parser.add_argument("--soundfonts", nargs="+", help="Local filenames or paths for comparison")
    parser.add_argument("--out-dir", type=Path, help="New temporary directory for candidate WAVs")
    parser.add_argument("--sample-rate", type=int, default=44100)
    parser.add_argument("--gain", type=float, default=0.6)
    parser.add_argument("--tail-seconds", type=float, default=0.0)
    parser.add_argument("--normalize-to", type=float, default=0.89)
    args = parser.parse_args()
    banks = list(local_banks())
    if args.midi or args.soundfonts or args.out_dir:
        if not (args.midi and args.midi.is_file() and args.soundfonts and args.out_dir):
            parser.error("Rendering requires an existing --midi, --soundfonts and a new --out-dir")
        if args.query or args.program:
            parser.error("Use --query and --program separately from rendering")
        if not 0 <= args.normalize_to <= 1 or args.sample_rate <= 0 or args.tail_seconds < 0 or args.gain <= 0:
            parser.error("Check normalization (0-1), sample rate, gain and tail duration")
        try:
            return audition(args, banks)
        except (OSError, ValueError, RuntimeError) as exc:
            parser.error(str(exc))
    if not banks:
        parser.error("No local SoundFonts found")
    if args.program and any(p not in range(128) for p in args.program):
        parser.error("Use zero-based MIDI programs (0-127)")
    return search(banks, args.query, sorted(set(args.program or [])))


if __name__ == "__main__":
    raise SystemExit(run_cli(main))

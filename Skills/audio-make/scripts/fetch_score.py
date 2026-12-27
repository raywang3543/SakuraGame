#!/usr/bin/env python3
"""Search music21 and thesession.org by keyword and save ABC or MusicXML.

Examples
  # List candidates only
  python3 "$S/scripts/fetch_score.py" --query "cooley's" --list
  # Fetch candidate 1 (default 0), setting 0
  python3 "$S/scripts/fetch_score.py" --query "drowsy maggie" --source session --pick 0 --setting 0
  # Search the music21 corpus by composer or title
  python3 "$S/scripts/fetch_score.py" --query "bach" --source corpus --pick 0
"""
from __future__ import annotations

import argparse
import re
import sys
import time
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

SESSION_BASE = "https://thesession.org"
USER_AGENT = "audio-make/1.0 (+https://thesession.org/api/)"

# Infer ABC meter from tune type because the API omits M: headers.
TYPE_METER = {
    "reel": "4/4",
    "hornpipe": "4/4",
    "strathspey": "4/4",
    "march": "4/4",
    "barndance": "4/4",
    "highland": "4/4",
    "fling": "4/4",
    "set dance": "4/4",
    "country dance": "4/4",
    "air": "4/4",
    "slow air": "4/4",
    "song": "4/4",
    "ballad": "4/4",
    "swing": "4/4",
    "carol": "4/4",
    "tune": "4/4",
    "polka": "2/4",
    "jig": "6/8",
    "slide": "6/8",
    "quadrille": "6/8",
    "slip jig": "9/8",
    "waltz": "3/4",
    "mazurka": "3/4",
}
DEFAULT_METER = "4/4"

# Map form to ABC tempo (referent, BPM). Without a MetronomeMark,
# the 120 BPM fallback often sounds slow for 6/8 and 9/8 tunes.
TYPE_TEMPO = {
    "reel": ("1/4", 120),
    "hornpipe": ("1/4", 108),
    "strathspey": ("1/4", 96),
    "march": ("1/4", 120),
    "barndance": ("1/4", 120),
    "highland": ("1/4", 112),
    "fling": ("1/4", 120),
    "set dance": ("1/4", 108),
    "country dance": ("1/4", 120),
    "air": ("1/4", 72),
    "slow air": ("1/4", 66),
    "song": ("1/4", 76),
    "ballad": ("1/4", 76),
    "swing": ("1/4", 120),
    "carol": ("1/4", 96),
    "tune": ("1/4", 120),
    "polka": ("1/4", 120),
    "jig": ("3/8", 116),
    "slide": ("3/8", 116),
    "quadrille": ("3/8", 112),
    "slip jig": ("3/8", 116),
    "waltz": ("1/4", 120),
    "mazurka": ("1/4", 120),
}
DEFAULT_TEMPO = ("1/4", 120)

MODE_WORDS = {
    "": "major",
    "major": "major",
    "maj": "major",
    "minor": "minor",
    "min": "minor",
    "m": "minor",
    "dorian": "dorian",
    "mixolydian": "mixolydian",
    "phrygian": "phrygian",
    "lydian": "lydian",
    "locrian": "locrian",
    "aeolian": "aeolian",
    "ionian": "ionian",
}


# --------------------------------------------------------------------------- #
# Search
# --------------------------------------------------------------------------- #
def search_session(query: str, limit: int = 10, type_filter: str | None = None) -> list[dict]:
    import requests

    params = {"q": query, "format": "json", "perpage": min(max(limit * 3, 10), 50)}
    resp = requests.get(
        f"{SESSION_BASE}/tunes/search",
        params=params,
        headers={"User-Agent": USER_AGENT},
        timeout=30,
    )
    resp.raise_for_status()
    payload = resp.json()
    candidates = []
    for tune in payload.get("tunes", []):
        kind = (tune.get("type") or "").lower()
        if type_filter and kind != type_filter.lower():
            continue
        candidates.append(
            {
                "source": "session",
                "ref": tune.get("id"),
                "title": tune.get("name"),
                "alias": tune.get("alias"),
                "kind": kind,
                "url": tune.get("url"),
                "member": (tune.get("member") or {}).get("name"),
            }
        )
        if len(candidates) >= limit:
            break
    return candidates


# Cache MetadataEntry by path to keep candidates JSON-serializable.
_CORPUS_ENTRIES: dict[str, object] = {}


def search_corpus(query: str, limit: int = 10) -> list[dict]:
    from music21 import corpus

    bundle = corpus.search(query)
    candidates = []
    for entry in bundle:
        meta = entry.metadata
        _CORPUS_ENTRIES[str(entry.corpusPath)] = entry
        candidates.append(
            {
                "source": "corpus",
                "ref": str(entry.corpusPath),
                "title": getattr(meta, "title", None) or Path(str(entry.corpusPath)).stem,
                "alias": None,
                "kind": getattr(meta, "genre", None),
                "url": f"music21-corpus:{entry.corpusPath}",
                "member": getattr(meta, "composer", None),
            }
        )
        if len(candidates) >= limit:
            break
    return candidates


def search(query: str, source: str, limit: int, type_filter: str | None) -> list[dict]:
    if source == "session":
        return search_session(query, limit, type_filter)
    if source == "corpus":
        return search_corpus(query, limit)
    # In auto mode prefer folk tunes from The Session, then supplement from music21.
    merged: list[dict] = []
    try:
        merged += search_session(query, limit, type_filter)
    except Exception as exc:  # noqa: BLE001
        log(f"thesession.org search failed. Trying the music21 corpus: {exc}")
    if len(merged) < limit:
        try:
            merged += search_corpus(query, limit - len(merged))
        except Exception as exc:  # noqa: BLE001
            log(f"music21 corpus search failed: {exc}")
    return merged


# --------------------------------------------------------------------------- #
# Fetch scores
# --------------------------------------------------------------------------- #
def abc_key_field(raw_key: str) -> tuple[str, str | None]:
    """Convert keys such as 'Edorian', 'Dmajor' and 'Bb' to ABC K: notation."""
    match = re.match(r"^([A-G][b#]?)(.*)$", (raw_key or "").strip())
    if not match:
        return "C major", f"Cannot parse key {raw_key!r}. Using C major"
    tonic, rest = match.group(1), match.group(2).strip().lower()
    mode = MODE_WORDS.get(rest)
    if mode is None:
        return f"{tonic} major", f"Unknown mode {rest!r}. Assuming major"
    return f"{tonic} {mode}", None


def split_leading_fields(body: str) -> tuple[dict[str, str], str]:
    """Extract leading ABC fields and return (field dictionary, remaining body).

    The Session joins lines with ! and some settings begin with fields
    such as K:Cmin. Appending these directly after generated headers can
    cause music21 to consume the tune as key data and silently return zero notes.
    """
    parts = body.split("!")
    fields: dict[str, str] = {}
    index = 0
    while index < len(parts):
        match = re.match(r"^\s*([A-Za-z]):(.*)$", parts[index])
        if not match:
            break
        fields[match.group(1).upper()] = match.group(2).strip()
        index += 1
    return fields, "!".join(parts[index:]).lstrip()


def fetch_session_tune(tune_id: int, setting_index: int = 0) -> dict:
    import requests

    resp = requests.get(
        f"{SESSION_BASE}/tunes/{tune_id}",
        params={"format": "json"},
        headers={"User-Agent": USER_AGENT},
        timeout=30,
    )
    resp.raise_for_status()
    payload = resp.json()
    settings = payload.get("settings") or []
    if not settings:
        raise RuntimeError(f"No usable setting for The Session tune {tune_id}")
    if not 0 <= setting_index < len(settings):
        raise RuntimeError(f"--setting out of range. This tune has {len(settings)} settings")

    setting = settings[setting_index]
    kind = (payload.get("type") or "").lower()
    meter = TYPE_METER.get(kind, DEFAULT_METER)
    warnings = []
    if kind not in TYPE_METER:
        warnings.append(f"Unknown tune type {kind!r}. Assuming meter {DEFAULT_METER}. Verify manually")
    key_field, key_warning = abc_key_field(setting.get("key") or "")
    if key_warning:
        warnings.append(key_warning)

    title = payload.get("name") or f"tune-{tune_id}"
    referent, bpm = TYPE_TEMPO.get(kind, DEFAULT_TEMPO)
    tempo_field = f"{referent}={bpm}"

    body = (setting.get("abc") or "").strip()
    body_fields, body = split_leading_fields(body)

    fields = {"X": "1", "T": title, "M": meter, "L": "1/8", "Q": tempo_field, "K": key_field}
    for letter, value in body_fields.items():
        if letter == "X":
            continue
        if letter in fields:
            if fields[letter] != value:
                warnings.append(f"Using {letter}:{value} from the body instead of API value {fields[letter]}")
            fields[letter] = value
    extras = [letter for letter in body_fields if letter not in fields]

    header = [f"{letter}:{fields[letter]}" for letter in ("X", "T")]
    header += [f"{letter}:{body_fields[letter]}" for letter in extras]
    header += [f"{letter}:{fields[letter]}" for letter in ("M", "L", "Q", "K")]
    abc_text = "\n".join(header) + "\n" + body + "\n"
    return {
        "source": "session",
        "title": title,
        "kind": kind,
        "meter": fields["M"],
        "key": fields["K"],
        "tempo": fields["Q"],
        "url": payload.get("url"),
        "setting_id": setting.get("id"),
        "setting_url": setting.get("url"),
        "setting_count": len(settings),
        "setting_member": (setting.get("member") or {}).get("name"),
        "abc_header": header,
        "abc": abc_text,
        "warnings": warnings,
        "license_note": "Tunes on thesession.org are community contributions. Check rights before public redistribution",
    }


def fetch_corpus_entry(corpus_path: str) -> dict:
    from music21 import corpus

    entry = _CORPUS_ENTRIES.get(str(corpus_path))
    score = None
    errors = []
    # Prefer entry.parse() because corpus.parse() rejects some corpusPath values.
    for loader in (
        (lambda: entry.parse()) if entry is not None else None,
        lambda: corpus.parse(corpus_path),
    ):
        if loader is None:
            continue
        try:
            score = loader()
            break
        except Exception as exc:  # noqa: BLE001
            errors.append(str(exc))
    if score is None:
        raise RuntimeError(f"Cannot parse music21 corpus entry {corpus_path}: {', '.join(errors)[:300]}")

    meta = score.metadata
    return {
        "source": "corpus",
        "title": (getattr(meta, "title", None) if meta else None) or Path(corpus_path).stem,
        "kind": getattr(meta, "genre", None) if meta else None,
        "meter": None,
        "key": None,
        "tempo": None,
        "url": f"music21-corpus:{corpus_path}",
        "score": score,
        "warnings": [],
        "license_note": "Rights vary by work in the music21 corpus. Check before public redistribution",
    }


def materialise(info: dict, out_root: Path, name: str | None) -> dict:
    """Save a score under its track directory and verify parsing with music21."""
    from music21 import converter

    slug = slugify(name or info["title"])
    out_dir = ensure_music_dir(out_root, slug)
    if info["source"] == "session":
        path = out_dir / f"{slug}.source.abc"
        path.write_text(info["abc"], encoding="utf-8")
        score = converter.parse(str(path), format="abc")
    else:
        path = out_dir / f"{slug}.source.musicxml"
        info["score"].write("musicxml", fp=str(path))
        score = converter.parse(str(path))

    note_count = len(score.recurse().notes)
    if note_count == 0:
        raise RuntimeError(
            f"No notes in the parsed score: {path}\n"
            "  Check for unsupported fields or malformed input. Try another setting or inspect the source and retry."
        )

    info = {k: v for k, v in info.items() if k not in ("abc", "score")}
    info.update(
        {
            "slug": slug,
            "path": str(path),
            "out_dir": str(out_dir),
            "parts": len(score.parts),
            "notes": note_count,
            "duration_ql": float(score.duration.quarterLength),
            "measures": max((len(p.getElementsByClass("Measure")) for p in score.parts), default=0),
        }
    )
    return info


# --------------------------------------------------------------------------- #
# CLI
# --------------------------------------------------------------------------- #
def add_fetch_args(parser: argparse.ArgumentParser) -> None:
    group = parser.add_argument_group("Score retrieval")
    group.add_argument("--query", help="Search by title, composer or style")
    group.add_argument(
        "--source",
        choices=["auto", "session", "corpus"],
        default="auto",
        help="Search thesession.org, the music21 corpus or both (default auto)",
    )
    group.add_argument("--type", dest="type_filter", help="Filter The Session by tune type, e.g. reel, jig or waltz")
    group.add_argument("--limit", type=int, default=10, help="Number of candidates (default 10)")
    group.add_argument("--pick", type=int, default=0, help="Candidate index (zero-based)")
    group.add_argument("--setting", type=int, default=0, help="The Session setting index (zero-based)")
    group.add_argument("--list", action="store_true", help="List candidates without fetching a score")


def fetch(args) -> dict:
    """Search and fetch a score and return metadata for downstream processing."""
    if not args.query:
        raise SystemExit("Specify --query for search or --input for a local score")

    candidates = search(args.query, args.source, args.limit, args.type_filter)
    if not candidates:
        raise SystemExit(f"No tunes found for {args.query!r} (source={args.source})")

    if args.list:
        return {"candidates": candidates, "listed": True}

    if not 0 <= args.pick < len(candidates):
        raise SystemExit(f"--pick out of range. Found {len(candidates)} candidates")
    chosen = candidates[args.pick]

    if chosen["source"] == "session":
        info = fetch_session_tune(int(chosen["ref"]), args.setting)
        time.sleep(0.4)  # Pace requests to the public API
    else:
        info = fetch_corpus_entry(chosen["ref"])

    info["query"] = args.query
    info["candidates"] = candidates
    info["picked_index"] = args.pick
    return materialise(info, Path(args.out_dir), getattr(args, "name", None))


def _print_candidates(candidates: list[dict]) -> None:
    print(f"Found {len(candidates)} candidates:")
    for i, c in enumerate(candidates):
        alias = f" (alias: {c['alias']})" if c.get("alias") else ""
        who = f" | {c['member']}" if c.get("member") else ""
        print(f"  [{i}] {c['source']:<7} {c['title']}{alias} | {c.get('kind') or '-'}{who}")
        print(f"      {c['url']}")


def main() -> int:
    parser = argparse.ArgumentParser(description="Search for and fetch a score by keyword")
    add_fetch_args(parser)
    add_out_dir_arg(parser)
    parser.add_argument("--name", help="Output filename without extension")
    parser.add_argument("--json", action="store_true", help="Print JSON")
    args = parser.parse_args()

    ensure_runtime()
    result = fetch(args)

    if result.get("listed"):
        if args.json:
            import json

            print(json.dumps(result, ensure_ascii=False, indent=2))
        else:
            _print_candidates(result["candidates"])
        return 0

    write_json(Path(result["path"]).parent / f"{result['slug']}.fetch.json", result)
    if args.json:
        import json

        print(json.dumps(result, ensure_ascii=False, indent=2))
    else:
        print(f"Source: {result['source']}  {result['url']}")
        print(f"Title: {result['title']}  Type: {result.get('kind') or '-'}  Key: {result.get('key') or '-'}")
        print(f"File: {result['path']}")
        print(f"Size: {result['parts']} parts / {result['measures']} bars / {result['notes']} notes")
        for w in result.get("warnings", []):
            print(f"Note: {w}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())

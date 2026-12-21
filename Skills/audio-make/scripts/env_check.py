#!/usr/bin/env python3
"""Check dependency availability at every stage of the score pipeline.

Python and pip packages handle WAV via tinysoundfont and MP3 via lameenc.
No fluidsynth or ffmpeg installation is required. ffmpeg is an optional MP3 fallback.

Examples
  python3 scripts/env_check.py            # Quick local checks
  python3 scripts/env_check.py --full     # Also check the music21 corpus and thesession.org connectivity
  python3 scripts/env_check.py --json     # Machine-readable output
"""
from __future__ import annotations

import argparse
import sys
import warnings
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from msp_common import (  # noqa: E402
    MIN_PYTHON,
    REQUIRED_MODULES,
    SOUNDFONT_DIR,
    ensure_runtime,
    find_ffmpeg,
    find_soundfont,
    log,
)

SESSION_PROBE = "https://thesession.org/tunes/1?format=json"


def check_python() -> dict:
    ok = sys.version_info >= MIN_PYTHON
    return {
        "name": "python",
        "ok": ok,
        "blocking": True,
        "detail": f"{sys.version.split()[0]} (requires >= {MIN_PYTHON[0]}.{MIN_PYTHON[1]})",
        "fix": "python3 scripts/setup_env.py",
    }


def check_modules() -> dict:
    versions, missing = {}, []
    with warnings.catch_warnings():
        # Silence pydub's ffmpeg warning because lameenc handles MP3.
        warnings.filterwarnings("ignore", message="Couldn't find ffmpeg", category=RuntimeWarning)
        for name in REQUIRED_MODULES:
            try:
                __import__(name)
                # Use distribution metadata because scoreproof.__version__ lags behind PyPI.
                versions[name] = _dist_version(name)
            except Exception as exc:  # noqa: BLE001
                missing.append(f"{name} ({exc})")
    return {
        "name": "python-modules",
        "ok": not missing,
        "blocking": True,
        "detail": ", ".join(f"{k}={v}" for k, v in versions.items()) if versions else "All missing",
        "missing": missing,
        "fix": "python3 scripts/setup_env.py",
    }


def _dist_version(name: str) -> str:
    try:
        from importlib.metadata import version

        return version(name)
    except Exception:  # noqa: BLE001
        return "?"


def check_wav_engine() -> dict:
    try:
        import tinysoundfont  # noqa: F401

        return {
            "name": "wav-engine",
            "ok": True,
            "blocking": True,
            "detail": f"tinysoundfont {_dist_version('tinysoundfont')} (in-process rendering without fluidsynth)",
        }
    except Exception as exc:  # noqa: BLE001
        return {
            "name": "wav-engine",
            "ok": False,
            "blocking": True,
            "detail": f"tinysoundfont unavailable: {exc}",
            "fix": "python3 scripts/setup_env.py",
        }


def check_soundfont() -> dict:
    path = find_soundfont()
    if not path:
        return {
            "name": "soundfont",
            "ok": False,
            "blocking": True,
            "detail": f"No GM SoundFont (.sf2/.sf3) found. Default: {SOUNDFONT_DIR}/basic/GeneralUser-GS.sf2. Additional banks go in advanced/",
            "fix": "python3 scripts/setup_env.py or set MSP_SOUNDFONT=/path/to.sf2",
        }
    size_mb = path.stat().st_size / 1e6
    try:
        local = path.resolve().is_relative_to(SOUNDFONT_DIR.resolve())
    except AttributeError:  # pragma: no cover - Python < 3.9
        local = str(path.resolve()).startswith(str(SOUNDFONT_DIR.resolve()))
    note = " (inside skill directory)" if local else " (external file, use setup_env.py to install locally)"
    return {"name": "soundfont", "ok": True, "blocking": True, "detail": f"{path} ({size_mb:.1f} MB){note}"}


def check_mp3_encoder() -> dict:
    try:
        import lameenc  # noqa: F401

        return {
            "name": "mp3-encoder",
            "ok": True,
            "blocking": True,
            "detail": f"lameenc {_dist_version('lameenc')} (in-process encoding without ffmpeg)",
        }
    except Exception as exc:  # noqa: BLE001
        lame_error = str(exc)

    ffmpeg = find_ffmpeg()
    if ffmpeg:
        return {
            "name": "mp3-encoder",
            "ok": True,
            "blocking": True,
            "detail": f"lameenc unavailable ({lame_error}). Using pydub + ffmpeg: {ffmpeg}",
        }
    return {
        "name": "mp3-encoder",
        "ok": False,
        "blocking": True,
        "detail": f"lameenc unavailable ({lame_error}) and no working ffmpeg found",
        "fix": "python3 scripts/setup_env.py or set MSP_FFMPEG=/path/to/ffmpeg",
    }


def check_ffmpeg() -> dict:
    """Missing ffmpeg is nonblocking because it only substitutes for lameenc."""
    path = find_ffmpeg()
    if not path:
        return {
            "name": "ffmpeg",
            "ok": False,
            "blocking": False,
            "detail": "ffmpeg missing (optional MP3 fallback when lameenc is unavailable)",
            "fix": "pip install imageio-ffmpeg or set MSP_FFMPEG=/path/to/ffmpeg",
        }
    return {"name": "ffmpeg", "ok": True, "blocking": False, "detail": f"{path} (MP3 fallback only)"}


def check_corpus() -> dict:
    try:
        from music21 import corpus

        bundle = corpus.search("bach")
        return {
            "name": "music21-corpus",
            "ok": len(bundle) > 0,
            "blocking": False,
            "detail": f"music21 corpus searchable ({len(bundle)} matches for 'bach')",
        }
    except Exception as exc:  # noqa: BLE001
        return {
            "name": "music21-corpus",
            "ok": False,
            "blocking": False,
            "detail": f"Search failed: {exc}",
            "fix": "First use requires network access for the music21 index. Check the connection and retry",
        }


def check_session() -> dict:
    try:
        import requests

        resp = requests.get(
            SESSION_PROBE,
            headers={"User-Agent": "audio-make/1.0"},
            timeout=15,
        )
        ok = resp.status_code == 200 and "settings" in resp.text
        return {
            "name": "thesession-api",
            "ok": ok,
            "blocking": False,
            "detail": f"HTTP {resp.status_code}, {'settings field returned' if ok else 'unexpected response'}",
        }
    except Exception as exc:  # noqa: BLE001
        return {
            "name": "thesession-api",
            "ok": False,
            "blocking": False,
            "detail": f"Connection failed: {exc}",
            "fix": "Check the network. Only thesession.org search is affected. The music21 corpus and local files remain available",
        }


def main() -> int:
    parser = argparse.ArgumentParser(description="Check score pipeline dependencies")
    parser.add_argument("--full", action="store_true", help="Also check the corpus and network connectivity")
    parser.add_argument("--json", action="store_true", help="Print JSON")
    args = parser.parse_args()

    ensure_runtime()

    checks = [check_python(), check_modules(), check_wav_engine(), check_soundfont(), check_mp3_encoder(), check_ffmpeg()]
    if args.full:
        checks += [check_corpus(), check_session()]

    blocking_failed = [c for c in checks if c["blocking"] and not c["ok"]]
    warnings = [c for c in checks if not c["blocking"] and not c["ok"]]

    if args.json:
        import json

        print(json.dumps({"checks": checks, "ready": not blocking_failed}, ensure_ascii=False, indent=2))
    else:
        for c in checks:
            mark = "OK  " if c["ok"] else ("FAIL" if c["blocking"] else "WARN")
            print(f"[{mark}] {c['name']:<16} {c['detail']}")
            if not c["ok"] and c.get("fix"):
                print(f"        Fix: {c['fix']}")
        print()
        if blocking_failed:
            print(f"Not ready. Found {len(blocking_failed)} blocking issues (see above)")
        elif warnings:
            print(f"Ready with {len(warnings)} nonblocking warnings")
        else:
            print("All checks passed")

    if blocking_failed:
        log("Environment not ready. Subsequent steps will fail")
    return 1 if blocking_failed else 0


if __name__ == "__main__":
    raise SystemExit(main())

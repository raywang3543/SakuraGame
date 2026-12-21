#!/usr/bin/env python3
"""Infer SoundFont and normalization settings from manifest.json.

Precedence from highest to lowest
  1. Command-line --soundfont and --normalize-to
  2. Explicit audio.soundfont and audio.normalizeTo fields
  3. Manifest tags with artStyle before genre
  4. MSP_SOUNDFONT or skill default via msp_common.find_soundfont

Tag mapping only considers existing assets/soundfonts/advanced/ or basic/ files.
On a miss return None for default selection by find_soundfont and report the source.
"""
from __future__ import annotations

import json
import os
from pathlib import Path

from msp_common import SOUNDFONT_SEARCH_DIRS

# Visual style is a stronger timbre cue than genre.
ARTSTYLE_SOUNDFONTS = {
    "pixel": "TimGM6mb.sf2",
    "retro": "TimGM6mb.sf2",
    "8bit": "TimGM6mb.sf2",
    "16bit": "TimGM6mb.sf2",
    "chiptune": "TimGM6mb.sf2",
    "anime": "SGM_V2_01.sf2",
    "cartoon": "GeneralUser-GS.sf2",
    "lowpoly": "GeneralUser-GS.sf2",
    "realistic": "GeneralUser-GS.sf2",
}

GENRE_SOUNDFONTS = {
    "rpg": "SGM_V2_01.sf2",
    "jrpg": "SGM_V2_01.sf2",
    "visual_novel": "SGM_V2_01.sf2",
    "action": "Arachno SoundFont - Version 1.0.sf2",
    "shooter": "Arachno SoundFont - Version 1.0.sf2",
    "fighting": "Arachno SoundFont - Version 1.0.sf2",
    "racing": "Arachno SoundFont - Version 1.0.sf2",
    "casual": "GeneralUser-GS.sf2",
    "puzzle": "GeneralUser-GS.sf2",
    "strategy": "GeneralUser-GS.sf2",
    "simulation": "GeneralUser-GS.sf2",
    "adventure": "GeneralUser-GS.sf2",
    "horror": "GeneralUser-GS.sf2",
}

DEFAULT_NORMALIZE_TO = 0.89


def _resolve_soundfont(value: str, manifest_path: Path) -> Path | None:
    """Resolve the manifest SoundFont value to an existing path or return None.

    Accept absolute or relative paths, filenames in skill banks with optional
    extensions and paths relative to the manifest directory.
    """
    raw = value.strip()
    if not raw:
        return None
    path = Path(raw).expanduser()
    if path.is_absolute():
        return path if path.is_file() else None

    # Search advanced banks before basic banks.
    bases = (*SOUNDFONT_SEARCH_DIRS, manifest_path.parent, Path.cwd())
    for base in bases:
        candidate = (base / path).resolve()
        if candidate.is_file():
            return candidate
    if not path.suffix:
        for base in bases:
            for suffix in (".sf2", ".sf3"):
                candidate = (base / (path.name + suffix)).resolve()
                if candidate.is_file():
                    return candidate
    return None


def load_manifest_audio(manifest_path: str | Path) -> dict:
    """Read explicit values and tag inferences separately from manifest.json."""
    path = Path(manifest_path).expanduser().resolve()
    if not path.is_file():
        raise SystemExit(f"Manifest not found: {path}")
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        raise SystemExit(f"Invalid manifest JSON in {path} ({exc})")
    if not isinstance(data, dict):
        raise SystemExit(f"Expected a JSON object at the manifest root: {path}")

    audio = data.get("audio")
    if not isinstance(audio, dict):
        audio = {}

    result = {
        "path": str(path),
        "explicit_soundfont": None,
        "explicit_soundfont_raw": None,
        "explicit_normalize_to": None,
        "tag_soundfont": None,
        "tag_normalize_to": None,
        "tag_reason": "No matching tag",
    }

    raw_font = audio.get("soundfont")
    if isinstance(raw_font, str) and raw_font.strip():
        result["explicit_soundfont_raw"] = raw_font.strip()
        result["explicit_soundfont"] = _resolve_soundfont(raw_font, path)
    raw_norm = audio.get("normalizeTo", audio.get("normalize_to"))
    if isinstance(raw_norm, (int, float)) and not isinstance(raw_norm, bool) and 0 < raw_norm <= 1:
        result["explicit_normalize_to"] = float(raw_norm)

    style = str(data.get("artStyle") or data.get("artStyleSelection") or "").strip().lower()
    genre = str(data.get("genre") or "").strip().lower()
    font_name = None
    reason_parts = []
    if style in ARTSTYLE_SOUNDFONTS:
        font_name = ARTSTYLE_SOUNDFONTS[style]
        reason_parts.append(f"artStyle={style}")
    if font_name is None and genre in GENRE_SOUNDFONTS:
        font_name = GENRE_SOUNDFONTS[genre]
        reason_parts.append(f"genre={genre}")
    if font_name:
        result["tag_soundfont"] = _resolve_soundfont(font_name, path)
        result["tag_normalize_to"] = DEFAULT_NORMALIZE_TO
        result["tag_reason"] = ", ".join(reason_parts) + f" → {font_name}"
    return result


def resolve_audio_config(
    manifest_path: str | Path | None,
    cli_soundfont: str | None,
    cli_normalize_to: float | None,
) -> dict:
    """Merge CLI, manifest and environment values and report the selected sources."""
    cfg = {
        "soundfont": cli_soundfont,
        "soundfont_source": "cli" if cli_soundfont else None,
        "soundfont_reason": "Explicit --soundfont option" if cli_soundfont else None,
        "normalize_to": float(cli_normalize_to) if cli_normalize_to is not None else 0.0,
        "normalize_source": "cli" if cli_normalize_to is not None else None,
        "normalize_reason": "Explicit --normalize-to option" if cli_normalize_to is not None else None,
        "notes": [],
    }

    if manifest_path:
        manifest = load_manifest_audio(manifest_path)
        cfg["manifest"] = manifest["path"]
        if manifest["explicit_soundfont_raw"] and manifest["explicit_soundfont"] is None:
            cfg["notes"].append(
                f"Ignoring missing manifest audio.soundfont file: {manifest['explicit_soundfont_raw']}"
            )
        if not cfg["soundfont"]:
            if manifest["explicit_soundfont"]:
                cfg["soundfont"] = str(manifest["explicit_soundfont"])
                cfg["soundfont_source"] = "manifest_explicit"
                cfg["soundfont_reason"] = "Explicit manifest audio.soundfont"
            elif manifest["tag_soundfont"]:
                cfg["soundfont"] = str(manifest["tag_soundfont"])
                cfg["soundfont_source"] = "manifest_tag"
                cfg["soundfont_reason"] = manifest["tag_reason"]
        if cfg["normalize_source"] is None:
            if manifest["explicit_normalize_to"] is not None:
                cfg["normalize_to"] = manifest["explicit_normalize_to"]
                cfg["normalize_source"] = "manifest_explicit"
                cfg["normalize_reason"] = "Explicit manifest audio.normalizeTo"
            elif manifest["tag_normalize_to"] is not None:
                cfg["normalize_to"] = manifest["tag_normalize_to"]
                cfg["normalize_source"] = "manifest_tag"
                cfg["normalize_reason"] = f"Tag-based default {manifest['tag_normalize_to']}"

    if not cfg["soundfont"]:
        if os.environ.get("MSP_SOUNDFONT"):
            cfg["soundfont_source"] = "env"
            cfg["soundfont_reason"] = "MSP_SOUNDFONT environment variable"
        else:
            cfg["soundfont_source"] = "default"
            cfg["soundfont_reason"] = "Default skill SoundFont"
    if cfg["normalize_source"] is None:
        cfg["normalize_source"] = "default"
        cfg["normalize_reason"] = "Normalization disabled"
    return cfg

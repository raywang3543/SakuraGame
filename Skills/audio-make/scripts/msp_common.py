#!/usr/bin/env python3
"""Shared runtime, paths, scoreproof, SoundFont and encoder discovery, and reporting.

Scripts first call ensure_runtime().
  * If dependencies are missing, restart in scripts/.venv created by setup_env.py.
  * If no usable environment exists, print setup instructions and exit.

Only Python and pip packages are required on the host.
setup_env.py installs the default bank in assets/soundfonts/basic/. Optional banks use advanced/.
tinysoundfont renders WAV and lameenc encodes MP3 in process.
"""
from __future__ import annotations

import argparse
import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import warnings
from datetime import datetime, timezone
from pathlib import Path

SKILL_DIR = Path(__file__).resolve().parent.parent
SCRIPTS_DIR = SKILL_DIR / "scripts"
VENV_DIR = SCRIPTS_DIR / ".venv"
VENV_PYTHON = VENV_DIR / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
REQUIREMENTS = SKILL_DIR / "requirements.txt"

# Automatic MP3 export can use FFmpeg if the preferred lameenc encoder is absent.
REQUIRED_MODULES = ("numpy", "music21", "scoreproof", "pydub", "requests", "tinysoundfont", "imageio_ffmpeg")
MIN_PYTHON = (3, 12)
PROJECT_ROOT = Path.cwd()
DEFAULT_OUT_DIR = PROJECT_ROOT / "Tools" / "Agent" / "audio-make"

ASSETS_DIR = SKILL_DIR / "assets"
SOUNDFONT_DIR = ASSETS_DIR / "soundfonts"
# Keep the default bank in basic and optional banks selected by argument or tags in advanced.
# Search advanced before basic for bare names or fallback scans. SOUNDFONT_LOCAL defines the default.
SOUNDFONT_ADVANCED_DIR = SOUNDFONT_DIR / "advanced"
SOUNDFONT_BASIC_DIR = SOUNDFONT_DIR / "basic"
SOUNDFONT_SEARCH_DIRS = (SOUNDFONT_ADVANCED_DIR, SOUNDFONT_BASIC_DIR)
SOUNDFONT_LOCAL = SOUNDFONT_BASIC_DIR / "GeneralUser-GS.sf2"
SOUNDFONT_URL = (
    "https://raw.githubusercontent.com/mrbumpy409/GeneralUser-GS/master/GeneralUser-GS.sf2"
)


# --------------------------------------------------------------------------- #
# Runtime setup
# --------------------------------------------------------------------------- #
def log(message: str) -> None:
    print(f"[msp] {message}", file=sys.stderr, flush=True)


def modules_available() -> bool:
    for name in REQUIRED_MODULES:
        try:
            if importlib.util.find_spec(name) is None:
                return False
        except (ImportError, ValueError):
            return False
    return True


def ensure_runtime() -> None:
    """Ensure third-party modules are available, switching to the skill venv if needed."""
    if sys.version_info >= MIN_PYTHON and modules_available():
        return

    if os.environ.get("MSP_BOOTSTRAPPED") != "1" and VENV_PYTHON.is_file():
        env = dict(os.environ, MSP_BOOTSTRAPPED="1")
        os.execve(str(VENV_PYTHON), [str(VENV_PYTHON), *sys.argv], env)

    _die_missing_deps()


def _die_missing_deps() -> None:
    sys.stderr.write(
        "Runtime requirements not met:\n"
        f"  * Current interpreter {sys.version.split()[0]} (requires >= {MIN_PYTHON[0]}.{MIN_PYTHON[1]})\n"
        f"  * Dependencies: {', '.join(REQUIRED_MODULES)}\n"
        "Set up the environment first:\n"
        f"  python3 \"{SCRIPTS_DIR / 'setup_env.py'}\"\n"
    )
    sys.exit(2)


# --------------------------------------------------------------------------- #
# Use the scoreproof CLI in a subprocess for consistency with manual diagnostics.
# --------------------------------------------------------------------------- #
def run_scoreproof(args: list[str], check: bool = True) -> subprocess.CompletedProcess:
    cmd = [sys.executable, "-m", "scoreproof", *args]
    proc = subprocess.run(cmd, capture_output=True, text=True)
    if check and proc.returncode != 0:
        detail = (proc.stderr or proc.stdout).strip()[:600]
        raise RuntimeError(f"scoreproof {' '.join(args)} failed (rc={proc.returncode}): {detail}")
    return proc


def run_scoreproof_json(args: list[str]) -> dict:
    proc = run_scoreproof([*args, "--json"])
    text = proc.stdout.strip()
    start = text.find("{")
    if start < 0:
        raise RuntimeError(f"scoreproof returned invalid JSON: {text[:300]!r}")
    return json.loads(text[start:])


def scoreproof_version() -> str:
    try:
        from importlib.metadata import version

        return version("scoreproof")
    except Exception:  # pragma: no cover - Reporting only
        return "unknown"


def music21_version() -> str:
    try:
        import music21

        return music21.__version__
    except Exception:  # pragma: no cover
        return "unknown"


# --------------------------------------------------------------------------- #
# Local SoundFonts with on-demand download
# --------------------------------------------------------------------------- #
def _valid_soundfont(path: Path) -> bool:
    return path.is_file() and path.stat().st_size > 100_000


def download_soundfont(target: Path | None = None, force: bool = False) -> Path:
    """Download a GM SoundFont to the skill, normally assets/soundfonts/basic/GeneralUser-GS.sf2."""
    import urllib.request

    target = Path(target) if target else SOUNDFONT_LOCAL
    if _valid_soundfont(target) and not force:
        log(f"SoundFont already exists: {target}")
        return target

    target.parent.mkdir(parents=True, exist_ok=True)
    log(f"Downloading GM SoundFont to {target} ...")
    tmp = target.with_suffix(target.suffix + ".part")
    req = urllib.request.Request(SOUNDFONT_URL, headers={"User-Agent": "audio-make/1.0"})
    with urllib.request.urlopen(req, timeout=300) as resp, open(tmp, "wb") as fh:
        shutil.copyfileobj(resp, fh)
    with open(tmp, "rb") as fh:
        if fh.read(4) != b"RIFF":
            tmp.unlink(missing_ok=True)
            raise SystemExit("Downloaded SoundFont is not a valid SF2 (missing RIFF header). File removed")
    tmp.replace(target)
    log(f"SoundFont ready: {target} ({target.stat().st_size / 1e6:.1f} MB)")
    return target


def find_soundfont(explicit: str | None = None) -> Path | None:
    """Resolve by argument, MSP_SOUNDFONT, basic/GeneralUser-GS.sf2, then directory scan.

    Explicit arguments, MSP_SOUNDFONT or manifest tags can select advanced banks.
    Search advanced/ before basic/ when resolving bare names or scanning.
    Skip system banks to keep results consistent across machines.
    Use setup_env.py to download the missing bank into the skill.
    """
    candidates: list[str] = []
    if explicit:
        candidates.append(explicit)
    if os.environ.get("MSP_SOUNDFONT"):
        candidates.append(os.environ["MSP_SOUNDFONT"])
    candidates.append(str(SOUNDFONT_LOCAL))

    for raw in candidates:
        path = Path(raw).expanduser()
        if _valid_soundfont(path):
            return path
        # Search advanced then basic for a bare filename.
        if path.parent == Path("."):
            for directory in SOUNDFONT_SEARCH_DIRS:
                named = directory / path.name
                if _valid_soundfont(named):
                    return named

    for pattern in ("*.sf2", "*.sf3"):
        for directory in SOUNDFONT_SEARCH_DIRS:
            for path in sorted(directory.glob(pattern)):
                if _valid_soundfont(path):
                    return path
    return None


# --------------------------------------------------------------------------- #
# MP3 encoding via lameenc with ffmpeg fallback
# --------------------------------------------------------------------------- #
def _binary_works(path: str | None) -> bool:
    if not path:
        return False
    try:
        subprocess.run([path, "-version"], check=True, capture_output=True, timeout=30)
        return True
    except Exception:
        return False


def find_ffmpeg() -> str | None:
    """Find ffmpeg via MSP_FFMPEG, imageio-ffmpeg or PATH, in order."""
    candidates: list[str | None] = [os.environ.get("MSP_FFMPEG")]
    try:
        import imageio_ffmpeg

        candidates.append(imageio_ffmpeg.get_ffmpeg_exe())
    except Exception:  # noqa: BLE001 - Fall back to the system ffmpeg
        pass
    candidates.append(shutil.which("ffmpeg"))
    for path in candidates:
        if _binary_works(path):
            return path
    return None


def find_ffprobe() -> str | None:
    """Only reading non-WAV files requires ffprobe. This pipeline only exports them."""
    path = os.environ.get("MSP_FFPROBE") or shutil.which("ffprobe")
    return path if _binary_works(path) else None


def load_pydub():
    """Import pydub while suppressing its missing ffmpeg warning.

    By default lameenc encodes MP3 and pydub reads WAV, fades and measures duration.
    These operations require no ffmpeg, so the warning would be misleading.
    """
    with warnings.catch_warnings():
        warnings.filterwarnings("ignore", message="Couldn't find ffmpeg", category=RuntimeWarning)
        warnings.filterwarnings("ignore", category=SyntaxWarning)
        from pydub import AudioSegment

    return AudioSegment


def patch_pydub_converters() -> tuple[str | None, str | None]:
    """Configure pydub with working ffmpeg and ffprobe for fallback MP3 encoding."""
    AudioSegment = load_pydub()

    ffmpeg, ffprobe = find_ffmpeg(), find_ffprobe()
    if ffmpeg:
        AudioSegment.converter = ffmpeg
    if ffprobe:
        AudioSegment.ffprobe = ffprobe
    return ffmpeg, ffprobe


# --------------------------------------------------------------------------- #
# Store paths relative to the report file
# --------------------------------------------------------------------------- #
def relativize_paths(payload, report_dir: str | Path):
    """Recursively convert absolute paths to paths relative to the report directory.

    This preserves internal links when the output directory moves.
    Leave URLs and descriptive strings unchanged.
    """
    base = Path(report_dir).resolve()

    def convert(value):
        if isinstance(value, dict):
            return {key: convert(item) for key, item in value.items()}
        if isinstance(value, (list, tuple)):
            return [convert(item) for item in value]
        if isinstance(value, str) and os.path.isabs(value):
            try:
                return os.path.relpath(value, base)
            except ValueError:  # Preserve absolute paths across Windows drives
                return value
        return value

    return convert(payload)


# --------------------------------------------------------------------------- #
# Shared utilities
# --------------------------------------------------------------------------- #
def slugify(text: str, fallback: str = "score") -> str:
    cleaned = re.sub(r"[^0-9A-Za-z\u4e00-\u9fff]+", "-", str(text or "").strip().lower())
    return cleaned.strip("-")[:60] or fallback


def now_iso() -> str:
    return datetime.now(timezone.utc).astimezone().isoformat(timespec="seconds")


def write_json(path: Path, payload) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(payload, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return path


def read_json(path: Path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


def add_out_dir_arg(parser: argparse.ArgumentParser) -> None:
    parser.add_argument(
        "--out-dir",
        default=str(DEFAULT_OUT_DIR),
        help="Output root (default %(default)s). Each track gets its own named subdirectory",
    )


def ensure_out_dir(path: str | Path) -> Path:
    out = Path(path).expanduser().resolve()
    out.mkdir(parents=True, exist_ok=True)
    return out


def ensure_music_dir(root: str | Path, slug: str) -> Path:
    """Create a track directory under the output root."""
    out = Path(root).expanduser().resolve() / slug
    out.mkdir(parents=True, exist_ok=True)
    return out


def emit(payload: dict, as_json: bool) -> None:
    """Print only JSON for --json, otherwise a readable summary."""
    if as_json:
        print(json.dumps(payload, ensure_ascii=False, indent=2))
    else:
        for line in payload.get("summary_lines", []):
            print(line)


def human_size(num_bytes: int) -> str:
    size = float(num_bytes)
    for unit in ("B", "KB", "MB", "GB"):
        if size < 1024 or unit == "GB":
            return f"{size:.1f}{unit}" if unit != "B" else f"{int(size)}B"
        size /= 1024
    return f"{size:.1f}GB"

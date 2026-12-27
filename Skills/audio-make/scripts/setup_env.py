#!/usr/bin/env python3
"""Create a skill environment, install dependencies and download the GM SoundFont.

No system installations of brew, fluidsynth or ffmpeg are needed.
  * Use the standard venv module for scripts/.venv and install requirements.txt via pip.
  * Render WAV via tinysoundfont and encode MP3 via lameenc in process.
  * Move assets/soundfonts/basic/ and optional advanced/ banks with the skill.

Examples
  python3 "$S/scripts/setup_env.py"                    # Create scripts/.venv, install dependencies and prepare the bank
  python3 "$S/scripts/setup_env.py" --skip-soundfont   # Install Python dependencies only
  python3 "$S/scripts/setup_env.py" --force-soundfont  # Download the bank again
  python3 "$S/scripts/setup_env.py" --force-venv       # Replace the virtual environment
"""
from __future__ import annotations

import argparse
import os
import shutil
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from msp_common import (  # noqa: E402
    MIN_PYTHON,
    REQUIREMENTS,
    SKILL_DIR,
    SOUNDFONT_LOCAL,
    VENV_DIR,
    VENV_PYTHON,
    download_soundfont,
    log,
)


def run(cmd: list[str], **kwargs) -> subprocess.CompletedProcess:
    log("Running: " + " ".join(str(c) for c in cmd))
    return subprocess.run(cmd, check=True, **kwargs)


def _python_version(path: str) -> tuple[int, int] | None:
    try:
        out = subprocess.run(
            [path, "-c", "import sys; print(sys.version_info[0], sys.version_info[1])"],
            capture_output=True,
            text=True,
            timeout=30,
        )
        if out.returncode != 0:
            return None
        major, minor = (int(part) for part in out.stdout.split()[:2])
        return major, minor
    except Exception:  # noqa: BLE001
        return None


def find_base_python(preferred: str) -> str:
    """Find Python 3.12 or newer for the virtual environment."""
    candidates = [f"python{preferred}", "python3.12", "python3.13", "python3.14", "python3", sys.executable]
    seen: set[str] = set()
    for name in candidates:
        path = shutil.which(name) or (name if Path(name).is_file() else None)
        if not path or path in seen:
            continue
        seen.add(path)
        version = _python_version(path)
        if version and version >= MIN_PYTHON:
            return path
    raise SystemExit(
        f"No Python >= {MIN_PYTHON[0]}.{MIN_PYTHON[1]} interpreter found.\n"
        "  Install one via python.org or pyenv, then retry setup_env.py."
    )


def _has_pip(python: Path) -> bool:
    try:
        return subprocess.run([str(python), "-m", "pip", "--version"], capture_output=True, timeout=60).returncode == 0
    except Exception:  # noqa: BLE001
        return False


def create_venv(python_version: str, force: bool) -> Path:
    """Create a standard virtual environment and install dependencies via pip."""
    if VENV_DIR.exists() and force:
        shutil.rmtree(VENV_DIR)
    venv_python = VENV_PYTHON

    base = find_base_python(python_version)
    log(f"Creating a standard venv with {base}")
    if venv_python.exists() and not _has_pip(venv_python):
        # Rebuild environments missing pip before installing dependencies.
        log(f"No pip in {VENV_DIR}. Rebuilding as a standard venv")
        shutil.rmtree(VENV_DIR)
    if not venv_python.exists():
        run([base, "-m", "venv", str(VENV_DIR)])
    run([str(venv_python), "-m", "pip", "install", "--upgrade", "pip"])
    run([str(venv_python), "-m", "pip", "install", "-r", str(REQUIREMENTS)])
    return venv_python


def main() -> int:
    parser = argparse.ArgumentParser(description="Set up the audio-make environment")
    parser.add_argument(
        "--python",
        default="3.12",
        help="Preferred Python version (default 3.12). Search python<version>, python3.12/3.13/3.14 and python3 for Python >= 3.12",
    )
    parser.add_argument("--skip-soundfont", action="store_true", help="Skip GM SoundFont download")
    parser.add_argument("--force-soundfont", action="store_true", help="Download the SoundFont again")
    parser.add_argument("--force-venv", action="store_true", help="Delete and recreate the virtual environment")
    args = parser.parse_args()

    if sys.version_info < MIN_PYTHON:
        log(f"Python {sys.version.split()[0]} is for setup only. Installing dependencies in {VENV_DIR}")

    venv_python = create_venv(args.python, args.force_venv)
    log(f"Virtual environment ready: {venv_python}")

    if args.skip_soundfont:
        log("SoundFont download skipped. Before rendering WAV, check assets/soundfonts/basic/GeneralUser-GS.sf2 or advanced/ or set MSP_SOUNDFONT")
    else:
        download_soundfont(SOUNDFONT_LOCAL, force=args.force_soundfont)

    print("\nNext step: check the environment")
    print(f'  "{venv_python}" "{SKILL_DIR / "scripts" / "env_check.py"}"')
    return 0


if __name__ == "__main__":
    os.environ.setdefault("MSP_BOOTSTRAPPED", "0")
    raise SystemExit(main())

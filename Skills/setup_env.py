#!/usr/bin/env python3
"""Create or update the shared Python environment for SakuraGame skills."""
import argparse
from pathlib import Path
import subprocess
import sys
import venv

ROOT = Path(__file__).resolve().parent
ENV = ROOT / ".venv"
PYTHON = ENV / ("Scripts/python.exe" if sys.platform == "win32" else "bin/python")


def valid_environment() -> bool:
    """Check the target interpreter before invoking its pip."""
    probe = """
import sys
from pathlib import Path
valid = (sys.prefix != sys.base_prefix
         and sys.version_info >= (3, 12)
         and Path(sys.prefix).samefile(sys.argv[1]))
sys.exit(0 if valid else 1)
"""
    try:
        return subprocess.run([str(PYTHON), "-I", "-c", probe, str(ENV)]).returncode == 0
    except OSError:
        return False


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    banks = parser.add_mutually_exclusive_group()
    banks.add_argument("--skip-soundfont", action="store_true", help="Install Python dependencies only")
    banks.add_argument("--force-soundfont", action="store_true", help="Download the default GM SoundFont again")
    args = parser.parse_args()

    if sys.version_info < (3, 12):
        parser.error("Run setup with Python 3.12 or later.")
    if not ENV.exists():
        venv.create(ENV, with_pip=True)
    if not valid_environment():
        parser.error(f"Invalid shared environment. Move {ENV} aside and rerun setup.")

    pip = [str(PYTHON), "-I", "-m", "pip", "--require-virtualenv", "--disable-pip-version-check"]
    subprocess.run([*pip, "install", "-r", str(ROOT / "requirements.txt")], check=True)
    subprocess.run([*pip, "check"], check=True)

    if not args.skip_soundfont:
        sys.path.insert(0, str(ROOT / "audio-make" / "scripts"))
        from msp_common import download_soundfont

        download_soundfont(force=args.force_soundfont)
    print(f"Shared environment ready: {PYTHON}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Set up this skill's private environment on first use or after dependency changes."""

import os
from pathlib import Path
import subprocess
import sys
import venv

SCRIPTS = Path(__file__).resolve().parent
VENV = SCRIPTS / ".venv"
PYTHON = VENV / ("Scripts/python.exe" if os.name == "nt" else "bin/python")


def main() -> None:
    if not PYTHON.is_file():
        if sys.version_info < (3, 10):
            raise SystemExit("Use Python 3.10 or later to create the environment.")
        venv.create(VENV, with_pip=True)
    subprocess.run(
        [str(PYTHON), "-I", "-c",
         "import sys; sys.exit(0 if sys.prefix != sys.base_prefix and sys.version_info >= (3, 10) "
         "else 'Move the invalid scripts/.venv aside and rerun setup_env.py with Python 3.10+.')"],
        check=True,
    )
    subprocess.run(
        [str(PYTHON), "-I", "-m", "pip", "--require-virtualenv", "install",
         "--disable-pip-version-check", "-r", str(SCRIPTS.parent / "requirements.txt")],
        check=True,
    )
    print(f"Virtual environment ready: {PYTHON}")


if __name__ == "__main__":
    main()

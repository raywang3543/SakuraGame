#!/usr/bin/env python3
"""Install the listening tools in the skill's private virtual environment."""

import os
import subprocess
import venv
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent
VENV = SCRIPTS / ".venv"
PYTHON = VENV / ("Scripts/python.exe" if os.name == "nt" else "bin/python")


def main() -> None:
    if not PYTHON.is_file():
        venv.create(VENV, with_pip=True)
    subprocess.run(
        [str(PYTHON), "-I", "-m", "pip", "--require-virtualenv", "install",
         "--disable-pip-version-check", "-r", str(SCRIPTS.parent / "requirements.txt")],
        check=True,
    )
    print(f"Virtual environment ready: {PYTHON}")


if __name__ == "__main__":
    main()

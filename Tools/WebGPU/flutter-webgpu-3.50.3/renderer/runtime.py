"""Validate the local toolchain before changing any SDK files."""
from pathlib import Path
import subprocess
import sys

VENV = Path(__file__).resolve().parents[2] / '.venv'


def require_runtime():
    if (sys.version_info[:2] != (3, 12) or sys.prefix == sys.base_prefix
            or Path(sys.prefix).resolve() != VENV):
        raise SystemExit(
            f'Expected Python 3.12.x from {VENV}, found {sys.version.split()[0]} '
            f'at {sys.executable}. Run bash Tools/WebGPU/setup.sh and use {VENV}/bin/python.'
        )
    try:
        version = subprocess.check_output(['node', '--version'], text=True).strip()
    except (OSError, subprocess.CalledProcessError) as error:
        raise SystemExit('Node.js 24.x is required on PATH.') from error
    if not version.startswith('v24.'):
        raise SystemExit(f'Expected Node.js 24.x on PATH, found {version}.')
    return version


if __name__ == '__main__':
    node = require_runtime()
    print(f'Python {sys.version.split()[0]} ({sys.executable}), Node.js {node}')

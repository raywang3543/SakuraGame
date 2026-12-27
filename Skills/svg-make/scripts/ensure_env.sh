#!/bin/sh
set -eu
skill_dir="$(cd "$(dirname "$0")/.." && pwd)"
env_dir="$skill_dir/scripts/.venv"
python="$env_dir/bin/python"
if [ ! -x "$python" ]; then
    python3 -m venv "$env_dir" >&2
fi
"$python" -I -c 'import sys; sys.exit(0 if sys.prefix != sys.base_prefix and sys.version_info >= (3, 10) else "Expected a Python 3.10+ virtual environment")'
"$python" -I -m pip install --disable-pip-version-check --quiet -r "$skill_dir/requirements.txt" >&2
printf '%s\n' "$python"

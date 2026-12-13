#!/bin/sh
set -eu
env_dir="$(cd "$(dirname "$0")" && pwd)/.venv"
python="$env_dir/bin/python"
if [ ! -x "$python" ]; then
    python3 -m venv "$env_dir" >&2
fi
"$python" -I -c 'import sys; sys.exit(0 if sys.prefix != sys.base_prefix and sys.version_info >= (3, 10) else "Expected a Python 3.10+ virtual environment")'
if ! "$python" -I -c 'from importlib.util import find_spec; exit_code = any(find_spec(name) is None for name in ("cairosvg", "PIL")); raise SystemExit(exit_code)'; then
    "$python" -I -m pip install --disable-pip-version-check CairoSVG Pillow >&2
fi
printf '%s\n' "$python"

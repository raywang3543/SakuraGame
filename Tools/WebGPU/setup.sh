#!/bin/bash
# Run directly to prepare the environment, or source it from the shell entry points.
set -euo pipefail
webgpu_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
export VIRTUAL_ENV="$webgpu_dir/.venv"
if [[ ! -e "$VIRTUAL_ENV" ]]; then
  if ! command -v python3.12 >/dev/null; then
    echo "Install Python 3.12.x with venv support and retry." >&2
    exit 1
  fi
  python3.12 -m venv "$VIRTUAL_ENV"
fi
if [[ ! -x "$VIRTUAL_ENV/bin/python" ]]; then
  echo "Invalid WebGPU environment at $VIRTUAL_ENV. Move it aside and rerun setup.sh." >&2
  exit 1
fi
export PATH="$VIRTUAL_ENV/bin:$PATH"
"$VIRTUAL_ENV/bin/python" -B "$webgpu_dir/flutter-webgpu-3.50.3/renderer/runtime.py"

#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../setup.sh"
exec "$VIRTUAL_ENV/bin/python" -B "$(dirname "$0")/install-web.py" "$@"

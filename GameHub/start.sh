#!/bin/bash

set -euo pipefail

SERVER_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$SERVER_DIR/apps"

exec node "$SERVER_DIR/index.js" --cors --openindex --portal "$@"

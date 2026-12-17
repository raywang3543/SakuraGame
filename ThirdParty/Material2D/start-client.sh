#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ "${1:-}" == '--help' || "${1:-}" == '-h' ]]; then
  echo '用法  ./start-client.sh [--dev] [材质链接]'
  exit 0
fi
if ! command -v node >/dev/null || ! command -v npm >/dev/null; then
  echo 'Material2D 需要 Node.js 24 和 npm。' >&2
  exit 1
fi
if [[ ! -x node_modules/.bin/electron || ! -x node_modules/.bin/vite ]]; then
  npm ci
fi
exec node electron/launch.mjs "$@"

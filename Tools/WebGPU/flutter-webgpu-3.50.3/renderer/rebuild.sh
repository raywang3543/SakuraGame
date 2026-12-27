#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
source ../../setup.sh
renderer=$PWD
shasum -a 256 -c SHA256SUMS
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -q skia.zip -d "$work/graphite"
mkdir -p "$work/src"
tar -xzf skia-main.tgz -C "$work/src" --strip-components=1
tar -xzf emsdk.tgz -C "$work"
cp native.cpp "$work/"
(
  cd "$work"
  # Install just the compiler. The full SDK brings its own Node and macOS Python.
  export EMSDK_PYTHON="$VIRTUAL_ENV/bin/python"
  export EMSDK_NODE="$(command -v node)"
  export EM_NODE_JS="$EMSDK_NODE"
  export EM_CONFIG="$PWD/emsdk-main/.emscripten"
  ./emsdk-main/emsdk install releases-4.0.7
  ./emsdk-main/emsdk activate releases-4.0.7
  "$EMSDK_PYTHON" -B "$renderer/build.py"
)
cp "$work"/out/graphite.{js,wasm} out/
cat woff.js >> out/graphite.js

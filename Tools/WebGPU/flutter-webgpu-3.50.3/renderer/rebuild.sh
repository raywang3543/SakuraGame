#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
shasum -a 256 -c SHA256SUMS
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
unzip -q skia.zip -d "$work/graphite"
mkdir -p "$work/src"
tar -xzf skia-main.tgz -C "$work/src" --strip-components=1
tar -xzf emsdk.tgz -C "$work"
cp native.cpp build.py "$work/"
(
  cd "$work"
  ./emsdk-main/emsdk install 4.0.7
  ./emsdk-main/emsdk activate 4.0.7
  python3 build.py
)
cp "$work"/out/graphite.{js,wasm} out/
cat woff.js >> out/graphite.js

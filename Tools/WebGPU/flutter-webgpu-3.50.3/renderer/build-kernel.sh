#!/bin/bash
set -eu
root=$1
cache=$2
root_uri=$3
cache_uri=$4
s=$cache/dart-sdk
mkdir -p "$root/kernel/ddc/"{canary,stable}
echo '{"configVersion":2,"packages":[]}' > "$root/pkg.json"
roots=(--multi-root-scheme org-dartlang-sdk --multi-root "$root_uri" --multi-root "$cache_uri" --libraries-file org-dartlang-sdk:///libraries.json)
kernel() {
  local target=$1 output=$2 stub=$3
  shift 3
  "$s/bin/dartaotruntime" "$s/bin/snapshots/kernel_worker_aot.dart.snapshot" --target "$target" --packages-file "$root_uri/pkg.json" "${roots[@]}" --output "$root/kernel/$output.dill" --source dart:core --source dart:ui --source dart:ui_web --source dart:_engine --source "dart:$stub" --source dart:_web_locale_keymap "$@"
}
ddc() {
  local mode=$1
  shift
  "$s/bin/dartaotruntime" "$s/bin/snapshots/dartdevc_aot.dart.snapshot" --compile-sdk dart:core dart:ui dart:ui_web dart:_engine dart:_skwasm_stub dart:_web_locale_keymap --no-summarize --packages "$root_uri/pkg.json" "${roots[@]}" --multi-root-output-path "$root" --inline-source-map -DFLUTTER_WEB_USE_SKIA=true --modules ddc -o "$root/kernel/ddc/$mode/dart_sdk.js" "$@"
}
kernel dart2js dart2js_platform _skwasm_stub --no-summary-only --null-environment
kernel ddc ddc_outline _skwasm_stub --summary-only --include-unsupported-platform-library-stubs
ddc stable
ddc canary --canary

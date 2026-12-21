# Sakura Crossing

[简体中文](README.zh-CN.md)

Run from the `apidemo` root.

```sh
flutter run -d macos --enable-flutter-gpu -t lib/sakuraCrossing/main.dart
```

Move with WASD or arrow keys, drag to turn and press R to return to the start. The wheel and lower-right arrows also move forward and back.

Press O to compare screen-space outlines and G to compare color grading.

## Source reuse

Runtime uses `lib/engine/post.dart`, `shaders/ink.frag` and `assets/toon_opaque.fmat` directly from the Sakura Crossing Flutter port. Outlines use second differences of linear depth. Both outlines and color grading precede tone mapping.

Flat street lighting adapts `lib/engine/rig.dart` with warm key, cool fill, bounce and hemispheric ambient light. Procedural clouds extend the gradient from `assets/sakura_sky.fmat`. Storefronts incorporate recessed entrances, frames, glass and shutters from `lib/world/shops.dart` into the demo's mesh batches.

Street layout, shop names and furnishings use this demo's data. See [LICENSE](LICENSE) for the reused code's MIT license and attribution.

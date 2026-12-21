# Giant Treehouse

[简体中文](README.zh-CN.md)

Run from `apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/giantTreehouse/main.dart
```

Drag to orbit and zoom with the wheel or a pinch. Pan with right-drag, Shift-drag or a two-finger drag. Double-click or press R to return to the front.

## Scene

- `tree.dart` generates bark, inner walls and cross sections by height and angle. A fixed random sequence distributes curved leaf meshes over 31 branch clusters.
- `furnishings.dart` merges meshes by room and structure while preserving pivots for lamps, vines and flames. `atmosphere.dart` updates fireflies and chimney smoke.
- `diorama.dart` manages the camera, lights and updates. The Flutter Scene build hook compiles `timber.fmat` for layered shading and indoor lighting, `mist.fmat` for sky gradients and `air.fmat` for transparent particles.

## Local assets

Based on the supplied `giant-treehouse-gemini/index-readable.html`. Static meshes, placement parameters and material atlases were prepared offline from the original geometry and procedurally drawn textures. Runtime loads only local assets without the original page, JavaScript or network access.

- `assets/shapes.bin` stores consecutive little-endian meshes. Each contains Float32 arrays of positions, normals and UVs followed by Uint32 triangle indices.
- In `assets/layout.json`, shapes records type, byte offset, vertex count and index count. Each part in groups stores a mesh ID, material name, optional color and column-major 3×4 affine matrix. Only movable groups use motion.
- `assets/atlas.webp` has five cells per row. Each contains a 512×512 active region with 4 pixels of padding per side. The palette records color, tile ID, horizontal and vertical repetition and emission intensity. ID -1 denotes solid color. Emission -1 marks the bedroom vault visible only from inside.

Run `flutter test test/giant_treehouse_test.dart` to check mesh ranges, material references, transforms and animation parameters.

# Tidelight Isle

[简体中文](README.zh-CN.md)

Run from `apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/tidelightIsle/main.dart
```

Drag to orbit and zoom with the wheel or a pinch. Automatic orbit resumes about 8.5 seconds after release. Space pauses or resumes travel, R resets the view, L toggles automatic orbit and H toggles the UI. The three bottom-right buttons pause, reset and lock the camera respectively. The camera remains movable while paused.

## Implementation

- `island.dart` loads voxel surfaces and instance matrices and assembles the island, whale, gulls and clouds by hierarchy. Geometry decompresses in the background. Static blocks share one cube mesh.
- `flight.dart` controls camera and flight animation. `motion.dart` computes the whale's 3D trajectory and orientation. `effects.dart` updates wakes from past positions and drives lights, waterfalls, smoke, leaves and water reflections.
- `sunset.fmat` draws the sky and `cloud.fmat` the stepped cloud layers. `voxel.fmat` combines hemispheric and directional lighting, shadows and distant fog. `glow.fmat` draws beams, starlight and translucent objects. The Flutter Scene build hook compiles these materials.
- `overlay.dart` draws the lighthouse emblem, title and controls in Flutter.

## Assets

Layout, motion and shading reference the supplied Giant Turtle in the Clouds file `index-readable.html`. Generated voxel surfaces, per-vertex ambient occlusion colors, block transforms and initial particle values were prepared offline. Runtime requires no HTML, browser or network.

In `assets/layout.json`, nodes records parents, origins and asset ranges. Each mesh array holds byte offset, vertex count and index count. Instance arrays hold byte offset and count. The motions and trail fields store animation parameters for spray, leaves, stars and other effects.

`assets/isle.bin.gz` decompresses to little-endian data. Each mesh stores Float32 positions, normals and RGBA followed by Uint32 triangle indices. Each instance contains 20 Float32 values for a column-major 4×4 transform and RGBA.

Run `flutter test test/tidelight_isle_test.dart` to check asset ranges, node relationships and the whale's direction of motion.

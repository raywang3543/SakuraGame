# Infinite Reef

[简体中文](README.zh-CN.md)

Run the standalone entry point from `Templates/style/catalog/briefs/apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/infiniteReef/main.dart
```

The camera cruises along a sandy channel. Click or press Space to toggle cruising. Underwater light patterns and plants keep moving when stopped. Drag to pan the seabed or use WASD or arrow keys to move the camera. Release to stop. Press R to return to the start and resume cruising.

## Implementation

- `field.dart` seeds coral clusters by cell ID, leaving sand and low starfish along the channel. The automatic cruise follows the same curve and retains lateral offset after manual panning.
- `reef.dart` places the camera above the local origin looking down toward +Z. Fixed pitch and a limited ultrawide field of view keep the view inside a 32 × 16 grid. Each model shares one instance batch. Rebuild nearby scenery only when crossing cells. Otherwise translate batch parents.
- `reef.fmat` adds accumulated camera travel back to render coordinates to align seabed height, sand ripples and caustics. Coral roots sample terrain height and starfish follow the sand. Repeat samplers tile textures. Underwater haze hides distant scenery swaps.
- `plankton.fmat` recycles particles near the camera. The demo excludes fish schools, characters and combat.

## Asset sources

Adapted from `Products/tunhai-plus/game/lib/sea.dart`, `game/shaders/waves.vert` and `game/shaders/reef.frag` in this repository. The sand bed uses `arts/shared/images/tex/floor1.png` and `floor1_n.png` from that archive, converted to WebP. Models come from matching GLBs in `arts/3d/models/props/`. They retain meshes and 512-pixel color maps and omit unused normal and metallic-roughness maps. Bundled `assets/` contents remove the need for the original project at runtime.

In apidemo run `flutter test test/infinite_reef_test.dart` to check framing, reproducible scenery and long-distance round trips.

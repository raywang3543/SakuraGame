# Mount Qingcheng After Rain

[简体中文](README.zh-CN.md)

Run the standalone entry point from `Templates/style/catalog/briefs/apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/qingchengRain/main.dart
```

## Walk the trail

- Hold for half a second to walk forward and release to stop. Drag to look around. Choose Auto tour or press Space to follow the trail. Select it again, press Space or tap the scene to stop.
- W and S move forward and back. A and D move laterally within the trail. Hold Shift to speed up. Arrow keys turn and tilt.
- Choose Change weather for after rain, sunshine, mountain mist or drizzle. T cycles through them. Transitions take 4.5 seconds. Switching midway starts from the current blend.
- Sound starts on the first click or keypress. Toggle it at the top left of the weather menu or press M. H toggles the interface. R returns to the start with after-rain weather.

## Implementation

Rebuilt in Dart and Flutter Scene using the supplied Mount Qingcheng After Rain source. The demo excludes the original browser modules, platform authorization, web settings and Three.js runtime.

- `trail.dart` arranges the original 26-meter sections into a 15-section loop through stone steps, bamboo, boardwalks, deep pools, stepping stones, gorges, caves, bridges and cascades. Section IDs vary tree and rock placement. Move sideways within the path. Touring speed is 1.56 meters per second.
- `geometry.dart`, `valley.dart` and `forest.dart` generate terrain, beveled rocks, rails, branches, bamboo joints, leaves and water in the background. `mountain.dart` retains only the current section and two on either side.
- `textures.dart` generates rock textures with periodic noise and draws three foliage types with Dart Canvas. The build hook compiles five `.fmat` files. Streams share a planar reflection that follows the water level ahead. Reflections at different elevations are approximate.
- `sound.dart` generates PCM in Dart. flutter_soloud mixes streams, raindrops, birds, footsteps and the original D pentatonic phrases. Stream panning follows the bank and drizzle tracks the weather.

Run `flutter test test/qingcheng_rain_test.dart` in the same directory to check section joins, headroom, walking, weather and meshes.

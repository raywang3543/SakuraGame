# Water demo

[简体中文](README.zh-CN.md)

Run from the `apidemo` root.

```sh
flutter run -d macos --enable-flutter-gpu -t lib/water/main.dart
```

For the web run `flutter run -d chrome -t lib/water/main.dart`.

Use the top-right toggle to switch between day and night.

- `water_scene.dart` builds the lake, procedural mountains and looping falling stars.
- `materials/water.fmat` projects planar reflections onto the water and distorts them with two moving noise layers.
- `splash.dart` draws expanding halos and gravity-driven splashes at each impact.

The project build hook compiles materials under `materials/`.

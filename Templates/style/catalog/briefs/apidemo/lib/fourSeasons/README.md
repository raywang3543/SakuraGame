# A Little Tree Through the Seasons

[简体中文](README.zh-CN.md)

Run from `apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/fourSeasons/main.dart
```

The scene opens in spring bloom and cycles through a year every 10.8 seconds. Select a season to jump there without changing playback state. Click Play or press Space to pause or resume. Drag or use arrow keys to orbit. Zoom with the wheel, pinch or plus/minus keys. Reduced motion starts playback paused.

## Scene and assets

- `cycle.dart` computes leaf coverage, bloom, snow, ice and seasonal palettes. Winter thaw continues across the loop boundary.
- `bonsai.dart` creates the orthographic camera and lights and combines automatic camera motion with manual adjustments. `timeline.dart` draws the title, season picker and playback button.
- `forms.dart` assembles the ceramic pot, ground, trunk, flowers, leaves, rocks and grass from mesh templates. `growth.dart` updates attached blossoms and leaflets as clusters grow. It samples falling objects' 3D positions over time and computes flips and landing poses.
- `garden.fmat` shades clay, bark, grass, foliage and snow. `pond.fmat` handles ripples, reflections, ice crystals and cracks. `paper.fmat` draws the paper background and pot shadow. The Flutter Scene build hook compiles these materials.

Using the supplied `four-seasons-tiny-tree/index-readable.html` as a reference, we prepared the generated meshes, plant distribution and falling trajectories offline and adapted shading to Flutter Scene. Runtime assets load locally without a web page, JavaScript or network access.

`assets/garden.json` records mesh ranges, leaf cluster attachments, snowdrifts and weather parameters. `assets/forms.bin` stores little-endian mesh data in order, with Float32 positions, normals, RGBA and two UV sets followed by Uint32 triangle indices. Some meshes include fixed instance matrices and colors. Directly seek seasonal changes in XYZ trajectories sampled at 48 Hz.

Run `flutter test test/four_seasons_test.dart` to check seasonal timing, year boundaries, asset ranges and narrow-screen controls.

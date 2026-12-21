# Paper City

[简体中文](README.zh-CN.md)

Run from `apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/paperCity/main.dart
```

The pop-up book starts 38% open. Drag the ring along the strip on the right page and release to hold position. When fully open, drag the scene to change viewing angle. Automatic preview unfolds and closes the town before returning to 38%. Toggle Paper sounds at the top right for rustling and folds snapping into place.

Arrow keys change progress by 1 percentage point, or 10 with Shift. Home closes, End opens, Space starts or pauses preview and R resets view and progress.

## Scene and assets

Based on the supplied production version of `paper-city/src/`. Static paper meshes and printed patterns were prepared offline in this directory. Dart computes folds and interactions. Flutter Scene renders the 3D scene without the original site, WebView, JavaScript or network access.

- `folds.dart` drives all hinges from the same ring position. Two side walls fold inward. Wall separation determines roof slope and ridge height. Chimneys, flags and dormers travel with the roof.
- `stage.dart` assembles paper pieces, frames them with an orthographic camera and projects the ring track onto the screen. The build hook compiles `cardstock.fmat` for paper fibers, contact shadows and sunlight shadows.
- `controls.dart` draws the title, scale and controls. `rustle.dart` synthesizes two PCM samples locally and uses flutter_soloud to vary gain and playback speed with drag speed.
- `assets/press.webp` is the print atlas. `assets/sheets.json` records byte offsets and vertex and index counts by part name. `assets/sheets.bin` stores little-endian Float32 positions, normals, RGBA and UVs, followed by Uint32 triangle indices per part.

Run `flutter test test/paper_city_test.dart` to check meshes, reverse folds, ridge alignment, ring projection and landscape and portrait controls.

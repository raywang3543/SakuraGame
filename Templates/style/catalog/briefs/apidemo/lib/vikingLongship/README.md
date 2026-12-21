# Northbound

[简体中文](README.zh-CN.md)

Run from `apidemo/`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/vikingLongship/main.dart
```

The longship sails back and forth along the fjord automatically. Use A/D or Left/Right to steer, W/S or Up/Down for speed and P for autopilot. Drag to look around and scroll to zoom. C cycles follow, orbit and cinematic cameras. L cycles morning, overcast and moonlight. Space pauses or resumes, R resets and H toggles instruments. Narrow windows and mobile devices show hold controls for steering and speed.

- `fjord.dart` builds mountains from the channel centerline, shore distance and layered noise. It batches conifers by reach and samples terrain heights for waterfalls and villages.
- `model.dart` and `longship.dart` generate planks, dragon head, shields, rigging and crew meshes. Rowers bend their elbows based on handle position. Oar blades record world coordinates as they cross the water.
- `voyage.dart` handles heading, shore collisions, camera motion, lighting transitions and wake meshes. `instruments.dart` draws compass, chapters and controls in Flutter.
- `surface.fmat` handles lighting, fog, sail deformation and waterfalls. `sky.fmat` draws the sky. `water.fmat` distorts real-time planar reflections. `foam.fmat` draws spreading oar trails and wakes. The Flutter Scene build hook compiles all four materials.

Layout, hull curves and movement reference the supplied `viking-longship-northbound/index-readable.html`. Four WebP diffuse maps come from its embedded `weathered_planks_Diffuse`, `forest_floor_Diffuse`, `rock_face_03_Diffuse` and `cliff_side_Diffuse`. The original export's `NOTICE.md` grants no separate license for scene assets. Runtime uses only local assets and compiled materials.

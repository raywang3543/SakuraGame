# Firefly Courtyard · 2D lighting

[简体中文](README.zh-CN.md)

Search the gallery for `lighting2D` or Firefly Courtyard. Run the standalone entry point in `apidemo/`.

```sh
flutter run -d macos -t lib/lighting2D/main.dart
flutter run -d chrome -t lib/lighting2D/main.dart
```

- Tap or drag to control the glowing butterfly. Choose Cruise to restore automatic flight. The butterfly stays outside pillars to keep its light center visible.
- At night place the butterfly above and left of the sundial. Toggle Normal lighting to compare stone crevices and bronze highlights. It starts enabled. Light position, shadows and camera stay fixed.
- With normal lighting on, choose Light height to cycle through 120, 300 and 45 world units. Compare metal reflections at different angles of incidence. In daylight the main light fades with ambient darkness.
- Sector switches between a circle and a rotating beam. Shadows controls only the main light's ray occlusion. Position the butterfly near a pillar and toggle to compare.
- Night transitions between day and night. Outlines displays green light bounds, red occluders and yellow visibility regions.

The [scene code](court.dart) uses the repository's [engine2d lighting module](../../../../../../project/packages/engine2d/lib/lighting.dart). World coordinates follow the 1672 × 941 [base image](assets/court.webp). Six pillar polygons are static occluders. The engine composites two stone lanterns, four cool lights and the butterfly's main, additive and pulsing lights. The [foreground component](fireflies.dart) draws wings, trails, fireflies and pillar rim highlights.

The base image was generated with built-in imagegen. The preview shows the scene running in Chrome. Native builds use engine2d's declared Flame extensions. On macOS spine_flutter requires CocoaPods.

The [normal map](assets/court_normal.webp) matches the base dimensions. RG encodes normal X and Y. B stores specular strength for bronze, stone and water. An offline tool estimates materials from hue, luminance and sundial bounds and computes multiscale height gradients. Install libwebp's `dwebp` and `cwebp`, then in `apidemo/` run `dart tool/bake_court_normals.dart` to rebake. Only the butterfly's main light adds one runtime pass. Lanterns, cool lights and halos skip normal calculations.

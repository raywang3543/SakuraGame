# Paper Courier

[简体中文](README.zh-CN.md)

Run from `Templates/style/catalog/briefs/apidemo/` or search the gallery for Paper Courier or `paperCourier`.

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/paperCourier/main.dart
# WebGL 2
flutter run -d chrome -t lib/paperCourier/main.dart
```

Click Fold or press Space to fold or unfold. When open, hold E to fold temporarily and release to restore. Drag to orbit and zoom with the wheel or two fingers. Step shows coordinated limb and tail movement while walking in place. Paper compares base colors with grain, stepped lighting, shadows and distance fog. Click Reset or press R to restore the initial view and motion.

## Port to another Flutter Scene project

1. Copy this directory to `lib/paperCourier/`. Use apidemo's `flutter_scene: 0.24.3`, `vector_math` and `hooks` dependencies. Declare `lib/paperCourier/assets/` and `flutter_scene_generated/` in `pubspec.yaml` under `flutter.assets`.
2. Add this call to the build callback in `hook/build.dart` using `package:flutter_scene/build_hooks.dart`. If relocating source, update shader paths in the manifest and model loading paths. With the template's GameAsset you can store both GLBs in your own model directory and load them via `Node.fromGlbBytes`.
   ```dart
   await buildTargetShaderBundleJson(
     buildInput: input,
     buildOutput: output,
     manifestFileName: 'lib/paperCourier/paper_courier.shaderbundle.json',
     glesLanguageVersion: 300,
   );
   ```
3. Embed `PaperCourier()` for the whole demo. Refer to `stage.dart` for custom camera and input handling. This character-only example assumes initialization is complete and `scene` is a Flutter Scene Scene instance.

   ```dart
   final paper = await PaperRenderer.load();
   final model = await Node.fromGlbAsset(
     'lib/paperCourier/assets/courier.glb', maxTextureSize: 4096,
   );
   final courier = CourierRig(paper, model);
   final motion = FoldMotion();
   scene.add(courier.root);

   void update(double dt, double elapsed, Vector3 foot, bool held) {
     motion.advance(dt, folded: held);
     final angle = courier.pose(
       foot: foot, yaw: pi, fold: motion.value, time: elapsed,
     );
     paper.update(foot: foot, yaw: angle);
   }
   ```

   Call update once before warm-up and on every subsequent frame. Time uses seconds and angles use radians. The host owns and releases the scene on exit. This example mirrors X as in the original, so configure the scene root, camera coordinates and `mirrorX: true` together. Use defaults for unmirrored scenes.

## Edit art and animation

- **Materials.** `paper.dart` shares materials by surface type and source texture. Nodes passed to `instance` require a PBR primitive with a base-color texture. Preserve UVs, normals and vertex colors. Returned nodes reuse geometry. The caller sets transforms. Opaque paper discards atlas pixels below 0.31 alpha. Glass blends separately.
- **Grain.** In `press.frag` characters use model UVs, horizontal planes use world XZ and vertical faces use (X+Z,Y). `PaperRenderer.load(grain: 0)` disables procedural grain alone. `update(enabled: false)` disables the entire paper lighting effect.
- **Paper pieces.** Parts in `courier.glb` have front and back contours 0.011 apart. Parts such as the head use different atlas regions per side and pale vertex colors on the edges. The cream border and dark inner outline come from the atlas. When replacing characters preserve names, pivots and proportions or reset attachment points in `courier.dart`. Constructor `skin` values 0, 1, 2 and 3 select cat, rabbit, bear and penguin.
- **Orientation.** `motion.dart` folds in 0.10 seconds and unfolds in 0.16. Folding turns the figure sideways around the vertical axis and draws in its limbs. Omit `cameraYaw` for model inspection. Pass horizontal camera angle for distant figures to preserve front and back views while limiting side rotation. `stride` ranges from −1 to 1.
- **Scene.** Paper materials alone require neither `orbit.glb` nor `orbit_shadows.dart`. Use `PaperSurface.board` for your own meshes. Geometric shadow approximations support one standard courier and up to 18 grounded boxes. For another map supply tuples of center X, center Z, half-width, half-depth and height. Omit the list to remove building shadows. Adjust `silhouette` when changing character proportions. Default light direction (12,18,8) comes from the original orbit.lighting.json.

## Sources and checks

Models come unchanged from `Products/paper-city/arts/models/` as `courier.glb` and `scenes/orbit.glb`. Part assembly and shading adapt `game/lib/view/orbit.dart` and `game/shaders/press.frag` in the same archive. The repository MIT license is included. Runtime requires neither the original project nor network services.

Run `flutter test test/paper_courier_test.dart` to check duration, mid-animation reversal, fixed orientation and camera-assisted orientation.

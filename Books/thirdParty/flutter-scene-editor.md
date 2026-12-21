# Edit scenes in Flutter Scene Editor

For new 3D scenes, first generate suitable models and lighting in [Vegetation Studio](foliage-mass-prototype.md), then assemble and adjust them in Flutter Scene Editor as needed. Deliver standalone models under the [GLB asset rules](../../Skills/plan-game/references/art-references.md#3d-games).

## Check the environment

During planning, check for a connected Flutter Scene Editor MCP server, system application directories or a user-specified installation. On macOS use these commands to inspect common locations and versions.

```sh
for app in "/Applications/Flutter Scene Editor.app" "$HOME/Applications/Flutter Scene Editor.app"; do
  if test -x "$app/Contents/MacOS/Flutter Scene Editor"; then
    printf '%s\n' "$app"
    plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"
  fi
done
```

Recheck the environment during implementation. Use MCP `tools/list` or the desktop UI to confirm model import, editing and saving. The desktop UI works without MCP. If the editor is absent, unusable or unnecessary, follow the [GLB integration procedure](../../Skills/implement-game/references/assets.md#3d-scenes) without installing it.

## Editing and export

1. **Prepare inputs.** In Vegetation Studio invoke `scene_export_glb` with `includeLighting: true`. Save the matching model and lighting JSON from one export in a production directory under `Tools/Agent/`. Record their paths and keep key camera references for comparison.
2. **Assemble the scene.** Import the GLB and check units, axes, pivots and materials. Follow `art-plan.md` to adjust node hierarchy, layout, landmarks, occlusion and viewpoints. Calibrate against the JSON key light, fill, ambient light, exposure and shadows. Check supported import formats first. If the editor cannot read Vegetation Studio JSON directly, set preview lighting from its parameters.
3. **Choose runtime lighting.** If the scene saves adjusted lights and environment, apply those settings on load without layering the original JSON over them. To keep original lighting, remove corresponding preview lights, bundle the matching JSON and apply it at runtime with [VegetationSceneLighting](../packages/engine3d.md#import-vegetationstudio-lighting). Verify the result because this replaces ambient light and clears the skybox.
4. **Save and review.** Deliver the final scene (e.g. `level.fscene`) with referenced models, prefabs, textures, materials and environment files. Use relative paths. Reopen and verify changes. Follow the [asset directory conventions](../../Skills/implement-game/references/assets.md#asset-directories) to sync to `project/arts/` and GameAsset. Leave production-only files in `Tools/Agent/`.

## Scene compilation and loading

In the [template engine](../../Templates/project/packages/engine3d/pubspec.yaml)'s [flutter_scene 0.25.1 asset build process](https://pub.dev/packages/flutter_scene/versions/0.25.1), `.fscene` is the build input and `.fsceneb` the generated runtime file. Check the steps against the version locked by the project.

1. Check build hooks in the scene package `project/packages/GameAsset/`. For native scenes add compatible `flutter_scene` and `hooks` dependencies as needed. In `hook/build.dart` call `buildScenes` and optionally `buildMaterials`. In the package's `pubspec.yaml` register `flutter_scene_generated/` under `flutter.assets`. Register directly read files such as lighting JSON separately. Give GLBs and scene documents in the same directory different base names to avoid output collisions.
2. Load by package source path in `SceneHost.prepareScene`. This example uses the editor's saved environment. To apply original lighting in game, omit `applyStageTo` and load JSON as above.

   ```dart
   final level = await loadScene(
     'assets/3d/models/scenes/forest/level.fscene',
     package: 'game_asset',
     applyStageTo: scene,
   );
   if (scene.isDisposed) return;
   scene.add(level);
   ```

3. Launch the web release through its official entry point and verify the final scene loads. Compare an edited landmark from the same viewpoint for position, orientation, material and shadows. Check dependency requests, collision bounds and camera occlusion. Verify independent builds and play without the editor or production directory.

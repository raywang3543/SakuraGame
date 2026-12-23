# engine3d Flutter Scene 3D host plugin

engine3d embeds a real-time Flutter Scene view in Flutter apps and manages scenes from GPU initialization to unmounting. The Dart package `kinetic_engine_3d` uses `flutter_scene` 0.25.1. Preload models and textures through the host, update nodes in frame callbacks and wrap the view in Flutter widgets to overlay a HUD. [Package guide](../../Templates/project/packages/engine3d/README.md) · [Host source](../../Templates/project/packages/engine3d/lib/src/scene_host.dart)

## Features

- **Initialize and warm up.** Await `Scene.initializeStaticResources()` before calling the scene factory and optional `prepareScene(scene)`. Once prepared, mount `SceneView` with warm-up enabled. Show `loadingBuilder` during loading. Initialization or preparation errors open an error view with a retry button by default.
- **Replace and release.** Changing `sceneKey` or using the default retry button creates a fresh scene. Generation checks prevent stale asynchronous initialization from replacing the current view. Cleanup removes content under the root, calls the `releaseScene` bound at creation and finishes with `Scene.dispose()`. When replacing a mounted scene, old resources are released after that frame's view update. Check that your resource scope remains active before mounting asynchronously loaded nodes.
- **Update and pause.** `SceneHost` defaults to uncapped rendering. Browser scheduling, screen refresh and load determine actual frame rate. Pass a finite positive limit such as `maxFrameRate: 60` to cap it. `onTick` receives elapsed time as a `Duration` and a delta clamped to 0–0.05 seconds. Advance by time to avoid speeding up on high-refresh displays. The host uses `TickerMode` to pause the view ticker in the background or with `running: false`. For a simulation clock that freezes on pause, accumulate active deltas in the callback.
- **Integrate with the host.** Poll the gamepad, publish an input frame and run game logic in the same tick. Create a scene resource scope in `prepareScene` and clean it up in `releaseScene`. [GameInput](GameInput.md) · [GameAsset](GameAsset.md) · [GameNet](GameNet.md)

## Public API

New projects enable dynamic resolution in `SceneHost` by default. Flutter Scene adjusts 3D target width and height using frame time, from 70% to 100% of `Scene.renderScale` by default. Flutter HUD resolution stays fixed. The host leaves global lighting and quality levels unchanged and stores no sampling history. Resolution changes reallocate some targets, so peak memory may stay high. For fixed resolution set `adaptiveResolution: false`.

Before `prepareScene` the host runs `applyResolutionSettings(scene.renderQuality)`. Override settings in the callback if needed. Changing the frame cap, adaptive switch or minimum scale below at runtime reapplies host settings. Other widget rebuilds preserve callback settings.

Import `package:kinetic_engine_3d/engine_3d.dart`. The host entry point is `const SceneHost({...})`. Each item below is a named constructor argument and matching read-only field. Flutter's `key` is also accepted.

| Parameter | Type | Purpose |
| --- | --- | --- |
| `createScene` | `Scene Function()`, required | Create an independent scene on initialization, replacement or retry. |
| `prepareScene` | `FutureOr<void> Function(Scene scene)?` | Prepare nodes and dependencies after GPU initialization and before display. |
| `releaseScene` | `void Function(Scene scene)?` | Synchronously release application resources after node removal. |
| `sceneKey` | `Object?` | Replace the scene when the value changes. Use this to retry from a custom error view. |
| `camera` | `Camera?` | Specify the viewing camera. |
| `viewsBuilder` | `SceneViewsBuilder?` | Mutually exclusive with `camera`. Return a `List<RenderView>` each frame. Views share one scene and logic update. Omit for a single camera. See [GameXR](GameXR.md) for stereo and headset integration. |
| `onTick` | `SceneTickCallback?` | Receive `(Duration elapsed, double deltaSeconds)` and update gameplay and nodes. |
| `maxFrameRate` | `double?`, default `null` | Omit or pass `null` for uncapped rendering. The app manages network ticks and fixed steps separately. |
| `adaptiveResolution` | `bool`, default `true` | Adapt only 3D resolution. Target `maxFrameRate`, or 60 FPS when `null`. |
| `minRenderScale` | `double`, default `0.70` | Minimum width and height scale, greater than 0 and at most 1. |
| `webPresentation` | `ScenePresentation`, default `flutterCanvas` | Single-view web projects can use `ScenePresentation.domCanvas` for direct display without per-frame uploads. Flutter filters and widget screenshots cannot include the separate canvas. Flutter still composites multiple views. Measure extra canvas overhead first on WebGL 2. |
| `running` | `bool`, default `true` | Control the scene ticker together with app foreground state. |
| `loadingBuilder` | `WidgetBuilder?` | Build a placeholder during GPU initialization, scene preparation and view warm-up. |
| `errorBuilder` | `Widget Function(BuildContext, Object)?` | Build an error view. Change `sceneKey` via external state to retry. |
| `viewBuilder` | `Widget Function(BuildContext context, Widget view)?` | Wrap the ready view to add HUD or gesture layers. |

The entry point re-exports all of `package:flutter_scene/scene.dart`. Common APIs appear below. Import physics and audio adapters from their dependencies as needed. [Public entry point](../../Templates/project/packages/engine3d/lib/engine_3d.dart) · [Dependencies](../../Templates/project/packages/engine3d/pubspec.yaml)

| Purpose | Common APIs |
| --- | --- |
| Scenes, views and nodes | `Scene`, `SceneGraph`, `SceneView`, `SceneTickCallback`, `Node` |
| Models, meshes and textures | `loadScene()`, `releaseScene()`, `Node.fromGlbAsset()`, `Node.fromGlbBytes()`, `Mesh`, `MeshComponent`, `Texture2D`, `loadTexture()` |
| Cameras and lighting | `Camera`, `PerspectiveCamera`, `OrthographicCamera`, `DirectionalLight`, `PointLight`, `SpotLight` |
| VegetationStudio terrain | `VegetationTerrain.fromJson()`, `loadAsset()`, `heightAt()`, `normalAt()`, `slopeDegreesAt()` |
| VegetationStudio scene lighting | `VegetationSceneLighting.fromJson()`, `loadAsset()`, `applyTo()`, `backgroundColor` |
| Materials and animation | `Material`, `PhysicallyBasedMaterial`, `UnlitMaterial`, `EnvironmentMap`, `Animation`, `AnimationClip`, `AnimationPlayer` |

### Choose an animation path

Use a node transform for a simple moving part such as a hinged lid. A single looping GLB clip can use `AnimationPlayer` directly. For locomotion blending, state transitions, procedural joints, masked layers, mixed GLB and procedural motion, retargeting, IK, secondary motion or ragdolls, follow [plugin selection](../../Skills/plan-game/references/plugins.md#package-selection) and add [GameAnimation3D](GameAnimation3D.md) to the app alongside `engine3d`. The engine has no dependency on the animation package.

Bind each actor after loading in `prepareScene`. Keep placement on an unbound parent and give each animated joint one writer. In `onTick`, advance the graph once per simulation step using seconds, apply the pose before drawing and share it across views. Release the actor's graph and node references with its scene. See the [walk, run and aim example](GameAnimation3D.md#blend-glb-and-procedural-motion).

### Sample VegetationStudio terrain

Register the [matching GLB and terrain JSON](../thirdParty/foliage-mass-prototype.md#terrain-height-editing) as assets. Load the GLB as usual. Use `VegetationTerrain.loadAsset(path, bundle: optionalBundle)` or `VegetationTerrain.fromJson(source)` for the adjacent `.terrain.json`. The parser checks version 1, positive `size` in metres, `resolution` samples per side and a square array of signed millimetres in `heightsMm`. Malformed input throws `FormatException`.

```dart
// Load once during scene preparation.
final terrain = await VegetationTerrain.loadAsset('$assetStem.terrain.json');

// Query in the movement loop. Handle out-of-bounds movement in the game.
double? standingHeight(double x, double z, double footOffset) {
  final y = terrain.heightAt(x, z);
  return y == null ? null : y + footOffset;
}
```

Use tile-local coordinates centred on the origin with +Y up. Convert positions to and from local space if the GLB is moved, rotated or scaled. `heightAt(x, z)` returns metres, `normalAt(x, z)` returns an upward unit face normal and `slopeDegreesAt(x, z)` returns the slope from horizontal. All three return `null` outside the closed tile or for non-finite coordinates. Samples use the GLB triangle split from upper right to lower left, with +X across columns and +Z down rows. The grid represents one elevation per point. Handle walls, overhangs, bridges and physics collisions separately. For foot planting use [terrainGround3D and FootIK3D](GameAnimation3D.md#constraints-and-dynamics) in the animation package.

### Import VegetationStudio lighting

`VegetationSceneLighting` reads the `*.lighting.json` file from VegetationStudio's Scene assembly → Export GLB. It supports version `1` and sRGB output. Register the file and matching GLB as Flutter assets. [Lighting importer](../../Templates/project/packages/engine3d/lib/src/vegetation_scene_lighting.dart)

| API | Purpose |
| --- | --- |
| `VegetationSceneLighting.fromJson(String source)` | Parse JSON text read by the caller or received over the network. Invalid formats or fields throw `FormatException`. |
| `VegetationSceneLighting.loadAsset(String assetPath, {AssetBundle? bundle})` | Load and parse a Flutter asset, returning `Future<VegetationSceneLighting>`. Defaults to `rootBundle`. |
| `lighting.applyTo(Scene scene)` | Apply key, fill and hemispheric ambient lighting, exposure, tone mapping and key shadows after GPU initialization. Repeated calls replace previously imported lights. |
| `lighting.backgroundColor` | Optional sRGB background from JSON. Place a `ColoredBox` behind the transparent scene view to preserve the exported color. |

Import aligns coordinates with the GLB, converts light colors to linear RGB and builds diffuse ambient lighting from sky color, ground color and hemisphere direction. `applyTo()` replaces ambient lighting, clears the skybox and disables auto exposure. Use a scene without extra lights to match the export.

Shadow filter radius and depth bias convert to world units. Flutter Scene computes shadow coverage and softness. The original orthographic shadow frustum, filter sampling and some intensity behavior are specific to Three.js. The GLB and application scene settings determine vegetation materials and the viewing camera.

## Integration example

```dart
import 'package:kinetic_engine_3d/engine_3d.dart';

SceneHost create3dHost({
  required String levelId,
  required Scene Function() createScene,
  required void Function(double dt) update,
}) =>
    SceneHost(
      sceneKey: levelId,
      createScene: createScene,
      onTick: (_, dt) => update(dt),
    );
```

Load the GLB and apply lighting in `SceneHost.prepareScene`. Set the background with `viewBuilder`.

```dart
import 'package:flutter/widgets.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

Future<SceneHost> createVegetationHost(String assetStem) async {
  final lighting = await VegetationSceneLighting.loadAsset(
    '$assetStem.lighting.json',
  );
  return SceneHost(
    sceneKey: assetStem,
    createScene: Scene.new,
    prepareScene: (scene) async {
      final model = await Node.fromGlbAsset('$assetStem.glb');
      if (scene.isDisposed) return;
      lighting.applyTo(scene);
      scene.add(model);
    },
    viewBuilder: (_, view) {
      final color = lighting.backgroundColor;
      return color == null ? view : ColoredBox(color: color, child: view);
    },
  );
}
```

## Directory structure

```text
Templates/project/packages/engine3d/
├── README.md
├── analysis_options.yaml
├── lib/
│   ├── engine_3d.dart
│   └── src/
│       ├── scene_host.dart
│       ├── vegetation_scene_lighting.dart
│       └── vegetation_terrain.dart
└── pubspec.yaml
```

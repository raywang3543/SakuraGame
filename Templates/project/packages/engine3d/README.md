# kinetic_engine_3d

[简体中文](README.zh-CN.md)

Import `package:kinetic_engine_3d/engine_3d.dart` for `SceneHost` and Flutter Scene APIs for scenes, models, cameras, materials and lights. Runtime dependencies are Flutter and `flutter_scene`. Declare and import `vector_math` directly for vectors and matrices.

`SceneHost` manages GPU initialization, warm-up, loading and scene disposal. Change `sceneKey` to replace a scene or retry. The default error view also offers a retry button. Update nodes in `onTick(elapsed, dt)`. The host caps `dt` at 0.05 seconds. Backgrounding or setting `running: false` pauses rendering.

`maxFrameRate` defaults to `null` for uncapped rendering. Browser scheduling, display refresh and load determine actual frame rate. Pass a finite positive value such as `maxFrameRate: 60` to cap it. Advance gameplay by time to avoid acceleration on high-refresh displays.

Dynamic resolution is enabled by default. Flutter Scene adjusts 3D width and height from 70% to 100% of `Scene.renderScale` based on frame time. The Flutter HUD stays at native resolution. Target `maxFrameRate` or 60 FPS when uncapped. The host preserves quality and global lighting settings without enabling extra performance logs.

- For a fixed render scale use `SceneHost(createScene: Scene.new, adaptiveResolution: false)`.
- For finer detail use `SceneHost(createScene: Scene.new, minRenderScale: 0.85)`. The minimum must be greater than 0 and at most 1.

`prepareScene(scene)` runs after GPU initialization and defaults, before display, and can override `scene.renderQuality`. Changing the frame cap, adaptive switch or minimum scale reapplies host settings. `releaseScene(scene)` runs after node detachment and before `Scene.dispose()`, including on preparation failure or scene replacement. Wrap the ready view with `viewBuilder`.

Within a scene tick, poll the gamepad and publish input with [GameInput](../GameInput/README.md) before updating game logic. Manage resources requiring explicit disposal with [GameAsset](../GameAsset/README.md)'s `ResourceScope`. After asynchronous loading check the scope is still active before attaching nodes.

For split screen, pass multiple cameras and viewports via `SceneHost.viewsBuilder`, mutually exclusive with `camera`. Ordinary games can omit it. Optional GameXR supplies stereo and head tracking without adding a dependency to engine3d.

Single-camera web games may set `webPresentation: ScenePresentation.domCanvas` to send frames directly to a separate canvas and avoid per-frame Flutter uploads. The default remains `ScenePresentation.flutterCanvas`. Flutter filters and widget screenshots exclude the separate canvas. On WebGL 2 an extra canvas may cost more. Compare on target browsers first and capture full-page screenshots.

## VegetationStudio terrain

Export GLB and terrain JSON together with `scene_export_glb` and `includeTerrain: true`. Register both assets. Load the companion file once using `await VegetationTerrain.loadAsset(path)` or parse text with `VegetationTerrain.fromJson(source)`. In tile-local metres, use `heightAt(x, z)`, `normalAt(x, z)` and `slopeDegreesAt(x, z)` for elevation, upward face normal and slope. All return `null` outside the tile. Apply the model transform separately and configure physics colliders as needed.

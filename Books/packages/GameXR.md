# GameXR optional spatial interaction plugin

[GameXR](../../Templates/project/packages/GameXR/) uses [engine3d](engine3d.md) scenes, materials, animation and rendering. For conventional games, omit GameXR and keep the original `SceneHost` and input methods. The manifest still classifies the game as 3D.

| Use case | Entry point | Capabilities and limits |
| --- | --- | --- |
| Mobile split-screen VR | `XRSceneHost` + `XRMobileVR` | Read Android, iOS or browser orientation via [flutter_rotation_sensor](https://pub.dev/packages/flutter_rotation_sensor). Rotation tracking only, without phone lens distortion correction. |
| Desktop debugging or external trackers | `XRStreamBackend` | Supply a pose stream that supports resubscription. Screen-based AR/MR also requires calibrated views, a real-world background and a tracking source. |
| WebXR VR | `XRWebSession.start(mode: XRMode.vr, ...)` | Use device views, projections and input. Positional tracking, controllers and hand joints depend on hardware and permissions. |
| WebXR AR / MR | `XRMode.ar` or `XRMode.mr` | Both request `immersive-ar`. Environment hit testing is optional for AR and required for MR. The device composites passthrough. Enable spatial anchors where supported. |

WebXR support is experimental. Native OpenXR, ARCore and ARKit drivers are unavailable. WebGL or split-screen support alone cannot establish headset compatibility. Keep the regular 3D entry point and enter XR only on user request. Allow return to standard mode on unsupported devices, denial of permission, tracking timeout or session exit.

## Add packages

Follow the [package selection rules](../../Skills/plan-game/references/plugins.md) and add the entries below to the plugin manifest. Keep just one engine3d entry. Only XR dependencies are shown.

| Package | Purpose | Dependencies |
| --- | --- | --- |
| `kinetic_engine_3d` (directory `engine3d`) | Create and load shared 3D scenes | Flutter SDK, flutter_scene, flutter_scene_fmod, flutter_scene_rapier, flutter_scene_soloud, scene, vector_math |
| `game_xr` (directory `GameXR`) | Stereo views, poses and spatial interaction | Local kinetic_engine_3d, Flutter SDK, flutter_scene, flutter_rotation_sensor, vector_math, web |

Add `game`, `packages/engine3d` and `packages/GameXR` to the Dart workspace. Merge these dependencies into the app's `pubspec.yaml` without removing existing declarations. When upgrading, check that `SceneHost` has `viewsBuilder`. The copy script skips existing plugins.

```yaml
dependencies:
  kinetic_engine_3d:
    path: ../packages/engine3d
  game_xr:
    path: ../packages/GameXR
```

On Android, inside `<application>` add `<meta-data android:name="io.flutter.embedding.android.EnableFlutterGPU" android:value="true" />`. On iOS, set `FLTEnableFlutterGPU` to true in Info.plist. Web uses WebGL2. The sensor dependency declares Material icons. If using them, set the app's `flutter` section to include `uses-material-design: true`.

## Mobile stereo

```dart
import 'package:flutter/widgets.dart';
import 'package:game_xr/game_xr.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

// Keep the instance in page State and reuse it across rebuilds. In the entry button handler,
// call await XRMobileVR.requestPermission() and mount only after permission is granted.
final tracking = XRMobileVR();

Widget stereo(Scene Function() create, SceneTickCallback tick, Widget fallback) {
  return XRSceneHost(
    createScene: create,
    backend: tracking,
    stereo: XRStereo(ipd: .064, convergence: 2),
    onTick: tick,
    errorBuilder: (_, error) => fallback,
  );
}
```

- Units are meters. X points right, Y up and Z forward. The head starts at the origin. Pass the spawn point to `XRMobileVR(origin: ...)`. The first sample defines forward. After rotating to landscape, use `tracking.recenter()` to recalibrate on the next sample.
- Both eyes share one scene and logic update. Run `onFrame(frame, elapsed, dt)` before `onTick(elapsed, dt)` and advance gameplay only once. Each dt is capped at 0.05 seconds. Updates follow screen refresh by default. Reuse scene loading and disposal through `prepareScene`, `releaseScene` and `sceneKey`.
- Unsubscribe on `running: false`, disabled page TickerMode or backgrounding. Wait for a fresh pose on resume. Show `errorBuilder` after an initial wait over 5 seconds, an unsupported backend or a stream error. Change `sceneKey` to retry. Raise a low sampling rate only while the mobile pose backend is mounted. Restore it when the last subscription ends.
- `xrPick(scene, frame.head)` returns geometry hits. Detect sustained gaze with `XRDwell<Node>().update(hit?.node, dt)`. Reuse the detector across frames and call `reset()` on pause or tracking loss. For controller aiming pass `input.aim` instead. Multiview disables SceneView's automatic single-camera pointer picking.
- `XRPlane.hit(ray)` tests only a bounded local XZ plane. Device environment hits come from `frame.hits`. For custom backends, use `XRStreamBackend` to create a fresh stream and release devices on cancellation. AR/MR must explicitly declare supported modes and provide `views`. Compose a real-world background with `viewBuilder`.

## Immersive browser sessions

Import this entry point only in web sources. Use conditional imports in cross-platform apps. Use HTTPS or local development and check basic session support with `XRWebSession.supported(mode)`. Actual extensions depend on startup results. For embedded pages, check the host's `xr-spatial-tracking` permissions policy and test the session in the target browser.

```dart
import 'package:game_xr/game_xr_web.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

// Await Scene.initializeStaticResources() and prepare a separate scene before showing the entry button.
// Call this function directly on click. Catch startup errors in the page and return to normal play.
Future<void> enterVR(Scene scene, XRFrameCallback update) async {
  final session = await XRWebSession.start(
    mode: XRMode.vr,
    scene: scene,
    onFrame: update,
  );
  await session.done;
}
```

1. The app owns the scene. WebXR controls the frame loop during the session. Never mount the same scene in SceneHost concurrently. Keep the session reference to call `await session.stop()` when leaving the page. Release scene and assets after startup failure or completion of `done`. Keep AR/MR backgrounds transparent so opaque skyboxes cannot hide the surroundings.
2. `frame.inputs` exposes pointing and grip poses, handedness, selection and available joints. Preview forward hits with `frame.hits`. In `onFrame`, check `session.supportsAnchors` and a valid hit, then call `session.anchor('piece', 0)` once per placement action and handle Future errors. Track the anchor through `frame.anchors['piece']`. Its key disappears when tracking is lost. Remove it with `session.removeAnchor('piece')`. Anchors last for this session only.
3. The [WebGL submission code](../../Templates/project/packages/GameXR/lib/src/web_layer.dart) uses Flutter Scene's public texture API. On upgrades verify both package versions, browser XR compatibility, stereo viewports, vertical orientation and alpha. Native entry points exclude this code.

## Regression and device checks

- In a workspace with packages copied and dependencies resolved, run `flutter analyze` in each package. Build a separate web project with engine3d alone. Verify that the lockfile excludes `game_xr` and `flutter_rotation_sensor` and that a single camera works independently.
- On a landscape phone, check for zero vertical disparity, correct near and far parallax, head rotation, recentering, pause and resume, and permission denial. Check update rate, camera and game movement and subscription cleanup in the background.
- On a headset, test frame submission, tracking loss and recovery, effective frame rate and controller selection. For AR/MR check transparency, real surface hits and anchor stability. Enter and exit repeatedly to verify cleanup. Simulations cannot verify optics, device latency or actual permissions.

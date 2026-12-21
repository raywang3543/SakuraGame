# game_xr

[简体中文](README.zh-CN.md)

Optional for SakuraGame 3D games. Standard games can use `SceneHost` without copying this package. For XR, add `packages/engine3d` and `packages/GameXR` to one Dart workspace and reference both by path from the app. Older engine3d copies must first incorporate `SceneHost.viewsBuilder`.

- `package:game_xr/game_xr.dart` provides mobile stereo views, pose streams, spatial rays and gaze selection. Enable Flutter GPU before using native Flutter Scene.
- `package:game_xr/game_xr_web.dart` is web-only. Start immersive browser VR or AR from a user click and submit frames using device views. Verify this path on target hardware.
- Mobile split screen tracks rotation only. Phone lens correction and native OpenXR, ARCore and ARKit drivers are unavailable. External drivers can implement `XRBackend` to supply spatial data.

After resolving workspace dependencies, run `flutter analyze` in this package. See the [GameXR integration guide](../../../../Books/packages/GameXR.md) for configuration and device checks.

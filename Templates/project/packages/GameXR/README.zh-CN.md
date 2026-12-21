# game_xr

[English](README.md)

供 SakuraGame 的 3D 游戏按需选用。普通游戏继续使用 `SceneHost`，无需复制本包。使用 XR 时在同一个 Dart workspace 中加入 `packages/engine3d` 和 `packages/GameXR`，应用按路径依赖两者。已复制的旧版 engine3d 需先合并 `SceneHost.viewsBuilder`。

- `package:game_xr/game_xr.dart` 提供手机双目视图、姿态流、空间射线与凝视选择。使用原生 Flutter Scene 时先启用 Flutter GPU。
- `package:game_xr/game_xr_web.dart` 仅供 Web 使用。通过用户点击启动浏览器的沉浸式 VR 或 AR 会话，使用设备视图提交画面。该路径仍需目标设备验证。
- 手机分屏仅追踪旋转。不提供手机镜片校正、原生 OpenXR、ARCore 或 ARKit 驱动。外部驱动可实现 `XRBackend` 接入空间数据。

在已解析依赖的 workspace 下，进入本包运行 `flutter analyze`。配置示例与真机检查见仓库的 [GameXR 接入说明](../../../../Books/packages/GameXR.md)。

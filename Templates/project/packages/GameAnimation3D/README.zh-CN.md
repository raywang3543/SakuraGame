# game_animation_3d

[English](README.md)

SakuraGame 的可选 3D 角色动画插件。将 `GameAnimation3D` 和 `engine3d` 加入同一个 Dart 工作区，导入 `package:game_animation_3d/game_animation_3d.dart`。

- 用 `SceneRig3D` 绑定需要控制的节点，采样 GLB 中的位移、旋转和缩放轨道。将角色世界位移交给独立的父节点。
- 用 `Motion3D` 将预制片段和程序化动作交给混合器与分层状态机。支持关节遮罩、叠加动画和双关节 IK。
- 每个模拟步对每个角色只调用一次 `rig.apply(graph.advance(dt))`，多个视图共用结果。跳过采样时保持上一帧姿态。姿态缓冲区会复用，需要保留历史时调用 `copy()`。

接入示例和限制见 [GameAnimation3D 指南](../../../../Books/packages/GameAnimation3D.md)。解析工作区依赖后，按[验证步骤](../../../../Books/packages/GameAnimation3D.md#verification)检查插件和接入它的游戏。

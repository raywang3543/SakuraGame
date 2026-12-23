# game_animation_3d

[English](README.md)

SakuraGame 的可选 3D 角色动画插件。将 `GameAnimation3D` 和 `engine3d` 加入同一个 Dart 工作区，导入 `package:game_animation_3d/game_animation_3d.dart`。

- 用 `SceneRig3D` 绑定需要控制的节点，采样 GLB 中的位移、旋转和缩放轨道。将角色世界位移交给独立的父节点。
- 用 `Motion3D` 将预制片段和程序化动作交给混合器与分层状态机。支持关节遮罩、叠加动画和双关节 IK。
- 每个模拟步对每个角色只调用一次 `rig.apply(graph.advance(dt))`，多个视图共用结果。跳过采样时保持上一帧姿态。姿态缓冲区会复用，需要保留历史时调用 `copy()`。

接入示例和限制见 [GameAnimation3D 指南](../../../../Books/packages/GameAnimation3D.md)。解析工作区依赖后，按[验证步骤](../../../../Books/packages/GameAnimation3D.md#verification)检查插件和接入它的游戏。

## 接触与骨骼动力学

用 `rig.skeleton()` 取得连续骨架，传入外层父节点的世界位置和旋转。用 `Retarget3D` 按绑定姿态重定向动作。在 `modifiers` 中按需加入视线追踪、FABRIK 或 CCD 多关节 IK、全身 IK 和足部 IK。原点居中的 VegetationStudio 地块可用 `terrainGround3D` 采样。按骨骼分支在 `timedModifiers` 中加入动态骨骼 `SpringBone3D.step` 或布娃娃 `Ragdoll3D.step`。配置球体、胶囊体或平面碰撞，传送和重生后调用 `reset()`。这些约束作用于关节粒子，连续布料和双向刚体交互需要另行接入物理系统。

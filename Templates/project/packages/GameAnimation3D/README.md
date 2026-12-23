# game_animation_3d

[简体中文](README.zh-CN.md)

Optional motion graphs for SakuraGame 3D actors. Copy `GameAnimation3D` and `engine3d` into the same Dart workspace. Import `package:game_animation_3d/game_animation_3d.dart`.

- Use `SceneRig3D` to bind owned joints and sample imported translation, rotation and scale tracks. Keep world movement on a separate parent.
- Combine normalized-phase `Motion3D` callbacks in mixers and independent state machines. Apply masks, additive layers and two-bone IK.
- Call `rig.apply(graph.advance(dt))` once per actor per simulation step, even with multiple views. Skipped samples hold the previous pose. Copy a returned pose before keeping it for history.

See the [integration guide](../../../../Books/packages/GameAnimation3D.md) for examples and limits. Follow the [verification steps](../../../../Books/packages/GameAnimation3D.md#verification) in the resolved workspace and consuming app.

## Contact and physical motion

Use `rig.skeleton()` for a connected selection. Supply the external parent's transform. Use `Retarget3D` for rest-relative motion transfer. Add `LookAtIK3D`, `ChainIK3D` (FABRIK or CCD), `FullBodyIK3D` and `FootIK3D` as needed through `modifiers`. Use `terrainGround3D` with a centred VegetationStudio tile. Append `SpringBone3D.step` and `Ragdoll3D.step` to `timedModifiers` on the relevant branches. Fit sphere, capsule or plane colliders, then reset state after teleporting. These particle constraints support secondary motion and falls. Use a separate solver for cloth surfaces or two-way physics.

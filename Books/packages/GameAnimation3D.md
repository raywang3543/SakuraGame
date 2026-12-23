# GameAnimation3D

[GameAnimation3D](../../Templates/project/packages/GameAnimation3D/) is an optional Dart package for [engine3d](engine3d.md). Use it for 3D locomotion, action transitions, procedural joints, layering, retargeting, IK and bone dynamics. A static model, a simple transform or a single looping clip can stay on the engine's direct APIs. 2D games skip this package.

## Integration

Follow [plugin selection](../../Skills/plan-game/references/plugins.md#package-selection). Include both rows in the existing table in `plugin-plan.md`.

| Package | Purpose | Dependencies |
| --- | --- | --- |
| `kinetic_engine_3d` (directory `engine3d`) | Host the scene and load models | Flutter, material_ui, flutter_scene and its adapters, scene, vector_math |
| `game_animation_3d` (directory `GameAnimation3D`) | Control animated joints and blend motion | Local kinetic_engine_3d, vector_math |

Add both directories to the game workspace. Merge these paths into the app's dependencies and run `flutter pub get`. Declare `vector_math` directly if the app imports its types.

```yaml
dependencies:
  kinetic_engine_3d:
    path: ../packages/engine3d
  game_animation_3d:
    path: ../packages/GameAnimation3D
```

## Blend GLB and procedural motion

This example expects an imported model with `Walk`, `Run` and a unique `Arm.R`. Use the actual track names and align left and right foot contacts across locomotion clips. The example covers movement at 2–6 m/s. Add an idle input at zero for standing. The second layer adds a local arm offset while aiming.

```dart
import 'package:game_animation_3d/game_animation_3d.dart';
import 'package:kinetic_engine_3d/engine_3d.dart' show Node;

class ActorMotion {
  ActorMotion(Node model) {
    final walk = model.findAnimationByName('Walk')!;
    final run = model.findAnimationByName('Run')!;
    rig = SceneRig3D.forClips(model, [walk, run], extraJoints: ['Arm.R']);
    final gait = MotionMixer3D.axis({
      2: rig.clip(walk),
      6: rig.clip(run),
    }, () => speed);
    final legs = MotionPlayer3D({
      'move': MotionState3D(gait.sample, duration: .8),
    }, initial: 'move');
    final arm = MotionPlayer3D({
      'rest': MotionState3D((phase, pose) {}, duration: 1),
      'raise': MotionState3D((phase, pose) {
        final hand = pose['Arm.R'];
        hand.position.y += .12 * phase;
      }, duration: .4, loop: false),
    }, initial: 'rest', transitions: [
      Transition3D('rest', 'raise', (_) => aiming, fade: .08),
      Transition3D('raise', 'rest', (_) => !aiming, fade: .12),
    ]);
    graph = AnimationGraph3D(rig.rest, [
      MotionLayer3D(legs),
      MotionLayer3D(arm, mask: {'Arm.R'}, additive: true),
    ]);
  }

  late final SceneRig3D rig;
  late final AnimationGraph3D graph;
  double speed = 2;
  bool aiming = false;

  void tick(double dt) => rig.apply(graph.advance(dt));
}
```

Create an actor in `SceneHost.prepareScene` after loading the model. In `onTick`, publish speed and aim after simulation, then call `actor.tick(dt)` once per actor, independent of camera count. Keep world movement on an unbound parent. On replacement or restart discard the old graph and references. Use `rig.reset()` to restore the bind pose when retaining the nodes. Recreate the graph for fresh clocks.

## Motion contracts

- **Ownership.** Bind the specific joints the graph controls. For procedural rigs use `SceneRig3D.bind(root, names)` or a map of joint names to nodes. For imported rigs `forClips` collects the target names and accepts additional joints. Bind before playback. Avoid a second player or another graph writing these nodes. The [adapter](../../Templates/project/packages/GameAnimation3D/lib/src/rig.dart) samples with a separate engine player on detached nodes. It accepts named local translation, rotation and scale tracks. Split out morph weights and property paths before using it. Keep negative scale signs consistent across clips.
- **Sampling.** A `Motion3D` callback writes selected channels of the incoming pose at normalized phase 0–1. Keep it free of gameplay side effects. Use unit quaternions. The caller owns timeline duration in seconds. For one imported clip use its positive `endTime`. A [mixer](../../Templates/project/packages/GameAnimation3D/lib/src/motion.dart) sends the same phase to each input. `axis` interpolates neighboring thresholds, `plane` blends Cartesian samples using gradient bands and `direct` normalizes caller-supplied nonnegative weights. All-zero inputs preserve the incoming pose. Nest mixers through their `sample` methods.
- **States.** Each layer owns a [player](../../Templates/project/packages/GameAnimation3D/lib/src/state.dart). Set `speed` to a nonnegative multiplier or freeze the clock and rules with `paused`. The first matching rule runs before stepping. Use a null source for any state. Use `finished` for one-shot exits or `play('hit', fade: .08)` for immediate interruption. A normal fade advances both motions, an interruption starts from the last blended pose. `syncPhase` carries progress to the incoming state. Fades use elapsed seconds independent of clip speed.
- **Events.** Use markers such as `(phase: .5, name: 'step')` in `MotionState3D.markers` and listen through `onMarker`. Markers in (0, 1] fire on forward crossings including wrapped cycles. Only the current state sends events. Layers at zero weight still advance clocks and markers. Pause unused players or filter callbacks. Keep damage and network state in the game simulation.
- **Layers.** Evaluate in list order. Override blends toward the sampled local pose. Additive applies rotation relative to a reference, plus position and scale differences. The reference defaults to rest. A mask selects exact joint names. Include descendants explicitly to animate their local transforms. Children still inherit parent movement.
- **IK.** Pass `TwoBoneIK3D(...).solve` in the graph's ordered `modifiers`. Supply three directly connected joints, with unit scale on the first two. Convert the target and bend pole into the upper joint's parent space. Adjust `weight` for contact transitions. The [solver](../../Templates/project/packages/GameAnimation3D/lib/src/ik.dart) clamps unreachable targets and preserves bone lengths.
- **Cost.** Build once per actor and reuse motions and pose buffers. `advance` returns a borrowed pose. Use `copy()` for snapshots. For distant actors set `sampleInterval` in seconds after measuring cost. A skipped sample returns null, so `apply` holds the last pose while clocks and events continue. Pass `force: true` for an immediate visual update. Keep full-rate sampling for contact-critical poses.

## Constraints and dynamics

Bind all intermediate parents. Build a `Skeleton3D` from a map of joint name to direct parent name, with `null` for each root, or use `rig.skeleton()` on a connected selection. Use unit joint scales and nonzero lengths. Supply the unbound parent's world translation and unit rotation through `skeleton.origin` and `skeleton.orientation` each tick. Use metres, radians, seconds and +Y up. `skeleton.world(pose)` resolves the current positions and rotations. Targets and colliders below use world space unless attached to a joint. The original `TwoBoneIK3D` still takes upper-parent coordinates.

| Task | Interface and limits |
| --- | --- |
| Transfer a motion | `Retarget3D(source, target, sourceRest, targetRest, mapping)` maps target names to source names. Call `apply(sourcePose, output)` or wrap a clip with `motion(clip)`. It transfers rest-relative orientation in rig space and preserves target offsets. Optionally set `rootScale` for root translation. Bake morphs and topology changes separately. |
| Aim or gaze | `LookAtIK3D(skeleton, joint: ..., target: ..., forward: ..., maxAngle: ...)` rotates the chosen local forward axis toward the target within a cone about the animated direction. Use several weighted passes for spine, neck and eyes. |
| Reach | `ChainIK3D(skeleton, chain: ..., target: ..., method: IKMethod3D.fabrik)` accepts a direct chain including its end point. Choose `IKMethod3D.ccd` for cyclic coordinate descent. Adjust the pole, iteration cap, tolerance and joint limits. |
| Full-body IK | `FullBodyIK3D(skeleton, root: ..., goals: [...])` fits several `IKGoal3D(joint, target, weight: ...)` targets through shared ancestors. Set `maxRootShift` to bound pelvis travel. Zero pins the root. Higher goal weights favour that contact when targets conflict. Set an optional world-space `pole` on a goal for a straight limb folding inward. |
| Foot IK | `FootIK3D` tracks the animated ankle or pins its horizontal support with `planted`. Set contact `weight`, sole offset, knee pole, slope and correction bounds. A missed or steep sample releases the lock. Use a separate instance per foot. For uneven floors, pass both feet to `FootPlacement3D(skeleton, pelvis: ..., feet: ..., maxDrop: ...)` and use its `solve` instead of separate foot callbacks. This lowers the pelvis only as far as needed for leg reach, within the limit. |
| Spring Bone / Dynamic Bone | `SpringBone3D(skeleton, chain: ...)` simulates trailing joints with a fixed attachment, gravity, stiffness, damping, angular limits and collision radius. Use a chain per strip of hair, skirt, cape or tail. |
| Collision | Pass `BoneCollider3D.sphere`, `.capsule` or `.plane` to a dynamics solver. A named `joint` makes coordinates local to the animated collider. Contacts constrain joint particles. Set link density and radius to match visible thickness. |
| Ragdoll | `Ragdoll3D(skeleton, root: ...)` simulates the selected subtree with joint masses, distance constraints, angular limits and collision proxies. Enter at the current pose, call `impulse(joint, impulseVector)` and fade `weight` toward zero over the recovery clip. Gameplay collision and two-way rigid-body interaction remain in the game's physics simulation. |

Use `limits` to map joint names to maximum angular deviation from the incoming pose for IK, or from the initial pose for ragdolls. For spring chains set `maxAngle` relative to the animated link. Dynamic solvers default to steps of 1/120 second with at most 12 substeps per call. They discard excess time after a long frame. Use a positive mass in kilograms, damping in inverse seconds and stiffness in inverse seconds squared. Weight zero clears dynamic history and releases foot locks. Call `reset()` on teleport, restart and rig replacement. A zero time step holds dynamics. Keep contact-critical actors at full sampling. Each actor owns its skeleton and solver instances.

### Plant a foot and simulate a tail

This example assumes a connected rig, a tile at the world origin and an animated character with the named joints. Update the pole, actor transform and gait contact values before advancing. For transformed terrain or moving platforms supply a custom `GroundHit3D?` callback that converts the hit and normal to world space.

```dart
final skeleton = rig.skeleton();
final foot = FootIK3D(
  skeleton, upper: 'Thigh.L', lower: 'Shin.L', tip: 'Ankle.L',
  pole: Vector3(0, 0.5, 1), ground: terrainGround3D(terrain),
  soleOffset: 0.07,
);
final tail = SpringBone3D(
  skeleton, chain: ['Tail0', 'Tail1', 'Tail2'],
  colliders: [BoneCollider3D.sphere(Vector3.zero(), 0.15, joint: 'Hip')],
);
final graph = AnimationGraph3D(
  rig.rest, layers, modifiers: [foot.solve], timedModifiers: [tail.step],
);
void tick(double dt, bool support, double contactWeight) {
  foot.planted = support;
  foot.weight = contactWeight;
  rig.apply(graph.advance(dt));
}
```

Pose-only `solve(Pose3D)` callbacks run after layers in `modifiers`. Then `timedModifiers` run in list order with the pose and elapsed seconds since the last visual sample. A skipped frame advances clocks and defers these callbacks. Apply the resulting pose once. Keep a knockdown branch under one solver's control and reset any suspended secondary chains before resuming.

## Verification

Run the [application checks](../../Skills/implement-game/references/acceptance.md#integration-testing-and-delivery) and exercise GLB import, joint binding, blending, interrupted transitions, events, throttling and IK where applicable.

Build the consuming app for Web release. Follow the [in-game motion checks](../../Skills/plan-game/references/acceptance.md#3d-motion-checks) for foot contacts, simultaneous locomotion and attacks, interruption at peak extension, additive drift, joint masks, target reach, multiple actors, pause and restart. Compare [sampling rates](../../Skills/implement-game/references/acceptance.md#distant-actor-sampling) at the same camera and load.

> See [reference sources and licenses](../../../../../Skills/plan-game/references/art-references.md#reference-library-and-sources).

# 3D animation for SakuraGame

Use this guide for characters, creatures, vehicles and moving props in Flutter Web games. Start with the action through the gameplay camera. Define the pose that signals intent, the instant of contact and the recovery the player can act on. Check the silhouette from behind as well as from the front when the camera follows the actor.

## Choose the motion source

Follow [plugin selection](../../../../../Skills/plan-game/references/plugins.md#package-selection). Keep [engine3d](../../../../../Books/packages/engine3d.md#choose-an-animation-path) as the 3D host. Select a path for each actor or moving part.

| Motion | Authoring and runtime |
| --- | --- |
| Static model, simple transform or one looping clip | Use a static node, animate its local transform around the intended pivot, or play the clip with the engine's `AnimationPlayer`. These cases alone need no animation plugin. |
| Locomotion blending, state transitions, procedural joints, masked layers, combined GLB and procedural motion or two-bone IK | Add [GameAnimation3D](../../../../../Books/packages/GameAnimation3D.md) alongside the engine. Use one graph per actor with a separate player for each layer. |
| A creature or machine with linked parts | Use the [procedural motion examples](game-procedural-animation.md) to design axes, amplitudes and phases. Apply the same selection rules to imported clips and procedural joints. |

Record package names and local dependencies in `plugin-plan.md`. Put model and motion specifications in `art-plan.md`, then map them to features, simulation steps and checks in `development-plan.md`. Use the existing [3D production brief](../../../../../Skills/plan-game/references/3d-model-planning.md#animated-models) and asset IDs.

## Prepare the model and clips

1. **Choose representative poses.** Prioritize actors, gear and landmarks by screen size, interaction and reuse. Follow the [3D art rules](../../../../../Skills/plan-game/references/art-references.md#3d-games) for sources and method. If a humanoid needs a rigging reference, use a full-body front view in a symmetric neutral A or T pose with hands empty and limbs separated. Keep a separate action reference for balance, weight transfer and reach.
2. **Build the hierarchy.** Give the simulation an unbound parent for world placement and facing. Name the driven joints and sockets uniquely. Record local axes, bind pose, scale and which node carries root motion. Prefer in-place locomotion when the simulation handles travel. For authored displacement, account for it exactly once. Check the skin at maximum flexion and extension, including clothing and armor.
3. **Fit attachments.** Parent held gear to a hand socket with a local grip offset. Test the grip during turns, recoil and interruption. For a two-handed prop, choose a driving hand and use the other hand as a follower. Check surface detail, light response and silhouette alongside the character in the target camera.
4. **Prepare each action.** Use compatible full-body motion for weight shifts, attacks, reactions and falls. Retarget incompatible skeletons before export. Match support phases across gaits and mark contact, release and recovery. Specify loop seams, whether a one-shot holds its end pose, and how the next action takes over. Use IK for contact correction within the chain's reach.
5. **Check the actual export.** Follow [animated GLB checks](../../../../../Skills/implement-game/references/assets.md#animated-glb-checks). Resolve the exported names, inspect durations and sample the first, contact and final poses. The graph adapter accepts named local translation, rotation and scale tracks. Separate unsupported channels before binding. Load the final registered [GameAsset](../../../../../Books/packages/GameAsset.md) copy in the game.

## Drive motion in Dart

Use the [walk, run and aim example](../../../../../Books/packages/GameAnimation3D.md#blend-glb-and-procedural-motion) for graph setup and the [motion contracts](../../../../../Books/packages/GameAnimation3D.md#motion-contracts) for blending, markers and IK.

- **Load and bind.** After loading an actor in `SceneHost.prepareScene`, bind its clips and extra joints before playback. Give each controlled node one writer. Keep an independent rig, graph and mutable pose buffers for each actor.
- **Step once.** In `onTick`, update the simulation, publish velocity and action state, then call `rig.apply(graph.advance(dt))` once per simulation step with seconds. All cameras and stereo views share the result. Use simulation velocity for gait. At high display rates two rendered frames may share the same simulation position.
- **Blend deliberately.** Match stride distance and cycle time to movement speed. Align support phases before using `syncPhase`. Apply transitions when their conditions change. Calling `play` every tick restarts the timeline. List every locally driven joint in a mask and choose a stable reference for additive offsets.
- **Apply constraints last.** For two-bone IK use a directly connected chain with unit scale on the upper and lower joints. Express the target and bend pole in the upper joint's parent space. Fade weight at contact and release. Check straight, folded and unreachable positions for a bend reversal or pop.
- **Keep rules in the simulation.** Use markers for presentation cues. Filter callbacks from inactive layers as needed. A layer at zero weight can still emit markers. Keep damage, collision, movement and network state independent of sampling frequency.
- **Pause and replace.** Stop advancing game time on pause. Release old callbacks and actor references on scene replacement. If retaining nodes, restore the bind pose with `rig.reset()` and recreate the graph for fresh clocks. Copy a returned pose before retaining it for comparison.

## Verify motion in play

Use the [planned motion checks](../../../../../Skills/plan-game/references/acceptance.md#3d-motion-checks) and [visual standards](../../../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria). Capture the current build through its gameplay camera, using the same input sequence and viewpoint after each fix. Inspect consecutive frames around fast transitions. Include enough of the approach and recovery to see where a defect begins.

| Symptom | Inspect and retest |
| --- | --- |
| A planted foot slides or a gait flickers | Compare foot position relative to the supporting surface, stride length, clip phase and simulation speed across acceleration, turns and stops. |
| A hand jumps when an attack interrupts aiming | Interrupt at maximum extension. Inspect the outgoing pose, mask, socket offset, IK space and competing node writes. Repeat on the other side. |
| A second actor mimics the first or a restart repeats a cue | Drive actors with different inputs. Check shared mutable state, retained callbacks and marker counts across pause, restart and scene replacement. |
| Motion stutters at a distance or a hit arrives late | Compare [full and reduced sampling](../../../../../Skills/implement-game/references/acceptance.md#distant-actor-sampling) through approach and retreat. Check marker timing and simulation outcomes against the same trace. |

Measure performance under the [project benchmark and shipping conditions](../../../../../Books/QualityStandards.md#browser-performance-comparisons-and-sustained-runs). Keep contact-critical motion at full rate. Preserve recordings, frame sequences and timing evidence under the relevant acceptance IDs.

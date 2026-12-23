# 3D animation for SakuraGame

Use this guide for characters, creatures, vehicles and moving props in Flutter Web games. Start with the action through the gameplay camera. Define the pose that signals intent, the instant of contact and the recovery the player can act on. Check the silhouette from behind as well as from the front when the camera follows the actor.

## Choose the motion source

Use the [package selection rules](../../../../../Skills/plan-game/references/plugins.md#package-selection) and [engine animation paths](../../../../../Books/packages/engine3d.md#choose-an-animation-path) for each moving object. A simple transform or one looping clip can use the engine directly without an animation graph. For blended or articulated work covered by the selection rules, the application adds `GameAnimation3D`, which depends on `engine3d`.

| Example | What to specify |
| --- | --- |
| Hinged lid | Local pivot, travel limits, easing and clearance. Apply a direct node transform. |
| A single looping flag clip | Clip name, cycle length and seam. Use the engine's `AnimationPlayer`. |
| A runner aiming during a gait change | Contact phases and interruption priority. Use a graph to blend the gait and mask the aiming layer. |
| A creature with linked limbs | Use [procedural motion](game-procedural-animation.md) to design local axes, phases and support. Bind the driven joints in the graph. |

Record the decisions in the [animated model brief](../../../../../Skills/plan-game/references/3d-model-planning.md#animated-models).

## Prepare the model and clips

Select the steps that match the asset. A rigid part needs a pivot and travel check. For a deforming character also assess the skeleton, skin and attachments.

1. **Choose representative poses.** Prioritize actors, gear and landmarks by screen size, interaction and reuse. Follow the [3D art rules](../../../../../Skills/plan-game/references/art-references.md#3d-games) for sources and method. If a humanoid needs a rigging reference, use a full-body front view in a symmetric neutral A or T pose with hands empty and limbs separated. Keep a separate action reference for balance, weight transfer and reach.
2. **Build the hierarchy.** Give the simulation an unbound parent for world placement and facing. Name the driven joints and sockets uniquely. Record local axes, bind pose, scale and which node carries root motion. Prefer in-place locomotion when the simulation handles travel. For authored displacement, account for it exactly once. Check the skin at maximum flexion and extension, including clothing and armor.
3. **Fit attachments.** Parent held gear to a hand socket with a local grip offset. Test the grip during turns, recoil and interruption. For a two-handed prop, choose a driving hand and use the other hand as a follower. Check surface detail, light response and silhouette alongside the character in the target camera.
4. **Prepare each action.** Use compatible full-body motion for weight shifts, attacks, reactions and falls. Retarget incompatible skeletons before export. Match support phases across gaits and mark contact, release and recovery. Specify loop seams, whether a one-shot holds its end pose, and how the next action takes over. When using IK, keep contact corrections within the chain's reach.
5. **Check the actual export.** Apply the [animated GLB checks](../../../../../Skills/implement-game/references/assets.md#animated-glb-checks) to the selected path. Inspect the first, contact and final poses on the packaged model.

## Drive motion in Dart

For direct engine playback update only the intended transform or clip. Keep world placement and action outcomes in the simulation. Sample movement from simulation velocity so repeated display frames between ticks do not toggle the gait.

### Actors using GameAnimation3D

Use the [walk, run and aim example](../../../../../Books/packages/GameAnimation3D.md#blend-glb-and-procedural-motion) and [motion contracts](../../../../../Books/packages/GameAnimation3D.md#motion-contracts) for API details. Apply these steps only to actors driven by a graph.

- Bind each actor after loading, before playback. Give each joint one writer. Give each actor its own graph and each layer its own player.
- Call `rig.apply(graph.advance(dt))` once per simulation step with `dt` in seconds. Apply the output before drawing. Share the result across cameras and stereo views.
- Match stride to speed and align support phases before synchronizing transitions. Avoid restarting a clip on every tick. Check which local joints each layer changes.
- For two-bone IK, use a directly connected chain with unit scale on the first two joints. Apply IK after blending. Convert target and pole into the upper joint's parent space. Fade corrections at contact and release. Inspect folded and unreachable poses for bend reversals.
- Use markers for presentation. Filter cues from inactive layers. Preserve hit timing when sampling slows down. On restart discard old callbacks and clocks and restore any retained nodes before rebinding.

## Contact and secondary motion

Choose the smallest set of corrections visible from gameplay. Use [the solver interfaces](../../../../../Books/packages/GameAnimation3D.md#constraints-and-dynamics) and record [rig choices](../../../../../Skills/plan-game/references/3d-model-planning.md#animated-models). Inspect the animated pose first. Add one correction at a time and compare the same frames with its weight at zero and one.

1. **Retargeting.** Match named joints and facing in the bind poses. Check shoulder, hip and wrist axes on both rigs. Transfer rotation changes while retaining target proportions. Adjust travel scale only if the clip owns translation. Bake complex twist redistribution, morphs and incompatible topology in the source tool.
2. **Contact.** Mark heel strike, support, toe-off and swing. Use Foot IK with one ground query per planted leg, an ankle-to-sole offset and a knee pole. Pin horizontal contact during support, fade the correction before swing and release on a miss or excessive slope. Check uphill and downhill in both directions. Give moving platforms their own contact frame. Use a separate hand target for the off-hand grip.
3. **Gaze and reach.** Set local forward and limit the angle for eyes, neck or turret. Distribute gaze across joints in parent-first order. Use analytic two-bone IK for ordinary elbows and knees. Use FABRIK for long chains or CCD for iterative joint rotations. Limit individual deviations and keep the pole clear of the reach axis. For simultaneous hand and foot goals use one full-body solve with shared spine and pelvis, support weights and bounded root motion. Inspect conflicting targets and handoff to locomotion.
4. **Secondary motion.** Keep attachment roots stable. Simulate trailing hair, ears, chains, skirt strips or cape edges with [spring chains and collision proxies](game-procedural-animation.md#dynamic-bones-and-ragdolls). Match the number of links to the silhouette. Keep adjoining strips close through skin weights. Use a separate cloth solver if the material requires continuous folds or self-contact.
5. **Knockdown.** Capture the current blended pose, apply a hit impulse, then let a ragdoll drive that branch. Keep gameplay state and authoritative collision in the simulation. Match facing and root placement before fading into the appropriate recovery clip. Reset history on teleport, respawn or rig replacement. Test a second hit during recovery.

## Verify motion in play

Use the [planned motion checks](../../../../../Skills/plan-game/references/acceptance.md#3d-motion-checks) and [visual standards](../../../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria). Capture the current build through its gameplay camera, using the same input sequence and viewpoint after each fix. Inspect consecutive frames around fast transitions. Include enough of the approach and recovery to see where a defect begins.

| Symptom | Inspect and retest |
| --- | --- |
| A planted foot slides or a gait flickers | Compare foot position relative to the supporting surface, stride length, clip phase and simulation speed across acceleration, turns and stops. |
| A hand jumps when an attack interrupts aiming | Interrupt at maximum extension. Inspect the outgoing pose, mask, socket offset, IK space and competing node writes. Repeat on the other side. |
| A second actor mimics the first or a restart repeats a cue | Drive actors with different inputs. Check shared mutable state, retained callbacks and marker counts across pause, restart and scene replacement. |
| Motion stutters at a distance or a hit arrives late | Compare [full and reduced sampling](../../../../../Skills/implement-game/references/acceptance.md#distant-actor-sampling) through approach and retreat. Check marker timing and simulation outcomes against the same trace. |

Measure performance under the [project benchmark and shipping conditions](../../../../../Books/QualityStandards.md#browser-performance-comparisons-and-sustained-runs). Keep contact-critical motion at full rate. Preserve recordings, frame sequences and timing evidence under the relevant acceptance IDs.

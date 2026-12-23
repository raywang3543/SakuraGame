# Plan 3D model production

Use this companion to the [3D art requirements](art-references.md#3d-games) when defining a new model, changing a reused asset or planning a family of environment pieces. Start with the [production sequence](../../../Templates/style/docs/game/references/game-3d-modeling.md). Keep decisions in the existing plans and use the existing asset and check IDs.

## 1. Select the work by risk

| Planning question | Guide and decision to carry into the plan |
| --- | --- |
| Which parts move or fit together? | [Hard surfaces](../../../Templates/style/docs/game/references/game-3d-hard-surface.md) covers mid-poly proportions, seams, assembly, axes and the movement envelope |
| Which shapes must deform? | [Organic forms](../../../Templates/style/docs/game/references/game-3d-organic-modeling.md) covers landmarks, clothing, equipment and stress poses |
| Which joints or clips drive the action? | [Animated models](#animated-models) covers the rig, animation sources, joint ownership and export checks |
| Which parts repeat or meet terrain? | [Environment kits](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md) covers module dimensions, connections, ground contact and a representative traversal |
| How is the runtime surface built? | [Topology and UVs](../../../Templates/style/docs/game/references/game-3d-topology-uv.md) covers mesh derivation, deformation, texture coverage and shared regions |
| Which details can transfer from a source mesh? | [Baking](../../../Templates/style/docs/game/references/game-3d-baking.md) covers projection pairs, moving occluders and seam tests |
| How will surfaces and states read? | [Materials](../../../Templates/style/docs/game/references/game-3d-materials.md) covers visual hierarchy, map meanings, wear and lighting variants |
| What proves the model works? | [Model review](../../../Templates/style/docs/game/references/game-3d-model-review.md) maps production checks to evidence, failure causes and retests |

Use multiple guides for mixed assets. A mounted rider needs deformation tests, a saddle fit check and a combined clearance test under low branches. For a simple faceted prop, specify direct geometry and color regions. For an existing model, identify which features survive unchanged and what the new camera or action exposes.

## 2. Write a production brief per target

In the [art plan](plan-contract.md#art-planmd), put shared decisions once per family and identify exceptions by filename. Use the following questions to complete **Priority and specifications** and any supporting notes.

- **Purpose and views.** Which feature and scenes use the model? Which view is closest, which is most frequent and how many copies can appear? Which outline, opening or cue must remain legible?
- **Evidence and scale.** Cite the [registered references](art-references.md#documentation-and-citations), scale anchor, units, dimensions and landmark ratios. Identify inferred surfaces. Include newly exposed interiors, backs and undersides.
- **Method and sequence.** State reuse, conversion or creation. For detailed rigid assets plan blockout, proportion correction, mid-poly master, part separation, assembly test, high and runtime meshes, UVs, selective baking and material checks. Explain any combined or omitted stages by visible need.
- **Structure and motion.** Identify fixed, detachable, deforming and shared parts. Give pivots, axes, attachments, travel limits, contact surfaces, allowed transitions and the pose most likely to fail.
- **Surface and cost.** Allocate detail to geometry, projected relief, shared texture or material response. Describe appearance variants. Derive mesh, texture, material and motion budgets from the target device, screen coverage and peak scene population. Specify where the team will measure them.
- **Review.** Identify the risky feature to prove before detailing, the evidence to collect and which downstream checks to repeat after a change.

Use one row per final target file under the [asset contract](plan-contract.md#supplementary-plan-completeness). Keep the same relative filenames and state coverage in the table and `asset-scope.art`. Describe blockouts, editable masters, separated studies, temporary masks and review views in production notes. Only final art exports belong in the asset list. Put scene layout, terrain, lighting and sight lines under [environment requirements](art-references.md#3d-environment-requirements).

### Animated models

Use the [3D animation guide](../../../Templates/style/docs/game/references/game-3d-animation.md) and [plugin rules](plugins.md#package-selection). For a simple transform record its pivot, axis, travel and timing. For a single loop identify the clip and loop seam. For articulated or blended motion record the following where applicable, using the existing feature and asset IDs.

- **In `art-plan.md`**, name the GLB, rig and bind pose. Sketch the parent chain with exact, unique joint and socket names, local axes, scale, grip offsets and the node reserved for world motion. Identify shared skeletons and any retargeting needed before export. List source clips and procedural channels by action, duration, loop or end pose, foot or hand contact phases, layer masks and additive reference poses. For IK specify upper, lower and tip joints, target, pole, coordinate space and reachable range.
- **In `plugin-plan.md`**, record the selected runtime packages and their roles. **In `development-plan.md`**, map inputs and simulation states to clips, blend parameters, transition times, interruption priorities and marker handling. Identify who writes each joint, how placement and root motion interact, and when visual sampling may slow down. Include [export checks](../../implement-game/references/assets.md#animated-glb-checks) and [in-game motion tests](acceptance.md#3d-motion-checks).

For each actor choose [contact and secondary motion](../../../Templates/style/docs/game/references/game-3d-animation.md#contact-and-secondary-motion) by the visible problem. Record the following where used.

| Feature | Art plan | Development and acceptance |
| --- | --- | --- |
| Retargeting | Map source to target joints, compare rest axes and proportions | Specify root travel scale, unsupported channels and a reference pose comparison |
| Foot and hand IK | Support points, sole offsets, bend poles, grip sockets and contact windows | Name the ground provider, slope limit, lock and release rules, maximum slip and response to a missed sample |
| Look At, FABRIK, CCD and full-body IK | Identify forward axes, joint chains, effectors and permitted angles | Specify target spaces, competing weights, root travel limit, reach tolerance and iteration budget |
| Spring Bone / Dynamic Bone | Mark fixed roots, driven links and body colliders for hair, hems, capes, tails or accessories | Specify stiffness, damping, gravity, radius, angular limits, reset conditions and acceptable settling time |
| Ragdoll | Mark physical branch, joint masses, swing limits and body extent | Define impulse, ground and obstacles, recovery blend, interruption and ownership of gameplay collision |

For example, a runner who can aim while moving needs matching left and right support phases across walk and run. Name the joints affected by aiming, identify the hand socket and define what happens if a hit interrupts the raise. Check that the planted foot stays in place and the grip survives the interruption.

## 3. Worked example for an interactive chest

The following identifiers, dimensions and limits illustrate one design. Replace them with approved values and registered references for the actual game.

| Filename | Asset | Purpose and feature | Format | Priority and specifications | References |
| --- | --- | --- | --- | --- | --- |
| chest.glb | Hinged chest | F-04 Open and inspect loot | GLB | High priority, create one shared model. Locked, releasing, opening, open, closing and relocking. Dark painted body, bright moving catch, visible lined lid. Use the chest notes below | ART-REF-01, ART-REF-02 |

**Chest notes.** The body and lid together measure 0.8 m wide, 0.5 m deep and 0.5 m high when closed. The lid occupies the upper quarter of the height. The player approaches from the front. Compare the latch silhouette at 3 m and inspect the interior at 1 m. Plan for six visible chests with one active.

Block the hand space and rear clearance. Refine the lip and lid thickness on the mid-poly master. Separate the stationary body, front latch and lid. Swing the latch tongue away from the body catch around its upper pin. Once clear, rotate the lid from 0° to 105° around the rear hinge pin parallel to the width. Check the rear lip throughout travel before beveling. Seat the lid before engaging the catch on return.

Keep the grip opening in geometry, project the shallow emblem onto the lid and exclude the moving lid from the rim's baked occlusion. Share the guard finish and reserve unique texture space for the emblem. Recheck the sweep on the simplified mesh before baking.

## 4. Hand off checks

Map the interaction to the [development plan](plan-contract.md#development-planmd) and the [existing acceptance structure](acceptance.md#mandatory-acceptance-and-state-tests). Keep model checkpoints in production notes. Link relevant gameplay checks and expand the required in-game visual and performance checks for the actual device and scenes.

| Check / feature | Prerequisites | Actions | Pass criteria | Planned evidence |
| --- | --- | --- | --- | --- |
| AC-02 / F-04 | Locked chest in the courtyard, front and rear camera views reachable | Approach from the front, release, open, inspect, close and relock. Repeat with the camera behind the chest | Latch clears before travel, lid reaches 105° without clipping, interior is visible from the front when open and the catch engages after closure | Matched front and rear sequences through release, closest approach, full opening and closure |
| In-game visuals / F-04 | Six visible chests, one active, courtyard sun and shade | Compare 3 m approach and 1 m inspection in both lighting conditions | Active catch and grip remain distinct, no permanent lid shadow on open rim, liners and guards match the approved finish | Current-build views for both distances and light conditions, plus the opening sequence |

These rows illustrate a single feature. Carry the full [required quality checks](acceptance.md#required-quality-checks) into the plan. Keep planned observations pending until verified in the applicable build.

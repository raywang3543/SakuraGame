# 3D model review and rework

Use these checkpoints during production. The labels identify model stages only. Formal scene scoring and independent game acceptance follow the [game quality standards](../../../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria).

## Set up comparable observations

Identify the model, revision, reference, intended camera, distance, pose and lighting. Keep those conditions stable across comparisons. Use orthographic views for measurement, an oblique view for depth, a silhouette for recognition and a moving highlight for surface continuity. Inspect actual play size before relying on close detail.

Choose the applicable rows for the [production route](game-3d-modeling.md). A directly modeled prop may combine G2 and G3 and omit high-to-low projection. State why a check is inapplicable and how the visible result will be assessed. Missing evidence for an applicable check leaves it unverified.

## Production checkpoints

| Stage | Evidence to compare | Advance when | Return for repair if |
| --- | --- | --- | --- |
| G1 Reference and design | Scale anchor, reference views, part tree and inferred surfaces | Key dimensions, exposed states and constraints agree | Views conflict or a required state has no design |
| G2 Blockout | Front, side and gameplay silhouettes with player scale | Major masses, access and negative space work at play size | Outline merges, scale drifts or interaction is out of reach |
| G3 Mid-poly | Matched neutral views, cross sections and proportion notes | Secondary shapes, thickness and interfaces remain consistent | A panel floats, a grip is too small or the rear view is unresolved |
| G4 Parts and assembly | Separated view, assembled view and complete movement or pose sequence | Attachments stay seated, movement clears and new surfaces are finished | Joints detach, layers clip or a hidden hole appears |
| G5 High-poly | Directional highlight sweep and close inspection of critical details | Curves flow, edge widths are intentional and details survive the planned footprint | Pinches, dents or detail noise obscure the design |
| G6 Runtime mesh | Silhouette overlay, wireframe, extreme poses and cost measurements | Outline, deformation, control and resource targets hold | Openings close, joints collapse or repeated cost exceeds budget |
| G7 UV and shading | Grid, island layout, overlap policy and final triangulated shading | Density and grain are intentional, splits are supported and padding survives reduction | Stretch, accidental overlap or unstable shading remains |
| G8 Bake and material | Isolated maps, moving light and finished model across states | Projection, seams, material response and state cues are clean | A phantom shadow, inverted detail, bleeding or incorrect finish survives |

## Test in context

1. Place the current runtime model next to the subjects that compete with it. Check the main sight line, closest legal view and farthest interaction distance. Compare silhouette, scale, contact, material hierarchy and occlusion under actual lighting.
2. Trigger the complete action. For animated models follow [motion review](game-3d-animation.md#verify-motion-in-play) and compare the packaged pose with the approved assembly at maximum compression or closest clearance. Check the reverse path where supported.
3. Exercise the densest intended view, repeated instances and detail transitions. Compare frame cost, memory, visible changes and load behavior against the project plan. Repeat the same route after optimization.
4. Record current-build views and observed defects by scene. Use the [review rubric](review-rubric.md) alongside the project criteria. An isolated turntable cannot demonstrate scene readability, interaction or performance.

## Trace defects to the earliest responsible stage

| Observation | Isolate the cause | Repair and retest |
| --- | --- | --- |
| Moving part clips midway | Compare the [swept clearance](game-3d-hard-surface.md#3-prove-the-assembly) on master and runtime geometry | Check G3–G4 if both fail, G6 if only the simplified mesh fails, or the exported parent and pivot if the defect appears only during playback |
| Plate clips during a raised-arm pose | Use the [isolated pose diagnosis](game-3d-organic-modeling.md#5-diagnose-a-failed-pose) | Repeat the affected reach, opposite side and equipment change in play |
| Light leaks between wall pieces at distance | Compare the [kit boundary](game-3d-environment-modeling.md) before and after the detail switch | Restore compatible borders and inspect a repeated corner in motion |
| Lid reads as dented only under a moving light | Remove the normal contribution and inspect the triangulated mesh | Check [shading inputs](game-3d-topology-uv.md), then [projection](game-3d-baking.md). Recheck the repaired pair in play |
| Lock state disappears in a bright scene | Compare silhouette, base color and full response with emission reduced | Adjust the [material hierarchy](game-3d-materials.md) or enlarge the geometric cue. Recheck both lighting extremes |

After a change, repeat the failed check and every dependent check. A revised hinge axis needs a fresh motion test. A changed rim profile also affects the high source, receiver, UVs and projected details. A finish-only edit usually needs material and in-context checks.

## Record a finding

Keep the model and revision, stage, view or time, expected behavior, observation, evidence, responsible part and retest result together. Preserve the evidence according to the project's handoff rules.

**Illustrative finding.** G4, rear three-quarter view. A hinged lid clears at 0° and 105° but passes through the rim near 45°. A section through the master confirms the overlap. After adjusting the hinge offset, compare the same three views and the continuous sweep. Check the closed seam again before closing the finding.

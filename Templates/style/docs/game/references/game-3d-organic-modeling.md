# Organic modeling for characters and creatures

Follow the [common modeling stages](game-3d-modeling.md) while testing the body in motion early. A character can match an illustration in a neutral pose and lose its identity when crouching, turning or carrying equipment.

## 1. Establish masses and landmarks

Read the intended gait, reach, expression and weight from the design. Mark the ground plane, support points and joint centers. Compare the reference pose with a neutral construction pose. Keep a separate action study for balance and foreshortening.

- For a humanoid, block the skull, rib cage and pelvis first. Connect them through the spine. Place the shoulder girdle, elbows, wrists, knees and ankles. Compare head units, shoulder span, limb lengths and hand size to the chosen design.
- For a quadruped, establish the spine arc, chest depth, pelvis, shoulder travel and the sequence of load-bearing joints down to each paw or hoof. Check stance from above as well as from the side.
- For a stylized creature, record the exaggerated ratios that make it recognizable. Preserve the characteristic negative spaces between horns, wings, limbs and trunk at play size.

Check a silhouette at rest and at the widest reach. A heavy torso needs plausible support in a planted pose. During a run, evaluate the changing support and flight phases over time.

## 2. Refine anatomy before surface detail

Build secondary forms around bone landmarks, joint capsules, muscle groups and soft tissue. Compare cross sections through the upper arm, elbow and forearm or the equivalent limb. Blend where masses flow together. Preserve sharper plane changes at bony landmarks. Study compression on the inside of a bend and stretch across the outside.

For faces, establish cranial volume, jaw hinge, eye sockets and muzzle or mouth plane. Seat eyelids against the eyes. Test closure, jaw opening and the largest intended expression before sculpting pores. Check profile and three-quarter views for flattened depth.

Use symmetry to resolve shared proportions, then add designed asymmetry. Keep rest alignment and any mirrored motion requirements intact. Review the mid-poly forms in a relaxed pose, a compressed pose and the character's signature action.

## 3. Separate layers by how they move

| Layer | Model decisions | Stress test |
| --- | --- | --- |
| Body | Preserve continuous deformation over visible joints. Keep underlying skin wherever outfits can expose it | Twist the torso and lift both arms |
| Cloth | Establish thickness, anchors, tension lines and gravity folds before small wrinkles | Crouch, sit and extend the stride. Inspect the hem and armpits |
| Rigid armor | Separate plates at articulation. Identify sliding overlaps and hard attachments | Raise the arm and rotate the shoulder under the plate |
| Hair, fur and feathers | Shape large clumps first, then secondary locks. Keep attachment roots covered and tips readable | Turn against light and dark backgrounds and inspect overlaps |
| Equipment | Set grip, support, stowed position and independent motion | Switch equipment during movement and check the newly visible surfaces |

Remove covered faces only after checking every outfit, damage state and extreme pose that can expose them. For mixed assets, develop the rigid plates with the [hard-surface guide](game-3d-hard-surface.md).

## 4. Sculpt and build the deformation mesh

Refine large planes, then anatomical transitions, sustained creases and localized surface relief. Keep pose-dependent folds out of permanent relief when they would read incorrectly in another pose. Reserve fine skin grain and fabric weave for [materials](game-3d-materials.md) at a scale the camera resolves.

Choose edge flow from the intended motion. Wrap the lips and eyelids around their openings, carry shoulder flow onto the torso and provide enough length across elbows and knees for both compression and extension. Place changes in loop count away from the most compressed crease. Use a provisional deformation test before committing to [UVs and projection](game-3d-topology-uv.md).

## 5. Diagnose a failed pose

For a shoulder plate that cuts into the neck during an overhead reach, inspect the bare arm first. If the shoulder collapses, check joint placement, deformation weights and available loops. If the body holds, test the plate alone and revise its pivot, overlap or profile. Then restore the collar and hair. Check the full transition and return, including the opposite side.

Hand off landmark proportions, rest pose, detachable layers, attachment points and stress poses to [animation preparation](game-3d-animation.md#prepare-the-model-and-clips). Include face closure where relevant, ground contacts in locomotion and the grips used in play. If a pose fails only during blending, inspect the motion layers before changing geometry. Repeat the affected [model checks](game-3d-model-review.md) after a repair.

# Hard-surface modeling and assembly

Use with the [modeling sequence](game-3d-modeling.md) for vehicles, machines, armor, weapons and interactive props. Start with the function that has the least clearance. For a chest, prove that the lid can swing past the rim before detailing its reinforcement plates.

## 1. Establish the structure

1. Fix a reference plane, centerline and bearing surfaces. For a vehicle establish wheel contact, axle positions and steering clearance. For a held prop establish the grip, hand span and line of sight.
2. Block the outer envelope and the space that must remain empty. Check the footprint, taper and side profile. Check the front under the gameplay camera for cues such as a latch.
3. Refine the middle-scale forms. Draw cross sections through an opening, a panel seam and a joint. Give visible edges thickness. Decide where one shell overlaps another and which face carries each attachment.
4. Set a consistent shape language. Compare broad corner cuts, panel edge radii, narrow seams and fastener spacing on one representative section before repeating it.

## 2. Turn the mid-poly master into parts

Divide at actual breaks in construction, movement, interchangeability or manufacturing shape. Preserve continuous curvature across uninterrupted bodywork. A change of surface finish can share one continuous mesh. Give repeated parts a common source and distinguish left and right parts when handedness matters.

| Chest part | Construction and motion | Detail source and runtime treatment |
| --- | --- | --- |
| Body and rim | Stationary shell with inner wall, bottom and lip | Keep the opening and rim profile. Project shallow stamping |
| Lid | Separate shell with visible inner panel, attached to rotating leaves | Keep thickness, outer arc and inner face at all opening angles |
| Hinge | Coaxial knuckles around a pin with clearance between leaves | Retain visible barrels. Attach each leaf to the correct moving group |
| Latch | Catch on body, moving tongue clears catch before opening | Keep the projecting tongue and its pivot. Bake a shallow maker's mark |
| Guards and screws | Fixed to their supporting surface | Share guard geometry where practical. Bake flush heads if their outline never separates |

Place local origins at rotation centers or sliding references. Record which part carries each child. Check that a hinge inherits the supporting motion exactly once. A handle mounted on the lid travels with the lid and may also swing about its own axis.

## 3. Prove the assembly

- **Exploded view.** Separate along meaningful assembly directions. Identify duplicate shells, missing backs, unsupported pieces and mismatched mating faces. Keep a record of the assembled positions.
- **Closed.** Inspect panel depth, seating, seam consistency and latch engagement. Distinguish intended contact or insertion from accidental overlap and coincident faces.
- **Release and travel.** Move the latch clear, then sweep the lid. Watch the rear lower corner relative to the rim throughout the arc. A corner can cross the rim halfway even when both endpoints clear. Inspect the closest approach in section.
- **Open and return.** Inspect stops, visible interior, hand clearance and any cable length. Reverse the action, including interrupted or repeated interactions. Check that the lid seats before the latch engages.

If the rear corner strikes the rim, reassess axis placement, edge profile and available clearance together. Repeat the full sweep after a change. Retain the fitted master before making dense surfaces.

## 4. Develop the high-poly source

Choose construction per surface. A single part can combine several methods.

| Method | Useful for | Control and failure check |
| --- | --- | --- |
| Subdivision with support loops | Continuous shells and compound curves | Set the broad curvature first. Move support loops closer for tighter turns. Check that dense intersections or poles do not pinch highlights |
| Boolean cuts | Vents, recesses and intersecting volumes | Leave space for edge rounding. Inspect sliver faces, near-tangent cuts and warping on curved hosts |
| Bevels | Edge highlights and material thickness | Vary width with material, scale and wear. Check corners for overlap and the thinnest remaining wall |
| Floating relief | Small stamps or fasteners projected onto a solid surface | Keep relief within the receiver's projection range. Use actual geometry for exposed profiles, through-holes and moving pieces |
| Sculpted damage | Dents, chipped corners and welds | Follow impact direction and material response. Revise the runtime outline if damage changes the silhouette |

Review with plain shading and a long moving reflection. Check flat areas for waviness, cylinder ends for faceting and fillets for sudden width changes. Correct broad curvature before adding panel lines. Group small details around functional features and retain quiet surfaces around the focal point.

## 5. Derive the runtime model

Return to the fitted master. Remove support edges that only shape the high surface. Reduce radial segments against the nearest oblique view. Retain open gaps, silhouette bevels, visible backs and all necessary pivots. Combine fixed parts only where visibility and control permit. Repeat the sweep with the runtime geometry and interaction boundaries.

Pass the controlled parts, local transforms and swept clearances to [motion preparation](game-3d-animation.md#prepare-the-model-and-clips). A rigid pivot can use a simple transform. Follow [topology and UV preparation](game-3d-topology-uv.md) for the runtime mesh and [baking](game-3d-baking.md) for selected relief. Verify the exported pivots through the same travel.

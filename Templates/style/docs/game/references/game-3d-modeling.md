# 3D model production

Use this guide to take a design from reference to a playable model. Start with the [planning guide](../../../../../Skills/plan-game/references/3d-model-planning.md) for the asset brief. Use the [model review guide](game-3d-model-review.md) to decide when work can advance and what to repeat after a change.

## Choose a route

Choose by the closest permitted view, the hardest action and the number visible together. Different parts of a single asset can follow different routes.

| Asset and risk | Production route | First proof |
| --- | --- | --- |
| Close mechanical prop with moving parts | [Hard surface](game-3d-hard-surface.md) → fitted mid-poly master → detail and runtime branches → selective baking | Entire motion clears adjacent parts |
| Deforming hero or creature | [Organic modeling](game-3d-organic-modeling.md) → posed masses → anatomy and layers → sculpt and deformation mesh | Landmarks and contact survive extreme poses |
| Building, terrain or vegetation family | [Environment modeling](game-3d-environment-modeling.md) → traversal blockout → representative kit → repeated assembly | A playable corner, slope or cluster works in context |
| Faceted prop with broad color regions | Blockout → refine the final mesh directly → intentional shading and color regions | Outline and face breaks read at play size |
| Existing model or variant | Inspect scale, visible surfaces, mesh, material and motion against the brief → repair from the earliest failed check | The most demanding view and action match the new use |

A sculpt, separate high mesh and unique projection bake each need a visible purpose. For direct modeling, combine stages that resolve the same risk. Record which check proves the result. A reused prop that now opens needs a fresh interior and hinge assessment.

## 1. Read the design and map the parts

Gather evidence for shape, size, construction, use and finish. Pick one trusted dimension or contact point to establish scale. Mark the horizon, foreshortening and lens differences before comparing views. A perspective drawing can exaggerate the near end. Reconcile conflicting views against the fixed dimensions and intended camera.

Sketch a **logical part tree**. Mark the load-bearing body, moving or interchangeable pieces, repeated units and surface decoration. Describe hidden areas as observed, inferred or never exposed. Include the underside if the object can tumble. Identify the open state before closing the shell.

For a hinged chest, the body carries the rim and fixed hinge leaves. The lid carries its lining and rotating leaves. The latch releases before the lid moves. Opening exposes the inner walls, rear edge and underside of the lid. These decisions precede any detailed mesh separation.

## 2. Blockout (白模) and primary proportion

1. Establish ground, facing, centerline and interaction height. Place a scale reference such as the character's hand or full body.
2. Represent the largest masses with simple volumes. Reserve empty space for the grip, openings, joints and movement. Mark the broad cut between body and lid.
3. Compare front, side, top and three-quarter views. Check the black silhouette, then inspect a neutral shaded view for volume. Match the intended camera before changing the shape to fit a perspective drawing.
4. Place the blockout among neighboring objects. Try the minimum and maximum camera distances and a rough motion. Correct scale, balance, occlusion and access while edits are cheap.

Advance when the object reads by outline, fits the world and leaves room for its action. Record a few ratios such as lid height to overall height and handle span to hand width. Keep them with the comparison views.

## 3. Mid-poly master (中模) and proportion refinement (定比例)

Here *mid-poly* means an editable structural model. Its purpose determines its density. A finished model designed for direct rendering may also be called mid-poly.

| Scale of form | Resolve now | Check |
| --- | --- | --- |
| Primary | Overall mass, center of gravity, tilt, major curves | Recognizable silhouette from front, rear and gameplay view |
| Secondary | Lip, frame, handle, recess, major panel steps and negative spaces | Correct local ratios, wall thickness, grip room and attachment |
| Tertiary | Reserve space for fasteners, narrow grooves and relief | Spacing supports the design and survives the nearest view |
| Micro | Identify grain, scuffs and fine surface response for later shading | Surface detail will stay subordinate to the larger forms |

Refine transitions, cross sections and thickness before dense edge work. Resolve missing backs, undersides and interfaces. Agree on a family of corner radii, seam widths and slopes. Revisit the primary masses after every significant secondary addition. If the outline has grown, correct the master before copying parts.

## 4. Part separation (拆件) and assembly (装配)

Separate physical pieces once their interfaces are understood. Rough moving blocks can be independent earlier. Keep a mapping between four decisions.

| Decision | Split where | Chest example |
| --- | --- | --- |
| Authoring | Construction, reuse, surface continuity or independent revision demands it | One corner guard repeated on the body |
| Motion | A part rotates, detaches, deforms or changes state independently | Lid and latch have different axes |
| Projection | Nearby high surfaces might project onto the wrong receiver | Isolate lid relief from the rim |
| Runtime | Movement, replacement, visibility or rendering cost requires separate control | Fixed guards can share the body while the lid remains controllable |

Refine each part in isolation, then compare both an exploded view and the assembled object. Check seats, clearances, pivots, joint limits and the full swept volume. Use the [hard-surface example](game-3d-hard-surface.md) for an assembly test. Preserve the editable master, part identities and common alignment through dependent work.

## 5. Detail and runtime branches

- **High-poly source (高模).** Refine curvature, bevels and construction details. Sculpt only the relief that will survive projection or affect the visible form. Inspect moving highlights over the untextured surface.
- **Runtime mesh (低模).** Derive a simpler copy of the master for rigid forms, retopologize around deformation for organic forms, or simplify irregular static surfaces and repair the silhouette. Compare against the approved detail source before fixing the mesh.
- **Shared changes.** Correct dimensions, interfaces and articulation in the master first. Propagate changes to both branches. Recheck alignment, exposed surfaces and projection pairs before reusing earlier work.

Finish [topology and UVs](game-3d-topology-uv.md), then [bake surface detail](game-3d-baking.md) where required. Check the [materials](game-3d-materials.md) under representative lighting and [review the model in play](game-3d-model-review.md). Preserve the camera, pose and scale for comparisons across stages.

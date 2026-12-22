# Baking high-poly detail onto a runtime mesh

Baking transfers surface information to the receiver's texture coordinates. Use it for relief and material masks visible at the target distance. Keep openings, moving gaps and silhouette changes in the mesh. A directly shaded model may need only selected masks or no projection.

## 1. Identify sources and receivers

Start with the [prepared runtime mesh](game-3d-topology-uv.md). Check common units, rest pose, transforms, triangulation and the active UV layout. Overlay the source and receiver. Correct broad shape differences before expanding the ray range.

Group by intended projection. One receiver can collect multiple high-detail elements. Match groups by stable identities or isolate pairs spatially with identical offsets for source, receiver and cage. Restore assembled positions for contact checks. Use the [chest parts](game-3d-hard-surface.md#2-turn-the-mid-poly-master-into-parts) below to separate projection from physical assembly.

| Receiver | Intended source | Exclude or evaluate separately |
| --- | --- | --- |
| Chest body | Outer shell, relief and fixed flush fasteners | Lid, swinging latch and hidden back surfaces |
| Lid panel | Lid shell, inner lining and shallow stamped emblem | Body rim and stationary lock |
| Rotating hinge leaf | Matching leaf and its fasteners | Adjacent fixed leaf and pin if they have separate receivers |

Decide occlusion separately. Keep only stable contact shading on the receiver. Open moving parts, remove detachable gear and vary expressions to reveal false shadows.

## 2. Control projection

1. Start with short outward and inward distances around a representative bevel, thin wall and deep recess. Inspect misses, opposite-wall hits and accidental projections from neighboring parts.
2. Where direction needs control, use a cage, a corresponding envelope around the receiver. Maintain vertex correspondence when required. Enclose the intended relief without folds or self-intersections. Inspect the ray paths in section at concave corners.
3. Adjust local clearance and direction before increasing the range everywhere. For a circular stamp projected as an oval, inspect slanted rays, receiver curvature and UV distortion separately. Split an ambiguous group if one setting cannot cover both sides.
4. Run a small test bake to detect gross projection errors. Repeat critical details at final resolution with the intended filtering, padding and sampling. Inspect fine gaps and narrow bevels again.

For the relationship between discontinuous vertex normals, ray direction and edge seams, see the [projection seam explanation](https://experienceleague.adobe.com/en/docs/substance-3d/bakers/common-issues/seam-visible-on-every-face).

## 3. Decide which maps to keep

| Map | Use | Verification |
| --- | --- | --- |
| Tangent-space normal | Reproduce fine surface orientation in changing light | Roll a light across seams and mirrored areas. Confirm tangent basis and normal direction |
| Ambient occlusion | Describe stable local obstruction of ambient light | Open moving parts and remove detachable layers to reveal false shadows |
| Curvature | Guide selected edge or cavity treatments | Reject false ridges caused by seams or projection noise |
| Position and object or world normals | Place gradients and direction-dependent masks | Check the coordinate frame, orientation and extent |
| Thickness | Estimate local depth for suitable effects | Inspect thin shells, open boundaries and neighboring geometry |
| Region ID | Select material areas | Verify boundaries and coverage around narrow parts |

Keep intermediate masks in the [production workspace](../../../../../Skills/implement-game/references/assets.md#asset-directories) when the final surface incorporates their effect. Identify which maps the runtime material samples and record their [encoding and channels](game-3d-materials.md#2-build-the-surface-in-layers).

## 4. Diagnose before repainting

| Symptom | First isolation test | Corrective action |
| --- | --- | --- |
| Black patches or missing recess | Inspect receiver orientation and a single isolated pair | Correct inverted faces, range or cage coverage |
| Neighbor appears on a panel | Compare paired and assembled projection | Separate projection groups or shorten the local reach |
| Bright seam on an edge | Inspect the neutral mesh, ray paths and final tangent-space shading separately | Repair normals, cage continuity, split padding or tangent mismatch as indicated |
| Dents look raised | Move the light across a known convex feature | Reconcile normal orientation and linear data interpretation |
| Streaks only at distance | Compare full resolution with smaller mip levels | Extend border colors, adjust spacing or revise thin islands |
| Only the runtime view shows diagonal shading | Compare triangle diagonals and normals against the exact baked receiver | Restore matching mesh and tangents or rebake the affected regions |

After a source edit, repeat the affected projections and dependent masks. Changes to receiver UVs, triangulation, normals or tangent basis require revisiting the maps that rely on them. A color change alone can reuse valid geometry maps. Verify the repaired surface in [materials](game-3d-materials.md) and [model review](game-3d-model-review.md).

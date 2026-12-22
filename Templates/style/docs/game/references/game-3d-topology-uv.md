# Runtime topology and UV preparation

Start with the approved [forms and part map](game-3d-modeling.md). The deliverable is a runtime mesh that preserves the silhouette, behaves correctly in motion and gives every sampled surface the intended texture coverage.

## 1. Choose how to build the mesh

| Starting point | Method | Keep under close inspection |
| --- | --- | --- |
| Editable rigid master | Derive a copy, remove subdivision support loops, simplify arcs and merge fixed detail where useful | Profile, through-holes, grip space, pivot and fit |
| Sculpt or deforming body | Retopologize over the surface along stretching and compression paths | Mouth and eye closure, twisting limbs, cloth boundaries |
| Dense irregular surface | Simplify in stages, then repair boundaries, flat patches and thin features | Ridge lines, contact plane and exposed undercuts |
| Directly modeled final form | Preserve intentional planes and shading breaks | Facet rhythm from actual camera angles |

Compare high and runtime meshes in common coordinates. Overlay profile and cross sections from the closest view and a grazing angle. Preserve negative spaces and an edge that breaks the skyline. Move shallow inset relief into the bake if lighting alone can describe it. A normal map cannot reopen a filled handle.

## 2. Clean and test the topology

- Remove accidental duplicates, zero-area triangles, stray internal faces and unintended holes. Inspect non-manifold junctions and coincident surfaces. Verify face orientation, including the visible inside of shells. Preserve intentional open edges on sheet surfaces.
- Spend geometry where curvature or movement needs it. A long planar brace and a twisting elbow have different needs. Test the widest pose with provisional deformation before laying out UVs.
- Keep independent origins and attachments aligned. Compare contact, silhouette and crucial openings across levels of detail. Check the transition during movement.
- Measure triangles, actual render vertices, material sections and deformation cost together. UV and normal discontinuities can create additional render vertices. Inspect the densest planned arrangement.

## 3. Plan shading and seams together

Decide which boundaries should interrupt a highlight. Use smooth normals over continuous curvature and deliberate splits at sharp plane changes. For a conventional tangent-space normal bake, give a hard normal split its own UV boundary and padding so each side can store a distinct correction. A UV seam can retain smooth shading.

Place cuts along concealed, natural or low-distortion boundaries. A cylinder can open along the rear with separate caps. A visible continuous face may justify a larger island. Avoid cutting through a face, sign or hero graphic unless the alternative distortion is worse.

## 4. Allocate texture space

1. Choose unique islands for asymmetric paint, local damage, unique occlusion or readable markings. Reuse strips or tiled regions for repeating architecture. For mirrored or stacked regions, identify the representative surface to bake and verify symmetry, tangent handedness and directional details.
2. Set texel density from the nearest view. Divide the texel length of a surface span by its world length. A 0.5 m panel covering 256 texels along its width has 512 texels per meter in that direction. A matching 0.25 m panel needs 128 texels along the same direction. These are illustrative values.
3. Inspect a square grid in both directions. Correct stretched checks, inconsistent size across adjoining parts and skew around corners. Document intentional exceptions such as a close-up dial.
4. Pack with room for edge color extension, filtering, compression and the smallest mip levels used in play. Check reduced textures for neighboring colors. Preserve grain direction on brushed or woven surfaces.
5. If unique baked lighting needs another layout, verify non-overlap and margins independently of any tiled or mirrored material coordinates.

## 5. Freeze the bake inputs

Fix final triangle diagonals, UV set, smoothing, custom normals and tangent convention before the final projection. Inspect the shaded triangulated result at rest and in motion. Preserve those choices through runtime delivery. A changed diagonal can alter interpolation even when the outline is identical.

For the hinged chest, keep the latch face unique if it carries text. Shared guards can reuse an island when wear and occlusion match. Test rear hinge shading at full travel and inspect the inner lid at reduced resolution.

Hand off the mesh, material regions, overlap policy, projection groups and tangent convention to [baking](game-3d-baking.md). For a direct-shaded asset proceed to [materials](game-3d-materials.md). Revisit the affected UVs and bakes after changing geometry, shading splits or island layout.

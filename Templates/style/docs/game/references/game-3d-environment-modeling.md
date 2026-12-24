# Environment modeling and modular construction

Use the [modeling sequence](game-3d-modeling.md) at three scales. Establish traversable space, build a representative family, then compose and test the repeated set. Use [environment planning](../../../../../Skills/plan-game/references/art-references.md#3d-environment-requirements) for tool selection and [scene integration](../../../../../Skills/implement-game/references/assets.md#3d-scenes) for export, lighting and loading.

## 1. Validate the spatial blockout

Mark entrances, playable boundaries, critical sight lines, landmarks and camera paths. Establish a scale reference for each traversal mode, including mounted or vehicle travel where relevant. Block the terrain profile and the major occupied and empty volumes. Walk the route in both directions where supported. For a diorama or fixed view, check the exposed joins, occlusion and silhouette from each available view.

Check the narrowest passage, steepest required slope, lowest overhead clearance and the view behind the tallest obstacle. Allow space for camera movement, character attachments and interaction poses. Compare foreground framing, playable midground and distant silhouettes before adding surface detail.

### Choose how the unit repeats

Draw the main lines and filled areas on the blockout. Mark the start, direction, spacing and end of each run, the origin and axes of each field, and where they meet. Choose the repeat by the number of independent directions.

| Pattern | How to lay it out | Where to check the join |
| --- | --- | --- |
| Linear repeat (二方连续) | Step one bay along a horizontal or vertical axis for façades, railings, cornices or stacked floors. Match one pair of opposite ends. For separate lamps or trees, repeat the spacing. | Check several bays, a deliberate break such as a doorway, and both ends. |
| Path repeat | Carry the linear repeat around a curve. Space pieces by distance along the path and align them to its tangent. Use fitted bends or swept strips for continuous rails and curbs. | Check inside overlaps, outside gaps and the last span at a junction or loop closure. |
| Two-axis repeat (四方连续) | Fill a plane with floor slabs, paving, ceiling panels or roof tiles. Both pairs of opposite edges must match. Include the full stagger in the repeat unit for offset courses. | Check a 2×2 array, especially the four-way junction, then the perimeter, holes and transitions. |

Use the same directions for [repeating textures](game-textures.md#make-the-repeat-continuous) where appropriate. Test geometry and texture seams separately. A continuous pavement can carry a border that repeats along only one axis.

## 2. Prove a modular kit

### Set the grid and interfaces

Choose the grid from player scale, camera distance and required clearances. For example, an outdoor kit might use a 4 m bay, a 2 m half-bay and an 8 m span, with 4 × 4 m slabs. An interior might use a 2 m grid. Set a subdivision for opening edges, sills and column centers. Keep the grid stable. If it changes, update all mating parts and retest their assemblies.

Set floor height, wall thickness, connection planes, forward and up axes, and allowed rotations. Choose a consistent pivot such as the lower left corner of a wall or the base center of a post. Snap to the grid or compute equivalent coordinates from the origin and integer indices. Check rotated pieces against the same datum.

Match interface profiles and assign each shared face, lip or cap to one piece. Use dedicated inside and outside corners or a designed corner post. Remove duplicate coplanar faces to prevent flicker. A modeled reveal (for example 2–5 mm at real scale) needs backing and a lighting check. Keep sealed walls closed and collision continuous.

### Define interchangeable parts

| Family | Examples | Keep fixed when replacing a piece |
| --- | --- | --- |
| Structure | Solid wall, column, beam, slab | Span, bearing planes, floor level and edge profile |
| Openings | Door bay, window bay, blind window | Outer bay and frame anchors. Preserve clearances for the intended use. |
| Corners and ends | Inside and outside corners, end cap, slope transition | Turn angle, wall thickness and endpoints |
| Surface details and variants | Trim, awning, sign, pipe, weathering or damage | Attachment points, texture scale and clearance envelope |

Name parts by type, dimension with a declared unit and variant, for example `SM_Wall_400_WinA` for a 400 cm window bay. A street might use 15–30 parts. Derive the actual list from the combinations needed. Swap same-size variants in place without moving neighbors. Author a new span or generate it at the required dimensions with matching interfaces and texel density. Never stretch a module nonuniformly to fill a remainder.

### Test a standard room or representative section

Before mass placement, assemble the smallest sample that exercises the planned joins. For a room, join two runs of two bays at a corner, insert a door or window, and fit floor and roof panels. Extend the surface to a 2×2 patch where it tiles. Swap variants without manual realignment. Test the relevant cases below with representative materials, UVs, collision and lighting.

| Prototype | What to assemble | What can fail |
| --- | --- | --- |
| Straight run | Several wall bays and a doorway | Cumulative drift, obvious motif repetition, blocked opening |
| Bend | Straight section, tightest curve and exit | Uneven spacing, gaps, overlaps or a twisted join |
| Tiled field | Four panels, an opening and a border | Corner pinholes, misaligned courses, texture jumps, collision steps |
| Return | Inner and outer corners joined to straight spans | Doubled wall thickness, light leaks, exposed ends |
| Vertical join | Two floors, stairs, landing and railing | Head clearance, misaligned floor lines, camera clipping |
| Termination | Broken edge, end cap, transition to sloped ground | Floating details, open backs, collision that extends into a path |

For example, lay four 4 × 4 m slabs in an 8 × 8 m square. Snap two 4 m bays along each of two adjacent sides. Use a corner post that fits within the footprint and let it own the shared end faces. Replace a solid bay with a 4 m door bay containing a centered 2 m opening. The opening edges land 1 m and 3 m from the bay origin, so this kit needs a 1 m subdivision. Verify that the far ends still land at 8 m and the four slab corners meet at the center.

For a gatehouse, combine straight bays, a corner, a door frame and a ramp before detailing an entire wall set. Swing the door with its handle fitted. A wide opening can still fail when the handle catches a pillar. Check both walking clearance and a shoulder-height view.

## 3. Assign surface detail

- Build deep openings, playable ledges, collision-critical steps and skyline breaks in geometry. Use the [hard-surface workflow](game-3d-hard-surface.md) for moving bridges, gate mechanisms and hero fixtures.
- Use [repeating materials](game-textures.md) for continuous surfaces. Align courses across joins. Use a trim sheet, a set of reusable texture strips, for cornices, frames and bands with a common scale.
- Reserve unique UV regions for landmarks, signs or asymmetrical damage. Use localized surface markings for shallow variations. Keep wear grounded in runoff, contact or repair history.
- Vary secondary shapes and material placement without moving connection planes. View a long repeated run at a grazing angle to spot rhythm, normal discontinuities and abrupt changes in texture density.

### Expand from room to district

1. **Building.** Extend the proven section by whole bays. Break façade runs at entrances, setbacks and corners. Fill floors, ceilings and roofs on their own planes. Fit transitions at stairs, courtyards and parapets.
2. **Block.** Group buildings into plots. Lay out streets, fences and tree rows along their routes. Reserve crossings and sight lines before filling the plots. For example, stop plaza paving at a curved tramway, finish the cut edge with a curb and leave the station entrance clear.
3. **District.** Check variation at three distances. From afar, give landmarks distinct silhouettes and preserve gaps between masses. At street level, vary bay sequences, heights and setbacks. Up close, vary props, vegetation, vertex colors, surface wear and lighting where their placement makes sense. Keep repeated navigation cues recognizable.

Use arrays for regular runs and fields, path tools for curves, and brushes or procedural content generation (PCG) for constrained scatter. Define spacing, exclusion zones and allowed variations. Save the seed and generation settings or the resulting placements for reproduction. Protect hand-placed landmarks, entrances and junctions on regeneration. Inspect and refine these points by hand before expanding further.

## 4. Handle natural forms

| Family | Construction order | Check in context |
| --- | --- | --- |
| Terrain | Watersheds and large slopes → paths and banks → erosion features → surface breakup | Traversal follows the visible ground. Boundaries align across chunks and detail levels |
| Rocks | Geological layers and fracture planes → broad silhouette variants → chipped planes → grain | Exposed faces make sense after rotation. Weight rests on terrain. Avoid cloned outlines |
| Trees | Trunk taper and branch hierarchy → canopy masses → branch clusters → leaf groups | Roots meet the slope, branches attach and wind preserves anchors |
| Ground cover | Habitat and patch boundaries → height groups → local variation | Paths remain readable. Dense overlaps stay within the rendering budget |

Keep distant vegetation recognizable through canopy mass and gaps. Check thin foliage in motion for shimmering, overlapping transparent surfaces and abrupt density changes. For wind, keep trunk bases planted and compare branch motion at detail transitions. Verify the footprint of rocks and roots against walkable boundaries.

## 5. Validate the assembled scene

Test a sparse view, the densest repeated view and available camera moves across detail or visibility boundaries. Simplify interiors and minor relief before skyline or navigation cues. Preserve shared borders and pivots across levels of detail. Use simple collision shapes and check that openings, steps and traversable seams still match the visible surface.

Share materials and meshes. Where useful, group textures in padded atlases and check filtering at a distance. Instance identical pieces or batch static geometry by material and spatial cell. Keep moving parts independent. Compare draw calls, frame cost, memory and culling on the same route under the [rendering checks](../../../../../Skills/implement-game/references/acceptance.md#rendering-optimization).

Inspect transitions under the intended lighting, including shadows from neighboring modules. If a seam is visible even in silhouette, repair the boundary profile. For a lighting-only seam inspect shading continuity, texture direction and surface response. For baked lighting, compare the same join before and after baking. Check lightmap padding and alignment if a dark edge appears. Follow [topology and UVs](game-3d-topology-uv.md), [materials](game-3d-materials.md) and the [in-play checks](game-3d-model-review.md).

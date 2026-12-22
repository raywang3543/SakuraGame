# Environment modeling and modular construction

Use the [modeling sequence](game-3d-modeling.md) at three scales. Establish traversable space, build a representative family, then compose and test the repeated set. Use [environment planning](../../../../../Skills/plan-game/references/art-references.md#3d-environment-requirements) for tool selection and [scene integration](../../../../../Skills/implement-game/references/assets.md#3d-scenes) for export, lighting and loading.

## 1. Validate the spatial blockout

Mark entrances, playable boundaries, critical sight lines, landmarks and camera paths. Establish a scale reference for each traversal mode, including mounted or vehicle travel where relevant. Block the terrain profile and the major occupied and empty volumes. Walk the route in both directions.

Check the narrowest passage, steepest required slope, lowest overhead clearance and the view behind the tallest obstacle. Allow space for camera movement, character attachments and interaction poses. Compare foreground framing, playable midground and distant silhouettes before adding surface detail.

## 2. Prove a modular kit

Set a common unit, floor height, wall thickness, connection planes and orientation. Place origins consistently at useful snap points. Decide who owns the shared edge, floor lip or cap at each interface. Retain matching boundary profiles on simplified variants.

| Prototype | What to assemble | What can fail |
| --- | --- | --- |
| Straight run | Several wall bays and a doorway | Cumulative drift, obvious motif repetition, blocked opening |
| Return | Inner and outer corners joined to straight spans | Doubled wall thickness, light leaks, exposed ends |
| Vertical join | Two floors, stairs, landing and railing | Head clearance, misaligned floor lines, camera clipping |
| Termination | Broken edge, end cap, transition to sloped ground | Floating details, open backs, collision that extends into a path |

For a gatehouse, combine straight bays, a corner, a door frame and a ramp before detailing an entire wall set. Swing the door with its handle fitted. A wide opening can still fail when the handle catches a pillar. Check both walking clearance and a shoulder-height view.

## 3. Assign surface detail

- Build deep openings, playable ledges, collision-critical steps and skyline breaks in geometry. Use the [hard-surface workflow](game-3d-hard-surface.md) for moving bridges, gate mechanisms and hero fixtures.
- Use [repeating materials](game-textures.md) for continuous surfaces. Align courses across joins. Use a trim sheet, a set of reusable texture strips, for cornices, frames and bands with a common scale.
- Reserve unique UV regions for landmarks, signs or asymmetrical damage. Use localized surface markings for shallow variations. Keep wear grounded in runoff, contact or repair history.
- Vary secondary shapes and material placement without moving connection planes. View a long repeated run at a grazing angle to spot rhythm, normal discontinuities and abrupt changes in texture density.

## 4. Handle natural forms

| Family | Construction order | Check in context |
| --- | --- | --- |
| Terrain | Watersheds and large slopes → paths and banks → erosion features → surface breakup | Traversal follows the visible ground. Boundaries align across chunks and detail levels |
| Rocks | Geological layers and fracture planes → broad silhouette variants → chipped planes → grain | Exposed faces make sense after rotation. Weight rests on terrain. Avoid cloned outlines |
| Trees | Trunk taper and branch hierarchy → canopy masses → branch clusters → leaf groups | Roots meet the slope, branches attach and wind preserves anchors |
| Ground cover | Habitat and patch boundaries → height groups → local variation | Paths remain readable. Dense overlaps stay within the rendering budget |

Keep distant vegetation recognizable through canopy mass and gaps. Check thin foliage in motion for shimmering, overlapping transparent surfaces and abrupt density changes. For wind, keep trunk bases planted and compare branch motion at detail transitions. Verify the footprint of rocks and roots against walkable boundaries.

## 5. Validate the assembled scene

Test a sparse view, the densest repeated view and a moving camera crossing detail or visibility boundaries. Simplify interiors and minor relief before skyline or navigation cues. Preserve shared borders and pivots across levels of detail. Group repeated fixed pieces where useful while retaining spatial visibility control and independent interactive parts.

Inspect transitions under the intended lighting, including shadows from neighboring modules. If a seam is visible even in silhouette, repair the boundary profile. For a lighting-only seam inspect shading continuity, texture direction and surface response. Follow [topology and UVs](game-3d-topology-uv.md), [materials](game-3d-materials.md) and the [in-play checks](game-3d-model-review.md).

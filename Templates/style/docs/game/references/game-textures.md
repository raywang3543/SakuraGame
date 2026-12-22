# Repeating textures and surface maps

Use this guide for surfaces that repeat across floors, walls, roads or modular parts. Follow the [art plan](../../../../../Skills/plan-game/references/art-references.md#specifications-by-project) for source, scale and use. For a unique model surface use [UV preparation](game-3d-topology-uv.md) and [material design](game-3d-materials.md). For a skybox inspect neighboring faces and corners in the assembled view.

## Make the repeat continuous

1. Start with a licensed or original reference. Select an evenly lit, sharp area with little perspective distortion. Establish the physical spacing of bricks, planks or grain. Check both axes before editing.
2. Repeat the sample in a 2×2 grid. Offset by half its width and height to bring the seams through the center. Align structural lines and repair the join locally. For irregular surfaces try a narrow feathered transition. Preserve the surrounding pattern and reverse the offset.
3. Check the center, edges and corners at native size. Then view a long strip at a grazing angle and from gameplay distance. Look for obvious repeats, color steps, blurred ghosts and disconnected outlines.
4. Compare mean color change across a wrapping edge with ordinary neighbor differences along the same axis. A high ratio suggests a seam. When the interior is nearly uniform inspect the absolute difference. A matching mean can still hide a broken mortar line.

## Choose surface data by use

- **2D lights.** Follow [2D material planning](../../../../../Skills/plan-game/references/art-references.md#2d-material-and-lighting-requirements) for relief and highlights. Use [Material2D](../../../../../Books/thirdParty/material2d.md) and the [engine2d lighting conventions](../../../../../Books/packages/engine2d.md#2d-lighting) where selected. Use the dedicated slice normals for stacked sprites.
- **2D terrain.** Follow [tilemap requirements](../../../../../Skills/plan-game/references/art-references.md#2d-tilemap-requirements). Compare adjacent brushes, corners and decorations under the planned camera and light movement.
- **3D surfaces.** Decide the physical finish and [map meanings](game-3d-materials.md#2-build-the-surface-in-layers) first. Project known geometry using [baking](game-3d-baking.md) where appropriate. Keep texture orientation and density consistent at [modular joins](game-3d-environment-modeling.md#3-assign-surface-detail).

For a 3D material with an evenly colored relief and a known relation between brightness and height, a luminance-derived height field can provide a starting approximation. For 2D sprite stacking derive heights from the [object structure](../../../../../Skills/implement-game/references/assets.md#sprite-stacking-in-2d-pixel-art-games). Sample across opposite edges when computing gradients. Check convex and concave details under a moving light. Painted marks and cast shadows can create false relief. Choose roughness from the finish and observed highlights independently of height.

Prepare final maps during [asset production](../../../../../Skills/implement-game/references/assets.md#asset-directories). Recheck the packaged copy after resizing, filtering, compression and lighting changes. Compare seams at multiple distances and during movement.

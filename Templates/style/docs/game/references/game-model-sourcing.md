# Find and verify game assets

Use this guide for a requested asset search or an approved reuse route. Distinguish a particular supplied asset from a new model matching a description. For design research alone use [reference research](game-lookup.md). In planning record the source, permission, format and outstanding work. Follow [3D asset planning](../../../../../Skills/plan-game/references/art-references.md#3d-games) and [production](../../../../../Skills/implement-game/references/assets.md#3d-model-production) for game integration.

## Sprites, tiles and interface art

For a 2D search, filter by perspective, pixel density, animation states, transparent edges and permitted use. On the provider page check the actual sheet dimensions, frame metadata and license. Keep tile layouts, pivots and animation data with the source. Inspect the decoded artwork at intended size against more than one background.

For direct reuse follow the [2D source rules](../../../../../Skills/plan-game/references/art-references.md#2d-games). Check [frame alignment](game-2d-animation.md) for moving subjects and [tile boundaries](game-textures.md) for repeating surfaces. For a standalone request deliver the selected image, companion data and attribution.

## From a supplied project or pack

1. Inspect the supplied project, authorized pack or official export. Identify the exact variant and action. Prefer a complete model with its buffers, textures, rig, animations and license. Keep originals intact and preserve relative paths.
2. Use a supported exporter for the identified format. Check version, dependencies and the actual output type before treating a result as usable. If the available package cannot be read, request an authorized interchange export or identify a suitable catalog alternative.
3. For game work use the [temporary workspace](../../../../../AGENTS.md#temporary-workspace-and-cleanup) for inspection and conversion. Keep only final runtime files and licenses in the project asset directories.

### Identify the source format

| Evidence | What to verify |
| --- | --- |
| GLB, glTF, FBX or OBJ | Inspect mesh, material and coordinate conventions. Resolve external buffers, textures and material files. Confirm whether the format contains the requested motion. |
| Unity project or bundle | Distinguish mesh objects, textures and animation clips. A texture export alone cannot establish that geometry or skinning was recovered. Use a compatible authorized project export. [AssetRipper](https://github.com/AssetRipper/AssetRipper) |
| Unreal project or loose packages | Check engine version, companion files and material dependencies. Confirm an exported mesh contains geometry and any requested rig. [FModel](https://github.com/4sval/FModel) |

### Optional external tooling

These are external references. Verify availability and compatibility on the actual host before selecting a tool. The tools' licenses and the model's reuse terms are separate.

| Reference | Useful observation | Limitation to check |
| --- | --- | --- |
| [AnimVault](https://github.com/Thazzeus-ML/AnimVault/tree/fc8044b763b2672b3ee2bc9032059ef52e92627d) | File signatures and inventory manifests help identify candidate assets. | A valid manifest alone gives no evidence of rig or clip playback. |
| [Unity inspection tools](https://github.com/NeoXider/unity-asset-extraction/tree/479dd8891a47032265b587f3f344a144d53dbad0) | Compare the inventory of meshes, images and clips with the export manifest. | Check unresolved references and partial results before conversion. |
| [uex](https://github.com/3L0935/uex/releases/tag/v0.1.0) | Inspect the selected package class, geometry and sidecars for an authorized export. | Check format support and version mapping. An empty index may indicate unreadable input. |

## From model catalogs

Use the subject, visual style and intended use as search terms. Filter for requirements that change the choice, such as a rig and named animation, poly count, file format, or a license permitting the intended use. Search at least one appropriate catalog and broaden to another when matches are poor.

- The [3D Asset Server](https://github.com/arielshad/3d-asset-server) is an optional catalog when available. Verify each candidate on the provider page and identify the actual downloadable file.
- **Kenney** is a starting point for stylized game kits. Search the 3D asset packs, inspect the pack contents and license, and extract the matching model and dependencies. [Kenney assets](https://kenney.nl/assets)
- [Poly Haven](https://polyhaven.com/models) offers realistic props and environments. For a glTF bundle preserve the relative names of dependent files. Check the [API and terms](https://polyhaven.com/our-api) if using that route.

For a shortlist compare style, scale, visible detail, clip names, format, dependency size and reuse terms. Link to the creator's item page. For an authorized download retain the original pack and attribution. If access depends on a purchase, sign-in or license decision, identify the specific prerequisite.

## Verify and deliver

For 3D, open the selected model in a compatible reader. Confirm actual geometry, materials, referenced files and any required skeleton or clips. Compare the closest view and most demanding pose against the [production brief](../../../../../Skills/plan-game/references/3d-model-planning.md). Keep unverified properties explicit.

For a standalone model request, deliver the requested format, companion files and source information at the agreed location. For a game, follow [asset directories](../../../../../Skills/implement-game/references/assets.md#asset-directories) for the final GLB and GameAsset copy. Apply [animation checks](../../../../../Skills/implement-game/references/assets.md#animated-glb-checks) where needed. Check the result in the target scene and retain the source and reuse terms with the project.

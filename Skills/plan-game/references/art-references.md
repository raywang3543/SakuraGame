# Art references and visual direction

## Choose references from the brief

1. **Lock design inputs.** Preserve chosen `artStyle`, `theme` and original wording in the brief. Mark specified items `[locked]`. For `custom` style or theme use the original `artStyleNotes` or `themeNotes` in the brief, concept prompts and unified direction. Style determines rendering and theme determines the world and objects depicted. Use gameplay, camera and orientation to prioritize visibility. When delegated, infer medium, mood or theme from core actions, avoid obvious genre clichés and record the final ID and reasoning as `[assumption]`.
2. **Read shared standards before specialist guides.** Read [unified art direction](../../../Templates/style/docs/game/references/game-stylization.md) before finalizing. For relevant 2D assets consult [sprite animation](../../../Templates/style/docs/game/references/game-2d-animation.md) or [textures](../../../Templates/style/docs/game/references/game-textures.md). Specify 3D assets per [model rules](#3d-games) here. For moving models read [3D animation](../../../Templates/style/docs/game/references/game-3d-animation.md) before choosing a rig or clips. Use [procedural animation](../../../Templates/style/docs/game/references/game-procedural-animation.md) for joint axes, phases and timing.
3. **Research specific visual problems.** Start with user and project references. For palette, composition, recognition or other questions search the [reference library](#reference-library-and-sources) by enum ID, name and gameplay terms. Open selector thumbnails `style-<artStyle>.webp` and `setting-<theme>.webp` only on request or when useful. Search custom choices by original keywords and skip enum thumbnails. Follow [effect demos](#consult-effect-demos) for local work. Record only observed text and visuals and mark inaccessible items unverified. Apply [research triggers](design-workflow.md#2-research-before-finalizing) for named works, special layouts, complex physics or rules.

`style-3d.webp` is generic. Assess low-poly, realistic and other styles from images and descriptions and explain differences from the target. Without an exact combination check style, theme and camera evidence separately.

## Consult effect demos

For new games or remakes consult demos after setup and before planning. Resolve `codePath` and `screenshotPath` relative to the directory containing [briefs.json](../../../Templates/style/catalog/briefs/briefs.json).

- **Specified demos.** Look up each effect key. Match Chinese names via `scenes` in [catalog.dart](../../../Templates/style/catalog/briefs/apidemo/lib/catalog.dart) and descriptions via `description`. For ambiguous matches or missing entries search demo sources first. If still uncertain list candidates or missing files and ask before planning.
- **Unspecified demos.** Read all of `briefs.json` and match requirements against every `description`. For remakes consider original plans and requested changes. With insufficient requirements read the full list, log pending matches and proceed to questions or scope confirmation. Complete matching before writing. When no match exists skip images and code.

Inspect each selected description and runtime screenshot. Trace implementation from the demo entry and read relevant code. Descriptions and images alone cannot verify implementation. Hand off key, name, inspected paths, references and technical findings. Reuse prior findings and revisit only gaps or changes.

## Generate concept art

From `remake-game` determine scope per [remake updates](#update-concept-art-for-a-remake). Apply these steps only to scenes needing new images.

1. After gameplay and direction are set in `game-design.md` and before `art-plan.md`, check available image generation tools. Per [game quality standards](../../../Books/QualityStandards.md) write prompts for each major scene based on gameplay, style, theme, dimensions and orientation. Specify actual camera, focus, depth, surface quality, lighting, action moment and permitted UI.
2. Generate multiple target gameplay images separately by scene. Aim for leading commercial peers. Inspect perspective, focus, style, depth, materials, lighting and readability at gameplay aspect. Correct and retry placeholders, wrong perspectives, excess text, rough foregrounds or style conflicts. Select only production-useful images and explain why and what motion needs runtime testing.
3. Save approved images in `project/plans/references/art/` with distinct names such as `gameplay-concept-<scene>` and actual extensions. In `references/art/index.md` assign individual IDs, label generated concept art, link files and log observations and adopted details. Cite IDs by scene in `art-plan.md` and explain implications for direction or specifications.
4. Without tools or usable images record why, skip new registration for that scene and continue with local references. Readable concept art means accessible images passing this review. Determine formats by [dimension](#asset-files-and-screenshots).

## Update concept art for a remake

Compare original and revised plans for added, changed, replaced or removed characters, scenes, props, effects or UI. For value, rule, input or audio changes leaving art unchanged, reuse images, crops and citations and skip these steps. Even one rule requiring new art such as an icon triggers regeneration for affected major scenes.

1. List affected scenes per updated `game-design.md`. Check images and crops against the working copy's `manifest.json`, `references/art/index.md`, art plan and `references/art/`. Keep references for unaffected scenes.
2. [Generate concepts](#generate-concept-art) for affected major scenes only under new filenames. Open each and verify dimensionality, camera, action and layout. Without usable replacements keep original images and crops and report missing scenes and reasons.
3. Register approved replacements in manifest and index. Embed originals by scene in `art-plan.md`. Crop regions for asset tables and update IDs, paths and production details throughout plans. Document continuing uses of old images such as palette or shape.
4. Restrict cleanup to working `project/plans/references/art/` and `crops/`. For retired generated images and crops in replaced or removed scenes, remove obsolete index, prompt and manifest entries. Search the working project by ID and path before deleting each unused file. Keep active references, unknown files and user assets. Leave the original archive in `Products/` untouched.
5. Verify manifest parsing, image links and crop provenance. Link new concepts at handoff and list removed files and outstanding work.

## Unified art direction

In Unified art direction in `art-plan.md` write a reusable English paragraph covering the five elements below. Explain rationale, IDs and orientation effects on safe areas, cropping and HUD in Chinese.

| Element | Final decisions |
| --- | --- |
| Medium | Technique, surface quality and environmental details, objects or materials conveying theme. |
| Silhouettes | How players recognize characters, obstacles and key objects through the actual camera. |
| Palette and contrast | Restrained environmental base, distinct obstacles, stronger player contrast and clear warning, reward or objective colors. |
| Lighting and mood | Key direction, temperature, time and atmosphere. For 3D specify fill, ambient, fog color and tone mapping to match the intended render. |
| Camera and perspective | Frame at actual gameplay angle and distance. Specify production angles and composition constraints separately. |

After the English direction, list major scenes, actual angles, reference IDs and capture actions in Chinese per [art scores and disqualifiers](../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria). Define visible goals, required details and failures per dimension. Justify exclusions. Ensure text and local references support inspection even without concepts. Separate required effects from illustrative framing. Always verify in-game. For a night delivery in rain, for example, headlights sweep wet pavement without hiding curbs or pedestrians and braking pitches the body forward before gradual recovery.

Combine asset purpose and silhouette, identical English direction, then composition, background and output requirements in image prompts. Cite reference IDs. Derive criteria from gameplay, such as instantly visible characters and landing edges against neon in a pixel platformer. Include new production assets in tables and batches.

## Documentation and citations

Give each adopted image or text a stable ID such as `ART-REF-01` in `references/art/index.md`. Record type (image, written standard or case study), source, original location, inspection status, findings, adopted rules, use sites and licensing or reuse limits. Describe observed visual features or cite section headings or anchors and summarize applied guidance. Link detailed notes within the plan as needed.

Leave originals in `Templates/style/` and cite repository-relative paths in the index. Register only sources informing decisions and explain each use. Keep future acquisitions pending.

Reuse IDs in `manifest.json`. For repository sources set `path` to the plan's `references/art/index.md` or a dedicated note. For generated concepts point directly to plan images, set `"kind": "concept-art"` and specify `purpose`. Cite image and text IDs in `art-plan.md` descriptions and rows. Without references retain `references/art/` and explain confirmed requirements or assumptions in the art plan.

## Asset files and screenshots

Select rules by the confirmed manifest `dimension`.

### 2D games

Determine file and method per asset. Prioritize explicit user choices and specific exceptions over general defaults. Preserve formats for direct reuse and add a separate “Reuse existing `source-path`” note. Resolve `references/…` against plans and other relative paths against workspace root. Cite readable files. Before replacing plugins save referenced sources from them under `references/art/`. Specify target formats for requested conversions.

For pixel games select methods per [sprite stacking](#sprite-stacking-in-2d-pixel-art-games) first. Default remaining new characters, props, scene layers, tiles, icons, UI decorations and animation images to `.png` (`PNG`). Choose methods per scene for ordinary images and stack inputs.

- With tools and readable concepts plan generation from concepts. Crop relevant areas from registered originals into `references/art/crops/`. Embed crops with IDs under Priorities and specifications. For hidden elements or states cite comparable details, delimit their use and fill missing specifications.
- Without tools or readable concepts default to [svg-make](../../svg-make/SKILL.md) during implementation. Apply crop rules when originals exist, otherwise use shared direction, text and local references. Document method, relative SVG paths, layers or components, export dimensions, transparency and display size under Priorities and specifications. Keep sources and previews in `Tools/Agent/svg-make/<asset>/`, for example `runner.svg` exported as `runner.png`. Only final exports enter `project/arts/`.

**Plan images and motion separately.** Specify parts, pivots, key poses, frame order and seams in art. Describe Dart state-driven translation, rotation, scaling, frames, parallax and particles in development. Consider shaders for dynamic lights. Keep UI layout, dynamic text and interaction in code. Test triggers, timing, anchors and loops in-game. Control logic needs no art files.

#### 2D frame animation

Choose per action using the [sprite animation guide](../../../Templates/style/docs/game/references/game-2d-animation.md). Preserve specified methods and approved reusable clips. After the stacking assessment, prefer [Piskel MCP](../../../Books/thirdParty/piskel.md) for new or edited pixel sequences with changing silhouettes, such as a run, strike or burst. Plan direct pixel drawing or import of aligned poses from the selected image workflow. Keep static art, rigid part transforms, skeletal motion and procedural effects on their existing paths. Stack slices represent height. Never play them as a timeline.

Check whether the source needs smooth alpha or independent frame durations. Piskel imports binary pixel alpha and uses one FPS. Keep an alpha-preserving workflow for soft edges. For holds, plan repeated frames or explicit playback timing in Dart. Check the local MCP tool list during planning and defer drawing and export to implementation.

- In `art-plan.md` specify the source, common cell size, facing, pivot in pixels, ordered poses, frame count, FPS, contact frames and loop or final pose. Register the [two runtime files](plan-contract.md#art-planmd) per action.
- In `development-plan.md` map states and inputs to [Flame playback](../../../Books/packages/engine2d.md#piskel-frame-animation). Define movement, event timing, interruption, recovery and restart. Include [checks in play](acceptance.md#select-checks-by-gameplay-and-platform). Piskel is an authoring tool and needs no Flutter dependency.

#### 2D material and lighting requirements

Identify surfaces needing light-responsive relief or highlights by major scene. Read [Material2D](../../../Books/thirdParty/material2d.md) where relevant. Define base, lit area, texture and highlight strength in `art-plan.md`. Prefer evenly lit bases without baked shadows. Schedule a matching `_engine2d.png` from Material2D. Use a light layer alone for simple ambient color or spots. Use [sprite stacking](#sprite-stacking-in-2d-pixel-art-games) for slice normals.

Per [engine2d lighting](../../../Books/packages/engine2d.md#use-in-a-world) specify ambient color, light positions, movement, color, radius, height and occlusion. Choose actions and views exposing changes. For tilemaps define coverage, world coordinates and updates on terrain changes. Register base and packed textures per [contract](plan-contract.md#art-planmd).

#### 2D tilemap requirements

Read [DualGridTiles](../../../Books/thirdParty/dualgridtiles.md) before creating or editing maps. For each map in `art-plan.md` specify grid dimensions, pixel tile size, 4×4 PNG atlas per brush, terrain pair and transition, stacking and decoration. Mark routes, landmarks, spawns, traversable edges and occlusion for the camera. Verify reused formats and dependencies.

Plan DualGridTiles editing and game asset ZIP export during implementation. Prepare bases, atlases and decorations as ordinary 2D images. In `development-plan.md` explain how map coordinates, corners, tile IDs or object positions determine collision, navigation and triggers. Register ZIP per [contract](plan-contract.md#art-planmd).

#### Sprite stacking in 2D pixel art games

When `dimension` is `2d` and `artStyle` is `pixel` or a custom 2D style explicitly uses pixel art, evaluate each item before finalizing `asset-scope.art`. Check all assets for new games and full remakes and affected assets for local changes. Preserve specified methods and reused exports. No extra questions are needed.

- **Use stacking** for silhouettes changing with direction or pitch that a top-down color image and height map can represent. Examples include turning vehicles, buildings and trees viewed from changing angles. Default new or rebaked items to [sprite-stack-make](../../sprite-stack-make/SKILL.md).
- **Keep ordinary 2D** for planar rotation at fixed angles, ground tiles, backgrounds, UI and frame-deformed characters. Each pixel column supports one continuous height interval and base color. Use a bottom map for overhangs or separate parts sharing canvas and pivot for multiple intervals or independent motion. Choose another method if critical details remain impossible.

Under Priorities and specifications in `art-plan.md` give rationale, sources or creation of aligned top-down and grayscale height maps, clearances, parts, layers, spacing, pivot, display size, dynamic normals and shadows. Group ordinary assets by rationale. Register each export per [asset contract](plan-contract.md#art-planmd). Consult [engine stacking](../../../Books/packages/engine2d.md#sprite-stacking) and verify `game_asset` and `kinetic_engine_2d` in `plugin-plan.md`. In `development-plan.md` specify loading, direction, pitch, draw order and release. Test turning, contact, continuity, light, shadows and simultaneous load through gameplay cameras.

<a id="3d-游戏"></a>

### 3D games

Before specifying a new or modified model, follow [3D model planning](3d-model-planning.md). Read the [modeling sequence](../../../Templates/style/docs/game/references/game-3d-modeling.md) and [model review checkpoints](../../../Templates/style/docs/game/references/game-3d-model-review.md) once per planning pass. Use the [guide selection table](3d-model-planning.md#1-select-the-work-by-risk) to read only the specialties needed by each asset family. Combine them for mixed assets, such as a creature with articulated armor. Select topology and UV, baking or material guidance only for work the asset needs.

In `art-plan.md` record the route, applicable stages, critical fit or pose and adopted reference IDs per family, with exceptions by asset. Carry observable checks, views and evidence into `development-plan.md`. For unchanged reuse or format conversion alone, plan checks for scale, appearance, motion and compatibility in the intended scene. Revisit production guidance if repairs are needed.

List standalone characters, enemies, vehicles, weapons and dedicated interactive props. Use `.glb` and format `GLB`. Describe scenes and editor grass, trees, soil and rocks under environment requirements.

1. **Specified methods** take precedence. Deliver GLB models.
2. **Reusable assets** can use GLB directly with the 2D source path rules. For other formats document source and conversion and target `.glb`.
3. **Other new models** should cite registered scene originals and crop visible objects per 2D rules. Without readable concepts default to procedural modeling from local references and export GLB.

Specify geometry, materials, hierarchy, silhouette, proportions, dimensions, pivot and motions per model. Include actionable modeling and export details for the chosen method.

For animated assets record the [rig and clip requirements](3d-model-planning.md#animated-models) even for reused models. Implement motion in Dart through [engine3d](../../../Books/packages/engine3d.md#choose-an-animation-path) and add GameAnimation3D under the [plugin selection rules](plugins.md#package-selection). Use examples from other engines for visual reference only. Keep the local GLB, GameAsset and Flutter Web workflow for delivery.

## 3D environment requirements

For new or modified terrain, vegetation, rocks or modular structures, apply the [3D model planning rules](#3d-games). Read [environment modeling](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md) for these assets and for new or changed modular layouts using existing pieces. For placement or lighting changes alone, cover only the affected scene requirements and checks below.

For new environments read [Vegetation Studio MCP](../../../Books/thirdParty/foliage-mass-prototype.md) and check availability per [Flutter Scene Editor](../../../Books/thirdParty/flutter-scene-editor.md). Plan these steps by scene. Build during implementation.

1. **Models and lights.** Prefer Scene Studio in Vegetation Studio for supported work. Specify other methods where needed. Identify terrain and grass areas for `scene_grass_and_terrain` and landmarks, vegetation and rocks for `scene_add_item` and `scene_update_item`. Specify placement, orientation and scale. For further editing or matching light list GLB and lighting JSON from one `scene_export_glb` call (`includeLighting: true`). For sculpted ground specify elevations, traversable slopes and whether gameplay needs the matching `.terrain.json` (`includeTerrain: true`).
2. **Additional editing.** When available, Flutter Scene Editor can start from these models and lights. Document layout, material, camera and lighting adjustments and final files and dependencies here. Specify packaging, loading and lighting in development. Otherwise use existing integration. Put collisions and triggers in implementation modules.

After the asset table in `art-plan.md` add Scene environment requirements in prose for the map editor. Describe terrain silhouettes, zones and connections, landmarks, sight lines, vegetation, rock distribution, light and atmosphere for actual gameplay and cameras. Define traversal, occlusion and visibility. Describe elements within the overall environment.

For modular environments record shared decisions once per kit here. Reference them by scene and describe local exceptions. Keep internal pieces and prototypes out of the runtime asset table unless independently delivered.

- **Layout.** Identify linear runs (二方连续), paths and tiled fields (四方连续) as applicable. Give spacing, axes, corners, borders and transitions. Describe how the sample expands into buildings and blocks, where repetition breaks and which landmarks, entrances and views need manual placement.
- **Kit.** Specify units, grid and subdivisions, pivots, snap rules, orientation, connection profiles and ownership of shared edges. Identify structural, opening, corner and surface parts by name and size. Give interchangeable variants, texture directions and density, and the representative room or section to prove before expansion.
- **Implementation handoff.** In `development-plan.md` specify placement or generation settings, exclusions and reproducibility, collision, shared materials, instancing or batching and detail transitions as applicable. Link the [modular environment checks](acceptance.md#modular-environment-checks) to these scenes. For unchanged assembled scenes, plan integration checks against the available views.

Embed available generated originals registered under `references/art/` by scene here. Describe relevant features in text even without images.

## Specifications by project

| Asset | Planning details |
| --- | --- |
| 2D sprites and animation | Silhouette, consistent view and scale, frame size, transparency, foot or pivot alignment, states, loops, atlas order and pixel scaling. Select a [frame animation method](#2d-frame-animation) per action and plan small sets of key poses frame by frame. For necessary video extraction specify shared anchors, single action, fixed camera and facing, margins, solid keying background and uniform crop. Use nearest-neighbor scaling for pixel frames. Test edges, seams and jitter. |
| 3D models and motion | Identify focal items, priority and reuse count. Describe method, geometry or mesh, connections, silhouette, size, units, colors and materials. Define axes, sockets, ground contact and states for moving parts. Test recognition, scale, motion and performance at gameplay distance. |
| Tiles and textures | Purpose, pixels, repeating edges, texel density and color, normal or roughness needs. Use flat-lit references for scene lighting. Plan [native-size strip or 2×2 tests](../../../Templates/style/docs/game/references/game-textures.md#make-the-repeat-continuous) by repeat direction. Distinguish map functions. |
| Parametric and nonhuman motion | For vehicles, doors, joints and regular loops specify state-driven positions, axes, phase and rhythm. Define part poses and switching conditions for articulated motion. |
| UI and effects | Define type, dimensions, safe areas and response at peak density and target orientation. Combine color with shape or motion for hazards, targets and interactions. |

## Asset sourcing and production handoff

Specify purpose, recognizable subject or silhouette, shared direction, composition and background constraints. Plan batches and candidate checks per [media handoff](media-planning.md). Record sourcing, licensing, cost and integration tasks in development. Review against target visuals, particularly consistency across characters, nearby props and held items, and compliance with lighting, motion and loading budgets.

<a id="参考库索引与来源"></a>

## Reference library and sources

`Templates/style/` is the repository library. Use the local entry points below. Document actual use in `project/plans/references/art/index.md`.

| Local material | Purpose |
| --- | --- |
| [Game workflow](../../../Templates/style/docs/game/workflow.md) and [design and art standards](../../../Templates/style/docs/game/references/) | Consult gameplay, visuals and acceptance per [design workflow](design-workflow.md). |
| [Media workflow](../../../Templates/style/docs/media/workflow.md) and [media planning](../../../Templates/style/docs/media/references/) | Specify production and handoff per [media rules](media-planning.md). |
| [Option images](../../../Templates/style/catalog/options/) | Inspect style, setting and genre thumbnails. |
| [Effect catalog](../../../Templates/style/catalog/briefs/briefs.json) | Follow [effect demos](#consult-effect-demos). |
| [Co-op 3D starter plan](../../../Templates/style/examples/coop-3d/design/) | See multiplayer 3D planning and acceptance structure. |

Recheck reference measurements in the project environment. Verify licenses for reused examples, images and assets and record them in the index.

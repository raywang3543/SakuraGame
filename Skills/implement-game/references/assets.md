# Asset production and integration

<a id="资源目录约定"></a>

## Asset directories

- Keep only integrated final exports and accompanying licenses in `project/audios/` and `project/arts/`. Preserve relative paths under GameAsset's `assets/shared/audio/` for audio. For art prefer the categories under `assets/` and preserve relative positions of models, lighting files, atlases and related data.
- Produce and convert in `Tools/Agent/`. Keep generators, SVG sources, modeling projects, original fonts, scores, stems, unused masters, history, candidates, previews and reports there. Copy only selected exports into the project or plugins. Leave user originals in place.
- Re-export changes, synchronize exports and GameAsset copies file by file and retire obsolete versions. Check against plans, keys and build output beyond file extensions. Place compile dependencies such as shaders and manifests where the app or plugin reads them. Include sources, credits and licenses in plans or packaged license files. Ensure the project builds independently after cleanup. Plans and delivery notes must stand without temporary files or acceptance reports.

## Music and sound effects

Use [audio planning](../../plan-game/references/audio-planning.md) for source, method and format. Follow the production and integration instructions here and verify quality with [in-game audio tests](acceptance.md#in-game-audio-tests).

- **Reuse audio.** Follow sources and purposes in `audio-plan.md`. Prefer supplied WAV, MP3 or OGG and skip generation or conversion when directly decodable. If required, convert a playable copy and keep the original. For added or replaced user audio or renamed conversions update `audio-plan.md`, `asset-scope.audio`, `manifest.json`'s `mainBgm` where applicable, and affected development notes.
- **Compose music.** Preserve project naming when using `audio-make`.
  1. Combine `audio-plan.md` prompts, actions and level pacing. Follow the [original composition workflow](../../audio-make/SKILL.md#compose-an-original-score-from-a-description) to study reference scores, compare independently written themes and develop harmony, orchestration and sections. Leave space for key effects and connect the last phrase to the first in loops.
  2. Write multipart MusicXML and run `python3 scripts/pipeline.py --input <score-path> --name <track>` from the skill directory. Choose `--soundfont` and `--normalize-to` per Game music SoundFonts and peak alignment. For projects with `audio` configured, pass `--manifest ../../project/plans/manifest.json`.
  3. Check melody and arrangement against gameplay. Log results in `Report.md` as required. Default to the new MP3 at `Tools/Agent/audio-make/<track>/<track>.mp3` relative to the repository. For loops check WAV duration and seam, then listen to the integrated file looping in-game.
- **Create effects.** With `audio-make` follow the [sound effect workflow](../../audio-make/SKILL.md#create-event-sounds). Search PlinkFX for each event. Design original synth layers, permitted WAV samples and optional scored accents as needed. Use `scripts/sfx/pipeline.py` to mix and check each event. Listen in context and record references and decisions in each `Report.md`. Integrate under planned names and formats. Default WAV output is `Tools/Agent/audio-make/sfx/<effect>/<effect>.wav` relative to the repository.
- **Save and copy.** Save chosen music and effects to `project/audios/`, then copy to `project/packages/GameAsset/assets/shared/audio/`. Use `music/` and `sfx/` as appropriate.
- **Register and integrate.** Declare actual directories or files in GameAsset's `pubspec.yaml` under `flutter.assets`. Use `AssetRef(AssetCategory.audio, ...)` for relative paths, `MusicCue` for music and `SoundCue` for effects. Play by catalog ID. Check Web SoLoud initialization, activation on a real gesture, silent fallback and restart lifetime per [GameAudio rules](../../../Books/packages/GameAudio.md). Listen to music and loops in relevant scenes and trigger and hear effects in-game.

## Art assets

Follow `art-plan.md` direction, asset tables and reference IDs. Prioritize requested methods and formats. Preserve reused originals. Follow [planned methods](../../plan-game/references/art-references.md#2d-games) for new 2D images. If generation is unavailable or unusable, default to `svg-make` for ordinary images and top-down stack sources. Record reasons and source paths and preserve style, size, states and runtime names. Honor locked methods.

For 3D assets follow [3D model production](#3d-model-production) for the work involved. Apply [animated GLB checks](#animated-glb-checks) to new, converted and reused animated models. Skip this branch for 2D assets.

### 3D model production

Before creating, repairing or modifying a model, read the [modeling sequence](../../../Templates/style/docs/game/references/game-3d-modeling.md) and [model review checkpoints](../../../Templates/style/docs/game/references/game-3d-model-review.md). Start from the approved route and reference IDs in `art-plan.md`. For older plans or newly discovered defects, use the [guide selection table](../../plan-game/references/3d-model-planning.md#1-select-the-work-by-risk) to identify the affected work within scope. For unchanged reuse or conversion alone, verify the delivered model in context and enter production only if a repair is needed.

Read the matching guides before each applicable task. Combine rows for mixed assets and reuse guidance across a family.

| Work | Guide and check |
| --- | --- |
| Rigid forms, mechanical parts or armor | [Hard surfaces](../../../Templates/style/docs/game/references/game-3d-hard-surface.md). Check proportions, part separation, fit and full travel on the mid-poly master before adding high detail. |
| Characters, creatures or deforming layers | [Organic modeling](../../../Templates/style/docs/game/references/game-3d-organic-modeling.md). Test landmark proportions, contacts and extreme poses before fixing the mesh. |
| Modular buildings, terrain, rocks or vegetation | [Environment modeling](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md). Check ground contact and applicable traversal. Follow [modular assembly](#modular-assembly) before repeating parts. |
| Runtime mesh, simplification, shading splits or UV changes | [Topology and UVs](../../../Templates/style/docs/game/references/game-3d-topology-uv.md). Check silhouette, deformation, texture coverage and cost at the planned distances. |
| Detail projection or rebaking | [Baking](../../../Templates/style/docs/game/references/game-3d-baking.md). Check source and receiver pairs, seams and moving occluders. |
| Surface creation or changes | [Materials](../../../Templates/style/docs/game/references/game-3d-materials.md). Compare material response and state cues under planned lighting. |

Apply the relevant checkpoints as work proceeds. A directly shaded prop can skip high-to-low baking. After a fix, repeat the affected and dependent checks, then verify all planned views and actions in the running game. Hand off current-build evidence under the existing acceptance IDs. Keep production studies out of runtime assets.

### Animated GLB checks

Compare the exported file with the [planned rig and actions](../../plan-game/references/3d-model-planning.md#animated-models). Follow the [animation path](../../../Books/packages/engine3d.md#choose-an-animation-path) chosen for each asset. Apply only checks relevant to that path.

1. **Inspect the exported hierarchy.** Reopen the GLB. Check units, facing, ground plane, joint parents, bind pose, skin weights and socket offsets at rest and at extreme poses. Check for missing, empty or ambiguous target names after conversion. Match clips to the actual skeleton and retarget incompatible motion before export. Verify world displacement occurs once, especially when clips contain root translation.
2. **Inspect motion data.** Resolve each clip by its exported name. Check positive duration, finite transforms, consistent scale signs, loop boundaries, contact phases and the final pose of one-shots. For [GameAnimation3D](../../../Books/packages/GameAnimation3D.md#motion-contracts) pass only named local translation, rotation and scale tracks to `SceneRig3D.clip`. Separate morph weights and property paths and verify their planned playback independently. Check exact mask names and any extra procedural joints. For two-bone IK verify direct parentage, nonzero lengths and unit scale on the upper and lower joints.
3. **Verify the packaged copy.** Sync the final GLB and dependencies per [asset directories](#asset-directories). Register the files in GameAsset, load via the [model key](../../../Books/packages/GameAsset.md) in the Web build and exercise all planned actions. Check the real camera, contacts, attachments, interruptions and restart per [motion checks](../../plan-game/references/acceptance.md#3d-motion-checks). After any repair repeat the export, reload and affected checks.

### IK and dynamic bone setup

Use the [animation package guide](../../../Books/packages/GameAnimation3D.md#constraints-and-dynamics) and [contact workflow](../../../Templates/style/docs/game/references/game-3d-animation.md#contact-and-secondary-motion). Bind intermediate parents, verify unit scale, nonzero link lengths and parentage, compare reference poses after retargeting and check local forward axes. Overlay poles, sole points, goal positions and collision proxies on the exported rig. Drive planted feet from the matching terrain or a platform query. Check the hierarchy after loading the packaged GLB.

Order the selected solvers after blending. Resolve shared targets together, then gaze, contacts and secondary motion as the plan requires. Give ragdoll ownership during knockdown and fade back to the recovery clip. Reset simulated state on replacement or teleport. Verify the [motion cases](../../plan-game/references/acceptance.md#3d-motion-checks) before delivery.

### 2D tilemaps

1. **Build the map.** Prepare a 4×4 PNG atlas of uniform tiles per [DualGridTiles](../../../Books/thirdParty/dualgridtiles.md). Under `Tools/Agent/` create with `create_project` or load an existing project. Edit terrain, brushes and decorations with `apply_operations` or save project JSON from the editor. Corner coordinates include right and bottom edges. Use tile coordinates for cells.
2. **Validate and export.** Run `validate_project` and `preview_map` on the latest saved project. Check layer order, seams, landmarks and routes. After validation use `export_map` with `format: "package"` and a destination or export the game asset ZIP from the editor. Verify that all atlas and decoration PNGs referenced by `map.json` are present. Leave project JSON and composite previews in production.
3. **Load and interact.** Save the ZIP in `project/arts/2d/atlases/maps/`. Per [GameAsset conventions](../../../Books/packages/GameAsset.md#2d-materials-and-map-assets) copy to `project/packages/GameAsset/assets/2d/atlases/maps/` and register. Follow the [DualGrid example](../../../Books/packages/engine2d.md#dualgrid-maps) to load via `DualGridAsset.load(ref.bundleKey)` and add `DualGridComponent` to the world. Convert coordinates with map origin, scale and tile size for collision, pathfinding and triggers. Update rules with runtime terrain edits. Release after the last consumer unloads.

### 2D materials and lighting

1. **Prepare the base.** Select final images for lit areas per [Material2D](../../../Books/thirdParty/material2d.md). For a fixed full map use DualGridTiles `export_map` with `format: "map"` to export a native-size composite. Regenerate affected maps on layout changes. Update dynamic areas in chunks or exclude as planned.
2. **Preview and export.** Move lights in `preview_material` to check relief direction, details and reflection extent. Use identical base, preset and parameters in `export_maps` with `maps: ["engine2d"]` and a fresh `outputDir` or export the packed engine2d texture in the editor. Verify `_engine2d.png` dimensions and transparent regions against the base. Keep lossless PNG. Leave `_material.json` and previews in `Tools/Agent/`.
3. **Integrate lighting.** Save runtime base and packed texture to `project/arts/2d/sprites/materials/` and reuse existing base keys. Sync, register and load per [GameAsset](../../../Books/packages/GameAsset.md#2d-materials-and-map-assets). Follow [engine2d](../../../Books/packages/engine2d.md#normal-maps-specular-highlights-and-light-height) to add `NormalSurface` directly to `LightingComponent` with `NormalEncoding.rgSpecular` and align `bounds` to the base's world rectangle. Configure ambient color, lights, heights and blockers in-game since preview lighting is excluded. Check sprite and HUD draw order in lit regions. Release images after component removal.

### Sprite stacking in 2D pixel art games

1. **Recheck selection.** Apply [planning criteria](../../plan-game/references/art-references.md#sprite-stacking-in-2d-pixel-art-games) to camera, motion and structure even for older plans without a method. Default to [sprite-stack-make](../../sprite-stack-make/SKILL.md) for suitable new or rebaked assets. Update `art-plan.md`, `asset-scope.art` and development checks. Return changes affecting confirmed design to planning. Use the existing process for ordinary assets.
2. **Prepare inputs.** Read the conversion skill and separate inputs from exports. Make a transparent top-down `source.png` and grayscale `heightmap.png` with identical dimensions, orientation and pixel alignment. Draw missing heights from structure and explain inferences. Never substitute brightness for height. Supply `bottom.png` for overhangs as needed and split components as planned. Keep top-down PNGs from `svg-make` as temporary inputs only.
3. **Export and review.** Give assets or parts unique names. Set `--output Tools/Agent/sprite-stack/<asset>` and `--preview`, layer count, spacing, pivot and optional `--bottom`, `--normal` and `--shadow` per specification. Check slice size, front, side, rear, rotation center and continuity. For compliant existing stacks verify the manifest directly.
4. **Sync exports.** Match `stack.json` references to the plan and run the [sync script](../scripts/sync_sprite_stack.py) separately for each asset. For `rover` run `python3 Skills/implement-game/scripts/sync_sprite_stack.py Tools/Agent/sprite-stack/rover` at the repository root. The export directory names the asset. Sync goes to `project/arts/2d/atlases/<asset>/` then `project/packages/GameAsset/assets/2d/atlases/<asset>/`. Only `stack.json`, `stack.png` and referenced `normal.png` and `shadow.png` are copied. Updates remove retired optional maps from the previous manifest. Exclude source, height, bottom, settings and `preview.webp`.
5. **Register and load.** In `project/packages/GameAsset/pubspec.yaml` under `flutter.assets` register actual subdirectories such as `assets/2d/atlases/rover/`. Per [GameAsset](../../../Books/packages/GameAsset.md) and [engine2d](../../../Books/packages/engine2d.md#sprite-stacking) load via `SpriteStackAsset.load(AssetRef(AssetCategory.atlas, 'rover/stack.json').bundleKey)` and pass to `SpriteStackComponent`. Use nearest-neighbor sampling and `yaw` and `pitch` for orientation and elevation. Add `SpriteStackLight` for dynamic light. Release shared assets after the final consumer leaves.
6. **Verify in-game.** Compare both copies and Web build files. From the game entry verify keys, contact, occlusion, gaps, pixel edges and applicable normals and shadows across angles and pitches. Test dense scenes, restart and console errors. Offline previews lack live normal shading. Base acceptance on gameplay.

### Create 2D images with svg-make

1. Read and invoke [svg-make](../../svg-make/SKILL.md) and initialize its environment. Create from specifications, local references and available crops. Follow faithful conversion only when requested. Save editable sources in `Tools/Agent/svg-make/<asset>/` and multipart `scene.json` alongside. Group parts and align canvas, scale and anchors across frames.
2. Validate sources with `validate_svg.py` and add `--scene scene.json` when bound. Export PNGs with `render_svg.py` at target width and aspect, for example in `Tools/Agent/svg-make/runner/` from `runner.svg` to `runner.png`. Route stack inputs to the [stack workflow](#sprite-stacking-in-2d-pixel-art-games), planned pixel pose inputs to [Piskel](#2d-frame-by-frame-animation-with-piskel) and ordinary sprites to `project/arts/2d/sprites/`. Check previews, dimensions, display size and transparency on light and dark backgrounds. Arrange atlas frames as planned and verify order, spacing and data. Edit SVG first, then revalidate, export and update plugin copies.
3. Drive transforms, frame changes and loops from Dart gameplay state. Use code for particles, trails, camera and feedback and shaders where useful. Inspect anticipation, response, recovery and anchors over consecutive frames. If generation is unavailable, avoid redrawing characters, props or backgrounds in Dart. Diagnose export failures per [tool guidance](../../svg-make/references/tooling.md) and record blockers.

### 2D frame-by-frame animation with Piskel

1. **Check the action.** Apply the [selection rules](../../plan-game/references/art-references.md#2d-frame-animation) and [pose guide](../../../Templates/style/docs/game/references/game-2d-animation.md) per affected action, including older plans. Verify reusable exports directly in play. Prefer Piskel MCP for suitable new or changed pixel sequences. Respect locked methods and return design changes to planning.
2. **Prepare the editor.** Follow the [Piskel guide](../../../Books/thirdParty/piskel.md). Register the working directory under `Tools/Agent/`. Check the `piskel` server and call `get_state`. Save work before replacing a document. Use `open_project` for a working copy, `new_project` for drawing or `import_images` for aligned input poses. Check dimensions, alpha, frame order and FPS.
3. **Edit and inspect.** Use `frame`, `layer`, `draw` or `set_pixels` to refine key poses, contacts and transitions. Set timing with `project_settings`. Inspect the composited `preview` at native and enlarged size. Check the loop or one-shot in motion. Save the editable `.piskel` with `save_project` before disconnecting.
4. **Export and sync.** Call `export_animation` with `format: "atlas"`, explicit frame selection and a fresh ZIP path per action. Run the [sync script](../scripts/sync_piskel.py) from the repository root, e.g. `python3 Skills/implement-game/scripts/sync_piskel.py Tools/Agent/piskel/spark/pulse/atlas.zip spark pulse`. Check the reported frame count and duration against the plan. Only `sheet.png` and `sheet.json` enter both art and package directories. Keep previews, sources and ZIP in the working directory.
5. **Load and verify.** Register each action directory under [GameAsset](../../../Books/packages/GameAsset.md#2d-materials-and-map-assets). Follow the [Flame example](../../../Books/packages/engine2d.md#piskel-frame-animation) to set sampling, pivot, looping and state transitions. Repeat the [2D asset tests](acceptance.md#2d-asset-tests) after each affected export or playback change.

### Runtime integration

Save runtime files in `project/arts/` then copy to `project/packages/GameAsset/assets/`. Leave SVG sources, scene mappings and previews in `Tools/Agent/`. Per [GameAsset rules](../../../Books/packages/GameAsset.md) put sprite PNGs in `2d/sprites/` and atlases in `2d/atlases/`. Categorize animations, shaders, 3D models, textures and materials separately. Share general images and fonts. Reuse, convert or create standalone 3D models per inventory and integrate as `.glb` even for procedural modeling.

Register files by type under `flutter.assets`, `flutter.shaders` or `flutter.fonts`. Per [in-game visual standards](../../../Books/QualityStandards.md#commercial-quality-gameplay-visuals) inspect subjects, foreground props and backgrounds together for proportions, silhouettes, transparent edges, materials and recognition. Trigger every listed action and appearance, replace placeholders and compare reused and new styles.

<a id="3d-场景"></a>

## 3D scenes

Apply [3D model production](#3d-model-production) to models created or changed during scene assembly. For new or changed modular layouts, including those made from reused pieces, follow [modular assembly](#modular-assembly) during layout. For unchanged assembled scenes or lighting alone, verify the affected views directly in play.

Arrange terrain, placement, lighting, camera references, spawns, walkable areas and collisions for each scene. Follow the sequence below for new work and check integration directly for existing exports.

1. **Generate models and lighting.** Read [Vegetation Studio MCP](../../../Books/thirdParty/foliage-mass-prototype.md) and verify the environment per [Flutter Scene Editor](../../../Books/thirdParty/flutter-scene-editor.md). Prefer Scene Studio in Vegetation Studio where appropriate. Check key views and model budgets. Export GLB via `scene_export_glb`. For editing or lighting set `includeLighting: true`, record the GLB path and `lightingPath` from that export and verify both files. For elevation-dependent gameplay use `heightAction` to sculpt and sample, set `includeTerrain: true` on that export and load `terrainPath` through [VegetationTerrain](../../../Books/packages/engine3d.md#sample-vegetationstudio-terrain).
2. **Continue editing (optional).** When available and appropriate import the GLB into Flutter Scene Editor, calibrate with its lighting JSON and continue building. Save final scene and dependencies per [editing and export](../../../Books/thirdParty/flutter-scene-editor.md#editing-and-export). Otherwise use the first export directly.
3. **Integrate.** Save scene and build/runtime dependencies under `project/arts/` in a scene directory, then copy to GameAsset with paths intact. New scenes can use `project/packages/GameAsset/assets/3d/models/scenes/<scene>/`. For direct GLB declare models and companion files under GameAsset's `flutter.assets` and load with its keys. For `.fscene` follow [scene compilation and loading](../../../Books/thirdParty/flutter-scene-editor.md#scene-compilation-and-loading).

Per [3D engine rules](../../../Books/packages/engine3d.md) verify scale, coordinates, materials and light type, position, color and intensity. Explicitly convert Three.js lighting JSON to supported fields. Check layout, lighting, reachability, contact and visibility through the actual camera.

### Modular assembly

1. **Build a sample.** Use the planned grid, snap points and rotations to assemble a [standard room or section](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md#test-a-standard-room-or-representative-section) in the chosen editor or generator. Exercise the actual run, bend, corner, tiled patch and termination types in scope. Swap compatible variants without nudging or stretching. Check opening clearance, collision, UV scale, [texture repeats](../../../Templates/style/docs/game/references/game-textures.md#make-the-repeat-continuous), lighting and shadows. Correct the shared piece or placement rule and repeat the sample until it fits.
2. **Expand in stages.** Follow the [layout sequence](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md#expand-from-room-to-district). Check accumulated drift at the last bay and perimeter. Verify generator exclusions and manual edits after regeneration. Keep the layout or its reproduction settings with the appropriate scene or project source. Check landmarks, repeated silhouettes and local variation through the gameplay camera.
3. **Verify the integrated result.** Apply the [3D optimization priorities](acceptance.md#3d-optimization-priorities). Recheck boundaries, lighting, visibility and collision after export, batching and detail changes. Run the [in-game tests](acceptance.md#modular-environment-tests) and hand off any planned sample evidence separately from runtime assets.

## Behavior trees

Use `ai-plan.md` for priorities, interruption, resumption, defaults and visible triggers. Call Behavior Trees MCP `list_node_types` and optionally `get_example`. Define a Behavior3 tree and declare custom node categories and properties. Submit to `validate_tree` and address diagnostics. For conversion use `convert_tree` with `behavior3` output. Save validated JSON and planned AI assets in `project/AIs/` then copy to `project/packages/GameAI/assets/AI/`. See [Behavior Trees](../../../Books/thirdParty/behaviortrees.md).

Per [GameAI](../../../Books/packages/GameAI.md) register actual `packages/game_ai/assets/AI/<file>.json` in the app's `flutter.assets`. Verify loading via `Behavior3TreeDefinition` and register a matching factory for each custom node. Instantiate a separate tree and blackboard per character. Advance `tick()` from the host and use game time for pause-sensitive timers. Verify switching and defaults through visible behavior.

# Game acceptance checklist

Start with checks in `project/plans/game-design.md` and `project/plans/development-plan.md`. Require firsthand play, listening and bold [game quality checks](../../../Books/QualityStandards.md) below. Record plan basis, environment, steps and evidence each time. Apply [verdict rules](../SKILL.md#verdicts) for Pass, Fail, Unverified or Not applicable.

## Independent review and handoff

- [ ] The lead confirms a fresh reviewer subagent per [independent review](../SKILL.md#independent-review), recording actual task name or ID, initial review or retest and version.
- [ ] The lead checks cumulative time, explicit extensions and remaining time per [review limits](../SKILL.md#review-time-limit). Stop assigning and resuming when exhausted.
- [ ] At delegation specify question 10, round share, cumulative usage, balance, start, target, testing cutoff and hard deadline. Mark limits Unlimited when selected. Stop new tests and close on time. Record round, cumulative and remaining time and reasons for overruns or interruptions.
- [ ] The reviewer confirms version and entry point, prioritizes art during play and records observed differences and evidence locations.
- [ ] The lead checks this task, version, mandatory items and play and listening logs. Verify key inputs, visual responses and replayable originals individually. Retain the same deadline for supplementary checks and list unfinished work under Missing evidence. Never pass without this round's independent verdict, play and listening evidence.

## Firsthand play

- [ ] **Firsthand play**. For initial and repeat checks the current reviewer plays from the official entry and decides from live visuals per [play requirements](../SKILL.md#firsthand-play). Verify reviewer-issued actions. Exclude automation, replay, skips, state edits and reused records.
- [ ] Complete at least one loop and check win/loss, results or open-ended and endless milestones, activity outcomes and next actions. Repeat original reproduction steps on retest.
- [ ] Link actions, visuals and impressions in the play log. Record stopping point, cause and further checks if incomplete. Mark missing play or inadequate evidence Unverified. Confirmed defects preventing completion fail the relevant mandatory check and block acceptance.

## Art review

- [ ] Match major scenes from `art-plan.md`, design and confirmed references to in-game evidence. Open matching screenshots and action sequences or recordings covering key actions and peak density. Record build, camera, viewport and timestamps. Recapture missing views and mark remaining gaps Unverified.
- [ ] **In-game visuals**. Check [art scores and disqualifiers](../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria) first for placeholders, prototype appearance, severe exposure errors or broken visuals. Inspect 2D contours, texture, seams and anchors or 3D materials, light, contact and occlusion.
- [ ] **3D models**. When the review covers 3D models, read [model review](../../../Templates/style/docs/game/references/game-3d-model-review.md) for initial review and retests. Independently verify each applicable family, including reused models, against `art-plan.md` and the planned checks.
  - Inspect the nearest view, interaction distance, full movement or extreme pose and peak population where applicable. On retest repeat the failing action and dependent checks.
  - For a planned risk or observed defect, use the [guide selection table](../../plan-game/references/3d-model-planning.md#1-select-the-work-by-risk) to read only the relevant guides. Check rigid assembly, deformation or environment joins by asset type. Consult topology and UVs, baking or materials for corresponding surface issues. Use the [modeling sequence](../../../Templates/style/docs/game/references/game-3d-modeling.md) when the responsible stage is unclear.
  - Record the symptom, affected part, scene, reproduction steps and current evidence separately from suspected causes. Require intermediate studies only where the approved plan calls for them. Base formal scores on firsthand in-game evidence and the existing scene rubric. Mark missing required evidence Unverified.
- [ ] Inspect finish, style, asset detail, composition and environment, lighting and materials, animation and feedback, UI and HUD and camera stability by scene. Verify anticipation, nonlinear response, recovery and camera motion over time. Score each dimension independently from locatable evidence without reusing developer scores.
- [ ] Justify exclusions from plans and recalculate each total with applicable weights. Check scene and dimension thresholds and disqualifiers individually. Never round up to pass or average scenes. List failures and retest scenes.
- [ ] **Visual clarity**. Compare [permitted UI](../../../Books/QualityStandards.md#clean-gameplay-visuals) against screenshots by state, including first screen, play, dialogs and results. Flag unrequested overlays.

### Modular environments

For 3D scenes with repeated assemblies, independently follow the [planned route or views](../../plan-game/references/acceptance.md#modular-environment-checks) in the current Web build. Apply the relevant [environment checks](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md) to authored and generated layouts.

- [ ] **Joins.** Inspect a linear run through its end, bends, inside and outside corners, openings, tiled junctions and borders where present. Check for accumulated drift, doubled faces, exposed backs, texture scale changes, flicker and light leaks. Compare intentional reveals and staggered courses with the plan.
- [ ] **Composition.** Check landmark silhouettes at a distance, façade rhythm at play size and close detail where visible. Confirm that variants preserve alignment, routes and sight lines. Look for distracting repeated marks or identical prop clusters. Check the densest view and applicable detail switches against [performance evidence](#browser-performance).
- [ ] **Interaction.** Try passable and blocked points, camera turns and moving parts at joins. Check for snagging, invisible barriers, clipping or gaps. For display scenes inspect the views and manipulations players can access.
- [ ] **Evidence and retest.** Link the scene, camera, lighting, layout or seed, actions and timestamps to current screenshots and sequences. Verify planned sample evidence separately. Apply the existing art dimensions and gameplay criteria. Mark missing required evidence Unverified. On retest revisit the original join and affected uses of the same kit, material or generator.

## Audio review

- [ ] **Firsthand listening**. The reviewer records and listens to actual build output per [listening requirements](../SKILL.md#firsthand-listening). List tracks, events, transitions and loops against `audio-plan.md`, `development-plan.md` and user requests. Cover planned devices, counts and retest paths. Record and listen even for silent games.
- [ ] Start recording before triggers and retain context and tails. Cover ordinary play, peak density, results and applicable mute, resume and restart. Keep each seam or switch within one continuous clip. Verify an entirely silent channel with a known audible signal on the same path to rule out capture failure.
- [ ] Save original audio or recordings with system audio by round in `Tools/Agent/review-game/`. Use tools that deliver sound to the reviewer. In Codex computer use, call `cua.computer.start_audio_recording` and `cua.computer.stop_audio_recording` around actions and play the audio with `nodeRepl.emitAudio`. Playback progress, files or success messages alone cannot establish listening.
- [ ] **In-game audio**. Listen by scene per [audio scores and disqualifiers](../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria). Link each dimension to steps, tracks or events, clips and rationale. Independently verify weights, unrounded totals, thresholds and disqualifiers. Rerecord and listen for missing clips, seams or grounds. Mark remaining gaps Unverified. Confirmed failures block first.
- [ ] Justify exclusions. For intentional silence verify capture, continuous silence and playability without scoring empty dimensions. Separate optional polish.

## Active development time

- [ ] Verify full development scope, version and [timing rules](../../../Books/QualityStandards.md#active-development-time) against [original records](../../implement-game/references/acceptance.md#development-time-log). Standalone local work needs no separate timer. Track independent review outside development time.
- [ ] Cross-check stage times and activities against outputs, builds and test logs. Exclude waiting, pauses and ineffective work by participant, merge overlapping intervals and independently recompute seconds.
- [ ] Report actual time and unverifiable periods for retrospective use. Neither duration nor missing records affects acceptance.

## A. Project, build, and entry point

- [ ] Identify current project or build. Match reused evidence to version and scope.
- [ ] Verify measured Flutter dependency resolution, analysis, existing tests and Web build per [developer testing](../../implement-game/references/acceptance.md).
- [ ] Open the actual Web entry. Check for blank template pages, placeholder text, startup errors and required asset 404s. Verify scripts, assets and page loading under planned `base-href`.
- [ ] Check readiness timing, entry and failure handling. Inspect progress, input isolation and transfer after readiness for loading overlays.
- [ ] **Runtime logs**. Inspect launch through play and exit. Check game and browser errors and warnings, sources and impact. Extend startup-only evidence through exit.

## B. Rules and state

- [ ] Rerun planned seeds, routes and boundaries under actual rules. Record starting state, inputs, thresholds and outcomes.
- [ ] Verify designed outcomes, milestones, pause/resume, save/exit, continue, restart and recovery against state diagrams. Check expected failure, waiting or timeout when idle.
- [ ] Check reset of scores, state, timers and listeners on restart. Test recovery from backgrounding, focus loss and repeated scene transitions as planned.

## C. Controls, layout, and performance

- [ ] Cover keyboard, mouse, touch and controllers selected in `manifest.json` and development plans. Check core actions and applicable focus changes, touch cancellation and controller loss.
- [ ] At planned orientations, browsers and sizes inspect HUD, text, safe areas and touch targets at peak density. Record CSS sizes where required.
- [ ] Check initial load and package size against budget and hardware. For 3D check clipping, terrain and collision boundaries.
- [ ] Verify reduced motion, rapid flashes and other planned accessibility checks.

### Browser performance

Apply the [browser performance standard](../../../Books/QualityStandards.md#browser-performance-comparisons-and-sustained-runs) and complete the [performance report](report-template.md#browser-performance). Independently check raw data for the submitted build and its identified baseline. Reuse matching long runs under the [review procedure](../SKILL.md#review-procedure). Reproduce the peak and recovery path on the submitted build. Do not substitute scripted measurements for firsthand play.

- [ ] **Frame rate.** Verify foreground release, actual 1920×1080 scene targets throughout, VSync-off evidence, cap and frame source per [frame rate requirements](../../../Books/QualityStandards.md#performance-and-runtime-logs). Recompute FPS from total rendered frames and elapsed seconds. Check the default 60 FPS minimum or applicable approved requirement. Reject callbacks, refresh rate or upscaled output as proof. Mark missing proof Unverified.
- [ ] **Browser performance and memory.** Match versions, device, toolchain, browser, backend, presentation path, workload, pixel ratio and windows. Separate changed variables. Check the [developer test records](../../implement-game/references/acceptance.md#browser-performance-tests) for sustained play, the actual late session, restarts and any required extended investigation. Recompute frame intervals, stalls and memory trends by phase. Check interference from collection, screenshots and forced GC. Record regressions even when average FPS improves.
- [ ] **3D optimization order.** For [3D optimization](../../implement-game/references/acceptance.md#3d-optimization-priorities), verify that all applicable P0 techniques were applied or already active and tested. Check evidence for exclusions and reversions. For each P1–P3 change verify the remaining bottleneck after P0 and the measured benefit. Judge issue severity independently of optimization priority.
- [ ] **Rendering quality.** Review the [optimization evidence](../../../Books/QualityStandards.md#rendering-optimization-and-visual-checks) for changed draw calls, allocations and uploads. Compare full-page captures and movement at matching cameras under normal load, peak load and recovery. Check culling seams, LOD transitions, shadows, thin edges, critical cues, HUD clarity and input alignment. Where adaptive scaling applies, verify observed sizes, native share, recovery and stable quality settings. Check gameplay timing across refresh rates and supported fallback paths.
- [ ] **Release and verdict.** Verify performance collection and diagnostic controls are inactive in the distributed build. Check device coverage and planned budgets separately. Treat a confirmed required breach as Fail. Mark missing comparable evidence or required hardware Unverified with retest steps. Report retained-resource evidence separately from process memory growth.

## D. Plugins and assets

- [ ] **Mandatory plugins**. Compare each [required plugin](../../plan-game/references/plugins.md#mandatory-plugins) across `plugin-plan.md`, app `pubspec.yaml`, local copies and resolved paths. Confirm completeness and runtime use per table.

Compare `plugin-plan.md`, `asset-scope` and applicable supplements. Per [asset integration rules](../../implement-game/references/assets.md) check project copies, plugin and app declarations and actual loading.

- [ ] `project/audios/` and `project/arts/` contain only final exports and licenses. Compare contents with packaged assets. Keep sources, stems, previews and debug scripts in `Tools/Agent/`. Verify builds, execution, plans and delivery notes work independently of temporary files or `project/review/`.

| Scope | Integration checks |
| --- | --- |
| `GameInput` | Compare mappings and test every standard UI operation, switching, disconnection and recovery by input. |
| `GameAsset` | Verify packaged images, sprites, fonts, models and scenes, keys, declarations, loading and fallback. |
| [Piskel](../../../Books/thirdParty/piskel.md) frame animation | Match both packaged files to each action. Inspect current-build gameplay sequences for frame order, timing, stable anchors, pixel edges and the loop seam or final pose. Compare contact with the gameplay event. Test interruption, recovery and restart as planned. Editor previews alone cannot establish a pass. |
| [Material2D](../../../Books/thirdParty/material2d.md) lighting | Check Web base, `_engine2d.png` and lit areas. Observe moving lights or compare normals on/off from one camera. Inspect alignment, relief, shading, highlights, overexposure and dense-scene performance in-game beyond tool previews. |
| [DualGridTiles](../../../Books/thirdParty/dualgridtiles.md) maps | Verify ZIP terrain, atlases and decorations. Cross seams, routes and boundaries. Check order, collision, reachability and scrolling. Verify neighboring tiles and traversal after terrain updates. |
| [VegetationStudio terrain](../../../Books/packages/engine3d.md#sample-vegetationstudio-terrain) | Check ground contact at peaks, hollows, slopes and tile edges. Compare gameplay heights to the visible GLB after transforms. Verify grass, props and collision boundaries. |
| [Flutter Scene Editor](../../../Books/thirdParty/flutter-scene-editor.md) scenes | Check edited scenes and dependencies in the Web build. Visit changed landmarks or angles. Verify layout, materials and lighting without missing or duplicated lights. Build and run independently of editor and temporary files. |
| `svg-make` images | In `Tools/Agent/` compare current SVGs, applicable scene mappings, validation and renders with inventory. Check PNG size, edges, plugin copies and live loading. Inspect driven motion, frame anchors and seams over time. |
| `GameXR` | Verify `engine3d` and `GameXR` integration. Check entry, spatial interaction, fallback and performance per mode against [on-device XR requirements](../../plan-game/references/acceptance.md#on-device-xr-testing). Mark missing device evidence Unverified. |
| `GameConfig` | Verify configuration and level JSON, counts, IDs, fields and references. Confirm actual loading and use of planned values. |
| Animated 3D models | Verify [selection](../../plan-game/references/plugins.md#package-selection) and [motion checks](../../plan-game/references/acceptance.md#3d-motion-checks) against current-build sequences. Check travel, seams, foot sliding, intersections, attachments and joint continuity as applicable. |
| `GameAnimation3D` | Apply [plugin checks](../../../Books/packages/GameAnimation3D.md#verification). Inspect retargeting, transitions, masks, event timing and independent actors. Where used, verify foot locks, gaze, reach and full-body constraints, then [dynamic bone collision, settling and ragdoll recovery](../../implement-game/references/acceptance.md#contact-and-dynamics-tests) in play. Compare reduced sampling with full rate where used. Verify restart clears prior poses and markers. |
| `GameAI` | Verify behavior trees, app declarations, loading, node registration and planned observable behavior. |
| [GameLLM](#gamellm) | For games using runtime language models through `game_llm`, verify the approved model features in the browser. |
| `GameAudio` | Check silence per audio review. For music and effects check real gesture unlock, triggers, mute and load fallback separately. Check overlapping loops after restart. Independently document [listening evidence](#audio-review). |
| `GameNet` or confirmed multiplayer solution | Verify signaling, creation, joining, sync, reconnection and exit at target count and environment. Separate local drills and cross-device evidence. |

- [ ] Check sources and licenses for used third-party code, models, fonts, audio and other assets. Keep required license files.
- [ ] Document use and impact of sign-in, payments, user content, external links, third-party SDKs and personal data where applicable.

### GameLLM

Apply only to games using or scheduled to use [GameLLM](../../../Books/packages/GameLLM.md). Check the plugin list, resolved direct dependency and runtime use against `development-plan.md` and any linked `llm-plan.md`.

- [ ] Exercise each player-facing settings dialog. Verify save, cancellation, reload and separation of profiles across games. Check that developer credentials are absent from the app and build, and keys stay out of logs and evidence.
- [ ] Trigger the planned feature in play and verify its visible result. Check the target origin's HTTPS and CORS requirements. Record live provider evidence separately from simulated responses. Mark a required live call Unverified if credentials or access are unavailable.
- [ ] Exercise missing configuration, denied access, timeout and cancellation. Verify responsive controls, the planned fallback or setup path, recovery and no late updates after leaving a scene.
- [ ] For model-driven actions, test invalid arguments, disallowed actions, repeated calls and turn limits. Verify game rules and state changes independently of generated wording.

## E. Metadata and instructions

- [ ] Match name, description and 2D/3D type to `manifest.json` fields `title`, `originalDescription` and `dimension`.
- [ ] **Delivery notes**. Open `project/交付说明.md` and verify scope, launch, self-test arguments, controls and unfinished work per [delivery requirements](../../../Books/QualityStandards.md#delivery-note-requirements).
- [ ] Check gameplay and controls against actual input. Verify cover reference, dimensions and crop.
- [ ] For multilingual plans check key text fits representative viewports.

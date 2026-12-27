# Developer testing

Plan tests by [implementation scope](../SKILL.md#choose-the-implementation-scope). Mark each Developer test passed, Developer test failed, or Unverified with version and evidence. Never infer a pass for missing coverage. [review-game](../../review-game/SKILL.md#verdicts) determines formal results.

Extract feature IDs, prerequisites, actions, thresholds, and evidence from the acceptance table in `development-plan.md` and mandatory criteria in `game-design.md`. Retain original IDs and quality and gameplay thresholds. Use earlier development time requirements for scheduling only. Apply the [game quality standards](../../../Books/QualityStandards.md) to the [required quality checks](../../plan-game/references/acceptance.md#required-quality-checks). Add omitted checks by name to older plans' test coverage. Return changes to approved designs to planning. Record the project version, browser or device, input method, and reproduction steps.

## Development time log

Check scope under [active development time](../../../Books/QualityStandards.md#active-development-time). For full development, [register the workspace](../../../AGENTS.md#temporary-workspace-and-cleanup) and maintain `development-time.md` in `Tools/Agent/implement-game/<development-id>/` with game, scope, and version. Log actual system time immediately at start, pause, resume, phase change, and end. Append when resuming. Continue from records previously staged in `project/review/`, keeping evidence links. Include active planning intervals from `development-plan.md` once. Record the selected total, stage shares, cumulative active seconds, explicit changes and balance. Run `python3 -B "$PLAN_SKILL/scripts/time_budget.py" --manifest "$PROJECT_ROOT/project/plans/manifest.json" --work-used N` with merged active seconds in place of N. Include any authorized work-only additions with `--work-extra`. For Unlimited record usage without a deadline. Close the current interval before interruption or pause. List uncertain intervals as gaps.

| Participant | Start and end including date, seconds, and time zone | Phase and specific work | Excluded intervals and reasons | Output or log location |
| --- | --- | --- | --- | --- |
| <Worker or task ID> | <Start to end> | <Creation, debugging, fix, or verification> | <Times and reason or none> | <Files, screenshots, builds, or test logs> |

Before handoff, verify actual work, subtract interruptions, merge overlapping intervals, and list merged intervals and total seconds. Use timing only for retrospectives. Development duration never determines acceptance. Avoid idle waits, empty repeat runs, and fabricated records.

## Compare in-game visuals

Improve the weakest scene first. Check readability at peak density, edge inputs, and performance regressions. Record actual findings and results.

1. Start at the normal entry point. Capture major scenes, the busiest interface, and key actions at planned camera angles with planned inputs. Preserve complete actions from trigger to finish with continuous frames or recordings.
2. Inspect live captures and continuous footage. Apply [art scoring and disqualification criteria](../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria) per scene, compare references, and self-score each dimension. Where concept art is absent, use approved written specifications and local references. Check the UI state by state and remove unplanned overlays.
3. For each gap, record scene, camera, frame or timestamp, visible problem, and remedy. Address disqualifiers and weak dimensions first. After changing assets, rendering, camera, or animation, recapture with the same view, input, and timing. Retain before/after comparisons and results. Check other scenes and performance for regressions.
4. Rescore after changes. Keep fixing below-standard results within budget. Diagnose stalls and try alternatives. Identify the final version and separate self-assessment from original footage at handoff.

### Modular environment tests

For each affected 3D scene, follow the [planned checks](../../plan-game/references/acceptance.md#modular-environment-checks) from the normal entry. Record build, scene, camera, lighting, route and any seed or layout identifier under the existing checks.

1. Inspect the long run and its end, corners, tiled junctions and transitions in scope. Compare close and overview shots from available angles. Check alignment, intentional joints, shade and texture continuity, and variation at landmark, building and prop scales.
2. Traverse planned openings and seams in both supported directions and try blocked edges. Verify camera clearance and collision against visible boundaries. For display scenes use the available rotations, zooms or fixed views. Capture applicable movement, light changes and detail switches in sequence to expose flicker, leaks and popping.
3. Link views and timestamps to the densest [performance test](#browser-performance-tests). After fixes, repeat the affected route and check other scenes sharing the changed kit, material or generator. Hand off current-build visuals, actions and measurements with reproduction settings.

## In-game audio tests

1. Follow `audio-plan.md` and the acceptance route. Record the actual player mix from the normal entry point. Map tracks, events, key actions, dense mixes, transitions, results, and restarts to timestamps. Include every applicable natural loop seam.
2. Listen back and apply the [audio scoring and disqualification criteria](../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria) per scene. Check disqualifiers and record scores, applicable weights, totals, and reasoning. Mark missing recording or playback Unverified. For intentional silence verify the channel, silence throughout, and playability.
3. Locate defects and adjust production, triggers, or mixing within budget. Record, listen, and score again on the same route. Check related scenes. Keep version, self-assessment, and raw evidence. Independent review requires its own recording and playback.

<a id="2d-materials-and-map-tests"></a>

## 2D asset tests

Test only planned assets. Compare `project/arts/`, GameAsset copies, and final web build files. Verify package keys and real loading from the normal entry. Retain visuals by acceptance ID. Check dense-scene frame rate and resource disposal and reloading after restarts or transitions.

- **[Piskel](../../../Books/thirdParty/piskel.md).** Verify that the packaged PNG and JSON match the planned action, frame order, rectangles and durations. Play at target size over contrasting backgrounds. Capture the trigger, contact and wrap or completion in sequence. Measure pivot drift and event timing against the plan. Check for clipping, shimmer and edge bleed. Interrupt and restart where supported and check that poses and events reset.
- **Material2D.** Move a light or toggle `normalLightingEnabled` temporarily at a fixed angle. Compare relief direction, highlight spread, and shadow detail. Restore planned settings and recapture. Check map alignment, overexposure, and character and HUD readability during camera movement.
- **DualGridTiles.** Traverse varied terrain, decorations, and boundaries on the planned route. Check seams, layer order, movement, and obstacles. For runtime editing, change corners and verify adjacent tiles, collisions, and applicable material updates.

## Rendering optimization

Profile the busiest playable scene and the same scene late in a session. Relate frame spikes to simulation, draw calls per frame, buffer allocation, texture uploads, pixel count, compositing and resource lifetimes. Change one factor at a time where possible. Record the measured benefit, memory cost and visual trade-offs of each retained change.

For 2D, check atlas use, visible tiles and cached static layers. In both dimensions, skip unnecessary work, reuse bounded buffers and release replaced resources. Preserve simulation, effects and entity counts.

### 3D optimization priorities

**P0 includes every technique with either no visual impact or very high potential performance gains.** These priorities describe optimization order only. Reviewers grade issue severity separately.

1. **Complete P0 first.** Apply every applicable P0 technique in scope, even if the baseline meets the frame rate target. Start with the lossless group, then apply the remaining high-impact techniques with the safeguards below. Verify existing implementations in play. Record a concrete reason for each inapplicable or unsupported item. Mark missing verification as Unverified.
2. **Remeasure before escalating.** Compare the complete P0 result with the baseline on the same route at fixed resolution and under shipping settings. If the planned targets hold, stop. Otherwise select only techniques that address a measured remaining bottleneck, preferring P1, then P2, then P3. Skip unrelated techniques and stop once the gap closes.
3. **Verify each change.** Compare matching views and motion under normal load, peak load and recovery. Keep demonstrated gains that preserve [visual quality](../../../Books/QualityStandards.md#rendering-optimization-and-visual-checks), gameplay and resource budgets. Adjust or revert ineffective or harmful changes and retest. Hand off each P0 outcome and each attempted P1–P3 change with its reason, before/after measurements and visual evidence or the reason evidence is unavailable.

#### P0 — Apply all applicable techniques

The first eight techniques should preserve the rendered result. Check the actual release backend and asset loader before relying on engine features.

| Technique | Application and checks |
| --- | --- |
| Frustum culling | Cull outside each camera's view before expensive visual updates. Include animated bounds, shadow casters and other active views. |
| GPU instancing | Share repeated meshes and instance compatible copies. Check draw calls, transforms, materials and per-instance state. |
| Static batching | Batch by material and spatial cell to retain culling. Preserve seams, silhouettes, transparency order and collision. Keep dynamic and destructible parts separate. |
| Resource lifetime | Release replaced meshes, textures, listeners and timers on transitions and restarts. Verify live counts return to the expected range. |
| Per-frame work | Reuse bounded buffers and scratch space. Avoid redundant updates and uploads. Check allocations and frame spikes late in play. |
| Lossless GLB optimization | Deduplicate equivalent data and remove proven unused data. Preserve named nodes, sockets, skins, clips and runtime references. Verify loading and playback without quantization or simplification. |
| Web presentation | For costly single-view WebGPU uploads compare [SceneHost](../../../Books/packages/engine3d.md#public-api) `flutterCanvas` and `domCanvas`. Keep Flutter composition for multiple views or dependent filters. Verify the active backend, WebGL 2 fallback, input alignment and full-page captures including HUD. |
| Occlusion culling | Skip only fully hidden geometry when reliable occluders exist. Render uncertain cases. Test moving cameras, opening doors, disocclusion and the cost of visibility tests. |

The following three also belong to P0 for their very high potential gains. Protect visible detail when applying them.

| Technique | Application and checks |
| --- | --- |
| Baked lighting and cached shadows | For static lighting compare baked vertex occlusion, lightmaps or cached static shadows with real-time costs. Check texture memory, invalidate caches on light or caster changes and avoid double lighting. Preserve moving shadows, ground contact and material detail. |
| Level of detail (LOD) | For models seen at different sizes, select detail by projected size. Keep full detail up close. Check silhouettes, materials, animation and switching during camera movement. Prevent popping and repeated switching near thresholds. |
| Adaptive resolution | Check inherited hosts and overrides. Keep [template defaults](../../../Books/packages/engine3d.md#public-api) unless the design specifies otherwise. With `maxFrameRate: null` rendering is uncapped and adaptation targets 60 FPS. Scale only 3D width and height from 70% to 100% as load requires. Preserve native HUD, input alignment, lighting and quality settings. Check blur, oscillation, reallocations and gradual recovery. Verify simulation, input and timers across refresh rates including above 60 Hz where available. Keep the fixed benchmark at actual 1920×1080 throughout. |

#### P1–P3 — Select by remaining bottleneck

| Priority | Technique and trigger | Verification |
| --- | --- | --- |
| P1 | Merge compatible materials or atlas textures for excessive material switches and draw calls. | Check sampling, mip seams, tiling and transparency. |
| P1 | Set texture size and GPU memory budgets for memory or upload pressure. | Match visible detail to screen coverage and inspect close-ups. |
| P1 | Allocate triangle budgets by screen coverage and reuse when geometry dominates frame cost. | Protect focal silhouettes, joints and near-camera detail. |
| P1 | Evaluate KTX2 / Basis for texture memory, bandwidth or loading pressure. | Verify runtime format support, fallback, memory, normal maps, gradients and alpha edges. |
| P2 | Evaluate Meshopt for large mesh transfers or slow loading. | Check decoder support, transfer size, decode time, precision and peak memory. Measure frame rate separately. |
| P2 | Compare Draco as an alternative when geometry dominates download size. | Verify runtime decoding, startup cost and quantization error on the same meshes. |
| P2 | Optimize bones and skin weights when skinning dominates. | Check joint deformation, attachments and full action sequences. |
| P2 | If profiling shows costly crowd poses, compare distant actors at full rate and a measured [visual sampling interval](#distant-actor-sampling). | Preserve simulation, hit timing, markers and feedback. Check motion continuity and transitions between distances. |
| P3 | Use automatic mesh simplification only for persistent geometry bottlenecks after safer options. | Preserve originals. Compare silhouettes, UVs, normals and deformation at gameplay distances. |

### Contact and dynamics tests

For [IK, secondary motion and falls](../../../Books/packages/GameAnimation3D.md#constraints-and-dynamics), save matching playback with corrections on and off. Measure end-point error, support slip, maximum collision penetration and settling time against the plan. Check pose continuity at contact changes, reversals, hits, recovery, pause and respawn. Compare 30, 60 and 120 Hz and a long frame with the same inputs. Measure solver time and actor counts before changing iteration limits or sampling.

### Distant actor sampling

For [GameAnimation3D](../../../Books/packages/GameAnimation3D.md#motion-contracts), baseline `graph.sampleInterval = 0` and only increase the interval in seconds for distant actors with a measured benefit. Keep nearby and contact-critical poses at full rate. Continue calling `rig.apply(graph.advance(dt))` once per simulation step. A skipped sample returns `null` and leaves the previous pose visible while clocks and markers advance. For an immediate refresh on approach use `force: true` in that step's existing `advance` call.

Replay the same inputs at equal actor count, camera path and load. Compare pose cost and frame times, marker counts and timestamps, hits and feedback. Inspect [approach, retreat and interruption](../../plan-game/references/acceptance.md#3d-motion-checks) at normal speed and frame by frame. Revert the change if motion degrades or the gain does not hold.

## Browser performance tests

Run both tests in the [browser performance standard](../../../Books/QualityStandards.md#browser-performance-comparisons-and-sustained-runs). Follow the plan for devices, budgets and any longer routes.

1. **Prepare comparable builds.** Record baseline and candidate build IDs, toolchain, release flags, active backend and presentation mode. Serve each over HTTP. Run sequentially in an isolated foreground tab on the same device with the same cache policy, warm-up, seed where available, input route, camera and load. Capture the original deployed build separately if its toolchain differs.
2. **Measure the fixed benchmark.** Verify VSync is off and actual scene dimensions stay at 1920×1080 throughout. For Chromium, check effective launch arguments such as `--disable-gpu-vsync` and `--disable-frame-rate-limit` and verify the resulting behavior. Record the render targets and any override such as `adaptiveResolution: false`. Save timestamped frame records and route boundaries. Count each rendered frame once across layers. Label submission-only counts and browser animation callbacks separately.
3. **Measure the shipped configuration.** Restore normal browser scheduling and production settings. Run the planned continuous comparison, default 10 minutes per build. Include real movement and peak actions, late play, load relief, transitions and restarts. A stationary camera run can isolate costs but cannot cover moving gameplay. Log CSS viewport, device pixel ratio, actual 3D sizes and frame counts per size. Recheck representative scenes at high density and test supported fallback paths.
4. **Collect low-overhead evidence.** Use external collection. Save raw frame times and sample memory at a fixed low rate, for example every 10 seconds. Identify the tab's renderer and shared GPU processes, sampling method and units. Mark unavailable counters. Tag screenshots, recordings, backgrounding and other disturbances. Repeat contaminated segments in a clean run and retain the original. Verify release builds omit diagnostics, history, forced GC and performance uploads. Exercise any diagnostic switches against the release build to confirm they stay inactive.
5. **Investigate degradation.** On suspected leaks or progressive stalls, run the extended test for at least 30 minutes. Repeat comparable peaks, idle recovery and restarts. Compare retained objects, resource counts and memory floors at matching checkpoints. Correlate stalls with allocation, GC, uploads and GPU process activity. Isolate forced GC, heap snapshots and tracing from ordinary measurements. Compare monitoring on and off on the same route to quantify observer overhead. A rising RSS or a stable JS heap alone cannot establish or exclude a leak.
6. **Hand off the comparison.** Provide raw records and calculations for the [performance report](../../review-game/references/report-template.md#browser-performance), including before/after values, phase breakdown, visual evidence, unresolved regressions and missing devices. Recheck after fixes on the final build. Keep instrumentation outside the distributed app.

## Integration testing and delivery

For XR, collect evidence per mode under [on-device XR testing](../../plan-game/references/acceptance.md#on-device-xr-testing). List devices, access requirements, and entry and exit methods in the run and controls sections of delivery notes.

1. **Project and assets.** Verify each [mandatory plugin](../../plan-game/references/plugins.md#mandatory-plugins) against the list, dependencies, resolved paths, and usage. In `project/game/` run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build web`. Open the built page. Check key paths, download and startup failures, and actual loading of applicable configuration, audio, art, scenes, and AI. Run planned browser-dependent tests.
2. **Playability and state.** Complete the loop through the actual entry. Compare actions, feedback, and transitions to the state diagram, including supported results, restart, save and exit, or continue. Cover planned inputs, viewports, difficulty paths, pause/resume, failure recovery, and performance budgets. For 3D check terrain boundaries, camera, movement, and lighting. For multiplayer test hosting, joining, synchronization, disconnection, and recovery. Specify same-machine and cross-device coverage. Log listening results against the scene or event checks.
3. **Logs and performance.** Start logging before opening the page. Complete the [browser performance tests](#browser-performance-tests) on the polished build. Check errors and warnings after normal exit against the [runtime requirements](../../../Books/QualityStandards.md#performance-and-runtime-logs). Explain missing measurements and retest methods.
4. **Fixes and regression.** Link failures to acceptance IDs or check names with reproduction conditions and observed results. Fix assets, configuration, or code. Repeat affected checks, then run another integrated playtest. Recapture affected visuals, audio, or performance evidence. List specific unverified items and unavailable environments or devices.
5. **Delivery.** Check `project/交付说明.md` against this implementation and the [delivery notes specification](../../../Books/QualityStandards.md#delivery-note-requirements). Update inherited instructions for remakes. Hand off the app entry point, major outputs, raw scene evidence, applicable development time records, and other evidence organized by criterion. Keep detailed records outside delivery notes.

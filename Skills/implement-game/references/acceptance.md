# Developer testing

Plan tests by [implementation scope](../SKILL.md#choose-the-implementation-scope). Mark each Developer test passed, Developer test failed, or Unverified with version and evidence. Never infer a pass for missing coverage. [review-game](../../review-game/SKILL.md#verdicts) determines formal results.

Extract feature IDs, prerequisites, actions, thresholds, and evidence from the acceptance table in `development-plan.md` and mandatory criteria in `game-design.md`. Retain original IDs and quality and gameplay thresholds. Use earlier development time requirements for scheduling only. Apply the [game quality standards](../../../Books/QualityStandards.md) to the [required quality checks](../../plan-game/references/acceptance.md#required-quality-checks). Add omitted checks by name to older plans' test coverage. Return changes to approved designs to planning. Record the project version, browser or device, input method, and reproduction steps.

## Development time log

Check scope under [active development time](../../../Books/QualityStandards.md#active-development-time). For full development, [register the workspace](../../../AGENTS.md#temporary-workspace-and-cleanup) and maintain `development-time.md` in `Tools/Agent/implement-game/<development-id>/` with game, scope, and version. Log actual system time immediately at start, pause, resume, phase change, and end. Append when resuming. Continue from records previously staged in `project/review/`, keeping evidence links. Record initial budget, explicit user extensions, and remaining seconds. Close the current interval before interruption or pause. List uncertain intervals as gaps.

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

## In-game audio tests

1. Follow `audio-plan.md` and the acceptance route. Record the actual player mix from the normal entry point. Map tracks, events, key actions, dense mixes, transitions, results, and restarts to timestamps. Include every applicable natural loop seam.
2. Listen back and apply the [audio scoring and disqualification criteria](../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria) per scene. Check disqualifiers and record scores, applicable weights, totals, and reasoning. Mark missing recording or playback Unverified. For intentional silence verify the channel, silence throughout, and playability.
3. Locate defects and adjust production, triggers, or mixing within budget. Record, listen, and score again on the same route. Check related scenes. Keep version, self-assessment, and raw evidence. Independent review requires its own recording and playback.

### 2D materials and map tests

Test only planned assets. Compare `project/arts/`, GameAsset copies, and final web build files. Verify package keys and real loading from the normal entry. Retain visuals by acceptance ID. Check dense-scene frame rate and resource disposal and reloading after restarts or transitions.

- **Material2D.** Move a light or toggle `normalLightingEnabled` temporarily at a fixed angle. Compare relief direction, highlight spread, and shadow detail. Restore planned settings and recapture. Check map alignment, overexposure, and character and HUD readability during camera movement.
- **DualGridTiles.** Traverse varied terrain, decorations, and boundaries on the planned route. Check seams, layer order, movement, and obstacles. For runtime editing, change corners and verify adjacent tiles, collisions, and applicable material updates.

## Rendering optimization

Profile the busiest playable scene and the same scene late in a session. Relate frame spikes to simulation, draw calls per frame, buffer allocation, texture uploads, pixel count, compositing and resource lifetimes. Change one factor at a time where possible. Record the measured benefit, memory cost and visual trade-offs of each retained change.

- **Static batching and instancing.** Batch compatible static geometry by material and spatial cell to retain frustum culling. Share repeated meshes and instance identical parts. Preserve seams, silhouettes, transparency order, collision and destructible parts. For 2D, check atlas use, visible tiles and cached static layers.
- **Lighting.** Compare baked vertex occlusion or lightmaps and cached static shadows against real-time costs. Check texture memory and invalidate caches when lights or casters change. Preserve moving shadows, contact, material detail and readability. Avoid applying the same lighting twice.
- **Per-frame work.** Cull before expensive updates where safe. Reuse bounded buffers and scratch space. Release replaced meshes, textures, listeners and timers on transitions and restarts. Verify live counts return to the expected range. Preserve simulation, effects and entity counts.
- **3D presentation.** Check the actual backend. For a single WebGPU view with costly full-frame uploads, compare [SceneHost](../../../Books/packages/engine3d.md#public-api) with `flutterCanvas` and `domCanvas`. Keep Flutter composition for multi-view or dependent Flutter filters. Test WebGL 2 fallback, input alignment and complete browser captures including HUD. A browser exposing WebGPU alone does not prove the active backend.
- **Frame pacing and resolution.** Check inherited hosts and explicit overrides. Keep the [3D template defaults](../../../Books/packages/engine3d.md#public-api) unless the design calls for a change. With `maxFrameRate: null` the host does not cap rendering. Adaptive resolution targets 60 FPS and scales each 3D axis from 70% to 100% of base with gradual recovery. Keep HUD, input, lighting and quality tiers stable. Check scale changes for oscillation, reallocation spikes and blur. Compare simulation speed, input and timers at different refresh rates, including above 60 Hz where available.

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

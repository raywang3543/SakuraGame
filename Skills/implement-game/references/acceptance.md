# Developer testing

Plan tests by [implementation scope](../SKILL.md#choose-the-implementation-scope). Mark each Developer test passed, Developer test failed, or Unverified with version and evidence. Never infer a pass for missing coverage. [review-game](../../review-game/SKILL.md#verdicts) determines formal results.

Extract feature IDs, prerequisites, actions, thresholds, and evidence from the acceptance table in `development-plan.md` and mandatory criteria in `game-design.md`. Retain original IDs and quality and gameplay thresholds. Use earlier development time requirements for scheduling only. Apply the [game quality standards](../../../Books/品质准则.md) to the [required quality checks](../../plan-game/references/acceptance.md#required-quality-checks). Add omitted checks by name to older plans' test coverage. Return changes to approved designs to planning. Record the project version, browser or device, input method, and reproduction steps.

## Development time log

Check scope under [active development time](../../../Books/品质准则.md#有效开发时长). For full development, [register the workspace](../../../AGENTS.md#temporary-workspace-and-cleanup) and maintain `development-time.md` in `Tools/Agent/implement-game/<development-id>/` with game, scope, and version. Log actual system time immediately at start, pause, resume, phase change, and end. Append when resuming. Continue from records previously staged in `project/review/`, keeping evidence links. Record initial budget, explicit user extensions, and remaining seconds. Close the current interval before interruption or pause. List uncertain intervals as gaps.

| Participant | Start and end including date, seconds, and time zone | Phase and specific work | Excluded intervals and reasons | Output or log location |
| --- | --- | --- | --- | --- |
| <Worker or task ID> | <Start to end> | <Creation, debugging, fix, or verification> | <Times and reason or none> | <Files, screenshots, builds, or test logs> |

Before handoff, verify actual work, subtract interruptions, merge overlapping intervals, and list merged intervals and total seconds. Use timing only for retrospectives. Development duration never determines acceptance. Avoid idle waits, empty repeat runs, and fabricated records.

## Compare in-game visuals

Improve the weakest scene first. Check readability at peak density, edge inputs, and performance regressions. Record actual findings and results.

1. Start at the normal entry point. Capture major scenes, the busiest interface, and key actions at planned camera angles with planned inputs. Preserve complete actions from trigger to finish with continuous frames or recordings.
2. Inspect live captures and continuous footage. Apply [art scoring and disqualification criteria](../../../Books/品质准则.md#美术评分与否决条件) per scene, compare references, and self-score each dimension. Where concept art is absent, use approved written specifications and local references. Check the UI state by state and remove unplanned overlays.
3. For each gap, record scene, camera, frame or timestamp, visible problem, and remedy. Address disqualifiers and weak dimensions first. After changing assets, rendering, camera, or animation, recapture with the same view, input, and timing. Retain before/after comparisons and results. Check other scenes and performance for regressions.
4. Rescore after changes. Keep fixing below-standard results within budget. Diagnose stalls and try alternatives. Identify the final version and separate self-assessment from original footage at handoff.

## In-game audio tests

1. Follow `audio-plan.md` and the acceptance route. Record the actual player mix from the normal entry point. Map tracks, events, key actions, dense mixes, transitions, results, and restarts to timestamps. Include every applicable natural loop seam.
2. Listen back and apply the [audio scoring and disqualification criteria](../../../Books/品质准则.md#音频评分与否决条件) per scene. Check disqualifiers and record scores, applicable weights, totals, and reasoning. Mark missing recording or playback Unverified. For intentional silence verify the channel, silence throughout, and playability.
3. Locate defects and adjust production, triggers, or mixing within budget. Record, listen, and score again on the same route. Check related scenes. Keep version, self-assessment, and raw evidence. Independent review requires its own recording and playback.

### 2D materials and map tests

Test only planned assets. Compare `project/arts/`, GameAsset copies, and final web build files. Verify package keys and real loading from the normal entry. Retain visuals by acceptance ID. Check dense-scene frame rate and resource disposal and reloading after restarts or transitions.

- **Material2D.** Move a light or toggle `normalLightingEnabled` temporarily at a fixed angle. Compare relief direction, highlight spread, and shadow detail. Restore planned settings and recapture. Check map alignment, overexposure, and character and HUD readability during camera movement.
- **DualGridTiles.** Traverse varied terrain, decorations, and boundaries on the planned route. Check seams, layer order, movement, and obstacles. For runtime editing, change corners and verify adjacent tiles, collisions, and applicable material updates.

## Integration testing and delivery

For XR, collect evidence per mode under [on-device XR testing](../../plan-game/references/acceptance.md#on-device-xr-testing). List devices, access requirements, and entry and exit methods in the run and controls sections of delivery notes.

1. **Project and assets.** Verify each [mandatory plugin](../../plan-game/references/plugins.md#mandatory-plugins) against the list, dependencies, resolved paths, and usage. In `project/game/` run `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build web`. Open the built page. Check key paths, download and startup failures, and actual loading of applicable configuration, audio, art, scenes, and AI. Run planned browser-dependent tests.
2. **Playability and state.** Complete the loop through the actual entry. Compare actions, feedback, and transitions to the state diagram, including supported results, restart, save and exit, or continue. Cover planned inputs, viewports, difficulty paths, pause/resume, failure recovery, and performance budgets. For 3D check terrain boundaries, camera, movement, and lighting. For multiplayer test hosting, joining, synchronization, disconnection, and recovery. Specify same-machine and cross-device coverage. Log listening results against the scene or event checks.
3. **Logs and performance.** Collect [performance and runtime evidence](../../../Books/品质准则.md#性能与运行日志) on the polished build. Start logging before opening the page. Check errors and warnings after normal exit. Capture complete frame records for the planned route, preserving conditions, frame count, duration, and calculations. Explain missing measurements and retest methods.
4. **Fixes and regression.** Link failures to acceptance IDs or check names with reproduction conditions and observed results. Fix assets, configuration, or code. Repeat affected checks, then run another integrated playtest. Recapture affected visuals, audio, or performance evidence. List specific unverified items and unavailable environments or devices.
5. **Delivery.** Check `project/交付说明.md` against this implementation and the [delivery notes specification](../../../Books/品质准则.md#交付说明规范). Update inherited instructions for remakes. Hand off the app entry point, major outputs, raw scene evidence, applicable development time records, and other evidence organized by criterion. Keep detailed records outside delivery notes.

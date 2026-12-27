# Acceptance design and implementation handoff

## Mandatory acceptance and state tests

In the Mandatory acceptance section of `game-design.md`, list 3–5 rows with columns for check, feature and threshold. Use IDs such as `AC-01` and the `F-xx` feature IDs shared by design and development.

Tag modules with feature IDs in the implementation section of `development-plan.md`. Expand each check into five columns covering check/feature, prerequisites, actions or commands, pass criteria and planned evidence. Use `AC-01/F-01, F-02` in the first column to match the design. Mark the plan Pending verification. Choose relevant tests and specify actual devices, dimensions, scenes and units for thresholds. List additional engineering, rule, browser and hands-on tests separately as needed.

## Required quality checks

Below the mandatory table in `game-design.md`, list the checks required by the [game quality standards](../../../Books/QualityStandards.md). All must pass in addition to the 3–5 gameplay and input checks. Reference existing `AC-xx` IDs where covered and use the names below elsewhere. Use the same five columns in `development-plan.md` to specify actions, criteria and evidence for this game.

| Check | Planning decisions |
| --- | --- |
| In-game visuals | Review art first. List all major scenes, camera angles, key actions and capture times. Reference comparison points and available concept IDs in `art-plan.md`. Specify screenshots and sequences or recordings. Define the basis for each scene's [art scores and disqualifiers](../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria). |
| In-game audio | Plan recording and listening routes by scene per [audio acceptance](audio-planning.md#audio-acceptance). List relevant dimensions, scoring criteria, disqualifiers and ways to verify intentional silence. |
| Mandatory plugins | Check each [required plugin](plugins.md#mandatory-plugins) in the list, project dependencies and runtime. |
| Visual clarity | List permitted UI and its rationale by state. Inspect the first screen, gameplay, pause and results as applicable. |
| Runtime logs | Specify actions from startup through normal exit, log sources and error checks. |
| Frame rate | Plan the [fixed-resolution benchmark](../../../Books/QualityStandards.md#performance-and-runtime-logs). Specify hardware, browser, actual render size, VSync verification, frame counter, cap, route and duration. Keep the FPS pass threshold separate from the rendering cap and resolution target. |
| Browser performance and memory | Plan the [release comparison and sustained run](../../../Books/QualityStandards.md#browser-performance-comparisons-and-sustained-runs). Name the baseline, target devices, backends, pixel ratios, reproducible workload, late-session and restart checkpoints, frame-time and memory budgets, sampling methods and release diagnostics checks. Specify same-camera visuals at peak load and recovery. Allow time for a longer run if degradation is suspected. |
| Delivery notes | Schedule [delivery notes](../../../Books/QualityStandards.md#delivery-note-requirements) during implementation. Verify entry points, self-test parameters and controls against actual behavior at review. |

## Select checks by gameplay and platform

Require the corresponding checks for every tool, action and platform in scope. Verify actual asset loading in the Web build and collect visual and performance evidence in the busiest scenes as planned. Include [modular environment checks](#modular-environment-checks) and [motion checks](#3d-motion-checks) for applicable 3D scenes and models.

- **2D frame animation**. For [Piskel and other frame sequences](art-references.md#2d-frame-animation), specify the trigger, playback speed, planted foot or pivot, contact event and expected loop seam or final pose. Define acceptable drift and timing error at gameplay scale. Include interruption, recovery and restart where applicable. Require current-build frame sequences or video.
- **Material2D lighting**. For [packed textures](art-references.md#2d-material-and-lighting-requirements), specify lit surfaces, camera, expected shading, relief direction and highlight extent before and after lighting changes. With fixed lights, compare normal mapping on and off from one angle. Check alignment, overexposure and target readability.
- **DualGridTiles maps**. For [map bundles](art-references.md#2d-tilemap-requirements), specify a route across terrain seams, decorations and boundaries. Identify passable and blocked locations. Include expected visuals and collisions after applicable terrain changes.
- **UI coverage**. Require the [UI control mapping](plan-contract.md#ui-control-mappings). Play separately with each input from question 9 for standard screens and [each mode's input combination](#on-device-xr-testing) for XR. Start at the corresponding entry, perform every action in its column and check every expected result. Record screen, action and input for retesting whenever an action is unreachable, inactive or needs an unspecified input.
- **Project and runtime**. Plan Flutter analysis, Web builds, startup error checks, asset 404 checks and dependency checks. Confirm handling of template titles, prompts and assets. Identify the version and coverage of existing evidence.
- **Rules, balance and solvability**. Specify fixed seeds or starting states and inputs. Where relevant compare skilled, weaker and idle runs using real rules and player-visible information. Require the skilled run to achieve a real goal. Specify how weaker inputs expose difficulty. For required idle failure, consider an upper bound of `2500` ticks, convert to the game's timing and state the actual threshold. Respect locked outcomes for open-ended play, safe timeouts and reachable endless milestones. For guaranteed solutions define generation constraints, search limits, failure handling and seed coverage, initially 20–50 seeds if useful.
- **Real-time controls and state**. For readable states list test steps and results (check, pass status, details) under the acceptance ID. Count multiple assertions under one ID once. Always provide repeatable browser steps and visual evidence by scene. Retest fixes. Specify readiness, inputs, capture timing and expected state. Cover focus loss, touch cancellation, repeat inputs, restart and load failures as applicable. In real-time 3D capture movement or combat in sequence, initially 3–4 frames about 100 ms apart. Check clipping, bounds, nonfinite coordinates, animation jumps, ground contact and camera continuity. Define motion metrics and thresholds for rigged characters.
- **Viewport and legibility**. List test sizes for target orientations and devices. A portrait baseline of 390×844 can test peak density, HUD, safe areas, touch targets and key text. Fill the usable viewport with gameplay. Lightweight games can target first input within about one second of visual readiness and comprehension within three seconds. Heavy games need real progress, input isolation until ready, an explicit start and overlay removal on start.
- **Assets, audiovisuals and accessibility**. Check paths, licenses and fallbacks. Inspect lighting, animation, materials, feedback and camera in relevant gameplay frames. Check reduced motion, rapid full-screen flashes, muted play and Web audio activation by gesture. Check for overlapping loops after restart. Separate browser automation evidence from findings requiring device touch, listening and hands-on play.
- **LAN**. Define room creation and joining, player count, host and guest views, authority and synchronization. Verify reconnection, exit and host departure. Multiple tabs on one machine alone cannot demonstrate cross-device LAN play.

## Modular environment checks

Under existing visual, gameplay and performance checks in `development-plan.md`, use the [scene plan](art-references.md#3d-environment-requirements) to define a reproducible inspection per affected scene. Include only applicable cases.

- **Before expansion.** For new or changed kits and layouts, name the [sample assembly](../../../Templates/style/docs/game/references/game-3d-environment-modeling.md#test-a-standard-room-or-representative-section), variant swaps and expected alignment, openings and material continuity. Specify any intermediate evidence needed.
- **In play.** Name the start, camera, light, route or view sequence, and seed or saved layout for generated scenes. Include a long run, bend or corner, a four-panel junction and a border where present. Define expected sight lines, intentional joints and accessible or blocked points. For a display model use available player views and interactions.
- **Evidence.** Require current-build views and action frames or recordings showing continuous joins without unintended gaps, flicker, leaks or clipping. Link the densest view and applicable detail transitions to the performance route. Identify the landmarks and variation that should remain readable at play size.

## 3D motion checks

For each relevant feature, specify the actor, input sequence, camera, load, expected phase or timing and evidence in the existing acceptance table. A simple transform or loop needs checks for its travel, seam and contacts as applicable. For more complex actions follow the [animation guide](../../../Templates/style/docs/game/references/game-3d-animation.md) and [GameAnimation3D verification](../../../Books/packages/GameAnimation3D.md#verification) where selected.

| Exercise | What must hold |
| --- | --- |
| Start, accelerate, turn, stop and cross a loop seam | Check grounded feet relative to the support surface. Set a maximum drift in world units or screen pixels for the planted phase. No unintended slide, hovering, penetration, alternating idle frames or joint snaps. |
| Combine movement with aiming or an attack, interrupt at peak reach and recover | The correct state wins. Check masked joints, additive drift, clothing and grip through the transition. Test reachable and unreachable IK targets. Preserve bone lengths and bend direction without popping. |
| Retarget and compare the reference pose and a full stride | Verify target link lengths, grip, facing and a single source of travel |
| Cross slopes and steps, stop at an edge and enter swing | Check sole contact, planted drift, knee direction, normal alignment and release when no support is found |
| Track a moving target and extend a chain through maximum reach | Check gaze limits, FABRIK or CCD residual, elbow direction, joint limits and continuity on return |
| Reach with both hands while feet support the body | Check simultaneous full-body targets, root travel and compromise when one goal moves out of range |
| Turn, crouch and stop with dynamic hair, cloth strips or accessories | Inspect lag, recovery, joint length and collider penetration at each planned frame rate and after teleport |
| Trigger a ragdoll and recover, then interrupt recovery | Check impulse direction, ground contact, joint limits, blend continuity and reset without stale velocity |
| Drive two actors independently, pause, resume and restart | Changing one actor leaves the other unchanged. Clocks follow the pause rules. A new round starts with the intended pose and no stale callbacks or duplicated markers. |
| Compare full and reduced sampling on the same route where supported | Specify distance bands, sampling intervals and marker times or simulation steps. Confirm identical event order, counts and hit outcomes. Inspect approach and retreat for visible jumps and late feedback. |

Capture the current Web build from the gameplay camera. Include consecutive frames around contact and interruption or a recording that resolves them. Pair event traces with the same inputs and timestamps. A coarse burst alone can miss a one-frame defect. Mark missing required evidence Unverified.

## On-device XR testing

With [GameXR](../../../Books/packages/GameXR.md#regression-and-device-checks), require the relevant checks below. Map feature IDs by mode and specify target hardware, browser, steps, thresholds and evidence in the development plan. Verify each mode separately, including standard 3D when selected.

- **Entry and exit**. Enter deliberately from the official page. Test unsupported devices, permission denial, tracking loss and recovery, repeated entry and exit, and resource release. Failure or exit must return to a usable page. Use trusted HTTPS across devices for WebXR and test WebView separately if supported.
- **Spatial interaction**. Complete the loop and UI operations with each mode's inputs. Check landscape eye alignment, rotation, recentering and pause/resume for mobile stereo. Check stereo submission, view tracking and inputs on headsets. Verify passthrough compositing for AR/MR and real surface hits for MR and applicable AR. Check placement and stability of anchors where used.
- **Performance and evidence**. Define effective frame rate targets, routes and durations per mode. Record actual view sizes, submitted frames, elapsed time and drops. Count a stereo pair once. Retain device records, logs and on-device visuals. Evaluate XR separately from the [general frame rate baseline](../../../Books/QualityStandards.md#performance-and-runtime-logs). Mark checks Unverified without target devices or valid measurements. Browser or simulated sessions support only what they cover.

## Playable ads

Plan only on explicit request. Default to portrait Web. Show playable action on frame one with immediate touch feedback. Point tutorial gestures at real targets, dismiss on first action and optionally restore when idle. Typically use 3–8 short levels with early success, rising pressure and a final mechanic change. Connect actual end states to results, separate the call to action from replay and reserve a corner for the container's close control.

Cover frame one, tutorial, difficulty curve, results and call to action, audio and runtime constraints, and HUD and scaling. If scoring is required, use 0–2 per category with no zero and at least 10/12 overall. List public distribution, external links and extra packaging as follow-ups.

## Hand off to implementation

Plan parallel rule/UI scaffolding and asset preparation, then integration, in-game comparisons and polish, tests and fixes. Consider a limited graybox for uncertain rules or generation. Recheck visuals and performance on the polished version. Hand off every permission, asset substitution, plugin and environment gap.

- **Schedule**. Use [question 10 and the stage percentages](../../../Books/QualityStandards.md#active-development-time) for milestones. Reserve time for polish, regression and independent review. Report any conflict with mandatory test durations. Development duration is outside mandatory acceptance.
- **Severity and fixes**. P0 affects execution or violates mandatory acceptance, including art, audio or plugin requirements. P1 affects experience, legibility or difficulty. P2 covers local polish. Prioritize P0 and in-scope P1. Reassess mechanics, assets or technology for recurring issues. Keep thresholds and document remaining problems and reasons.
- **Evidence**. Follow the [required quality checks](#required-quality-checks) and separately list applicable fixed-input records. Plan a `1280×720` cover captured during play. Define cropping or padding for portrait while keeping targets visible. Identify versions and coverage for existing evidence. Enter actual results and outstanding issues after implementation.

Mark all planned items Pending verification. Record [developer test evidence](../../implement-game/references/acceptance.md) during implementation. [review-game](../../review-game/SKILL.md#verdicts) independently determines formal acceptance.

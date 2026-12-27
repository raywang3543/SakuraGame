# Game quality standards

These standards apply to full development cycles for new games, remakes and existing projects. For isolated changes, test the affected areas. Formal acceptance still covers every applicable requirement. Use [active development time](#active-development-time) to track the AI development budget and review how it was spent. All other checks are mandatory. Select the rules that fit the game's dimensionality and gameplay. Specify target scenes and pass criteria in the plan. Base implementation and acceptance on in-game evidence from the current build. Check any requirements omitted from older plans and retain stricter requirements already agreed on. Document the scope and basis of any exceptions the user explicitly requests.

## Commercial-quality gameplay visuals

In-game art takes top priority in reviews. Even a small game should look good enough to showcase in public gameplay footage alongside leading commercial titles in its genre. Never ship the engine's default gray UI, untextured solid-color blockouts or default checkerboard floors. Avoid crushed blacks in backlit areas and large patches of blown highlights.

| Check | What players should see through the gameplay camera |
| --- | --- |
| Visual hierarchy | Subjects, goals, obstacles and backgrounds are easy to distinguish. Characters, foreground props and UI share consistent colors, materials and detail. Key states remain legible even in the busiest moments. |
| 2D visuals | Silhouettes, tonal steps, textures and depth match the art direction. Edges stay clean at scale, animation pivots stay fixed and tiles and loops join without visible jumps. |
| 3D visuals | Materials distinguish major objects, lighting conveys depth and characters make natural ground contact. Camera moves keep subjects visible. Silhouettes and landmarks remain legible as lighting changes. |
| Action feedback | Core actions have clear anticipation, response and follow-through. Choose nonlinear feedback such as easing, bounce or changes in tempo to suit each action. The result should be clear across consecutive frames. |

Minimalist, pixel art and low-poly styles can convey quality through restrained palettes, precise outlines, faceted shading and timing. Judge the work in its chosen style. Replace prototype placeholders before delivery. Follow the [visual review rubric](../Templates/style/docs/game/references/review-rubric.md). Check stills using in-game screenshots of the same scene and motion and camera work using frame sequences or recordings. Use concept art only for comparison.

## Art scoring and disqualification criteria

Review each major scene separately. Cover the planned viewpoints, key actions and most information-dense states. Compare each item with `art-plan.md`, approved images or descriptions and local references. Cite current-build screenshots from matching angles and frame sequences or recordings of actions. Describe observations, deviations and reasons for each score and deduction. Justify full marks too.

| Dimension | Weight | What to inspect in play |
| --- | ---: | --- |
| Visual impact and finish | 20 | Players immediately recognize the protagonist, objective and distinctive features. The focal point is clear. Both close-ups and wide shots look complete. |
| Style and design | 15 | Shapes, silhouettes, palettes and detail density across characters, environments, props and UI work together and match the agreed art direction. |
| Character, model and asset quality | 15 | At gameplay size, outlines are clean, proportions accurate and joints natural. Check for jagged white fringes, broken surfaces, floating objects and obvious intersections. |
| Composition, depth and environmental detail | 15 | Foreground, middle distance and background read distinctly. Landmarks and interactive objects stand out. Frame edges, occlusion and repeated elements look intentional. |
| Lighting, color and materials | 15 | Contrast helps players identify subjects. Materials are distinct. Light and shadow preserve the detail the style requires. |
| Animation, effects and feedback | 10 | Transitions and timing feel natural. Results match triggers. Layers of feedback leave the next action visible. |
| UI and HUD integration | 5 | Typography, icons, spacing and controls suit the style. Even dense information stays clear without clipping, crowding or misalignment. |
| Camera work and stability | 5 | Fixed shots frame subjects accurately. Motion and transitions keep them in view without unexpected shake, jumps or camera clipping. |

Score each applicable dimension from 0 to 100 using the bands below. The scene score is `Σ(score × weight) ÷ Σ(applicable weights)`. Cite the plan for any genuinely inapplicable dimension and exclude it from both numerator and denominator. Mark missing evidence **Unverified**. Never omit a required score, estimate it or substitute concept art for gameplay evidence. Use unrounded scores for decisions.

| Score | Performance by dimension | Action for this scene score |
| --- | --- | --- |
| 95 ≤ score ≤ 100 | All key states meet the target with no visible loss of quality during normal play | Check individual thresholds and disqualifiers |
| 90 ≤ score < 95 | Small detail differences appear frame by frame or side by side | Continue polishing |
| 80 ≤ score < 90 | Obvious flaws recur during normal play | Fix specific defects |
| 70 ≤ score < 80 | Several inconsistencies hurt recognition, action clarity or atmosphere | Make substantial improvements |
| Below 70 | Major designs, rendering or motion diverge sharply from the target | Reassess the approach and rebuild if needed |

- **Pass criteria.** Each major scene must score **≥95/100** overall and **≥90/100** in every applicable dimension. Any shortfall fails the visual check and blocks acceptance. Never average across scenes or offset a failure with gameplay, performance or another score.
- **Automatic disqualification.** Block acceptance regardless of score for placeholders, default gray skins, large crushed or blown-out areas, severe damage to key visuals or obvious signs of a rough prototype. Identify the shot and cause, such as an unfinished prop beside a detailed hero. Personal style preferences alone cannot disqualify a game.
- **Independent review.** Use developer scores to find problems. The independent review subagent for this round assigns formal scores from original evidence. A confirmed failure takes precedence and means **Blocked**. Otherwise, missing required evidence means **Pending verification**. After art passes, verify all other requirements individually.

## Audio scoring and disqualification criteria

Review each major scene separately against `audio-plan.md`, the development plan and approved audio references. Cover entry, core interactions, peak mix density, transitions, results and restarts. List the scenes for each track and the actions that trigger each key effect. Listen first to the full mix players hear. Isolate music or effects as needed to diagnose issues.

| Dimension | Weight | What to listen for in gameplay recordings |
| --- | ---: | --- |
| Music quality | 20 | Themes or textures are distinctive. Melody, rhythm, harmony and instrumentation create layers. Sections reprise and vary material. Extended play reveals no jarring mechanical repetition or persistently distracting part. |
| Sound effects | 20 | Timbre matches action and material. Attacks align with inputs or outcomes. Dynamics and tails feel natural. Similar events sound distinct. Repetition stays comfortable with no missed, incorrect, duplicate or noticeably late cues. |
| Mix balance | 20 | Key actions, states and outcomes remain audible during normal play and simultaneous events. Music, ambience and effects have clear priorities without unintended overlap, volume spikes or distortion. |
| Scene fit | 20 | Musical mood and tempo follow gameplay. Effects suit the setting, visible materials and character movements. Sounds hand off as designed at transitions and convey state changes. |
| Loop continuity | 20 | For each looping track and effect, listen to at least one continuous in-game recording that crosses the loop point naturally. Beat, decay and loudness flow smoothly without unintended gaps, jumps, cutoffs or noise. Follow the plan if it requires more cycles. |

Score each applicable dimension from 0 to 100. Calculate the scene score as `Σ(score × weight) ÷ Σ(applicable weights)` and use the unrounded value. Record the track or event, timestamp, listening observations and deductions for each item. Justify full marks too.

| Score | Performance by dimension |
| --- | --- |
| 95 ≤ score ≤ 100 | All key states meet the target. Feedback remains distinct and natural through repeated play. |
| 90 ≤ score < 95 | Comparative listening reveals small differences in tone, dynamics or transitions that leave gameplay decisions unaffected. |
| 80 ≤ score < 90 | Stiff repetition, unclear layers or rough transitions recur in normal play. |
| 70 ≤ score < 80 | Multiple sounds clash with scenes or actions and obscure feedback or state changes. |
| Below 70 | Missing, severely distorted or inappropriate core sounds make gameplay hard to understand by ear. |

- **Pass criteria.** Every major scene requires **≥95/100** overall, **≥90/100** per applicable dimension and no disqualifiers. A single shortfall blocks acceptance. Never average across scenes or use high music scores to offset deficient effects.
- **Automatic disqualification.** Any of the following confirmed in play blocks acceptance regardless of score. Give reproduction steps, timestamps and player impact. Personal musical taste alone cannot disqualify a game.
  - Required main music or key effects are missing, wrong or clearly mistimed, or other sounds mask critical cues so players cannot tell what happened.
  - Normal volume reveals obvious pops, clipping or piercing squeals, or repeated triggers stack into prominent accents or sudden volume spikes.
  - Core music or effects still use placeholders or clearly contradict the approved theme, mood or materials involved in an action, harming the experience.
  - Loops, transitions, restarts or resumes cause obvious beat interruptions, unexpected silence, lingering tracks or duplicate playback, or muted sounds remain audible.
- **Independent review.** Developers use listening tests and self-assessments to refine the mix. For each initial review and retest, that round's independent review subagent must [play, record and listen firsthand](../Skills/review-game/SKILL.md#firsthand-listening). Score and check disqualifiers independently for each scene. Keep original audio, input records and visuals from the current build. Note the device, volume, clip boundaries and loop points. Isolated assets, playback logs, waveforms, loudness data and prior reviews cannot replace this listening pass.
- **Evidence gaps and exceptions.** Mark a dimension **Not applicable** only if the approved design explicitly excludes that sound category or looping. Cite the basis and remove its weight from both numerator and denominator. For an intentionally silent game, verify the recording channel works, then listen to an actual recording and confirm silence and playability throughout. Leave the empty total unscored. Mark required content that was never triggered, recorded or heard **Unverified**. Never estimate or exclude it to award a pass. Confirmed failure means **Blocked**. Otherwise missing required evidence means **Pending verification**.

## Clean gameplay visuals

Display only the in-game UI the user explicitly requests. List permitted HUD elements, menus, results screens and other elements by state and timing in the plan. Keep instructions, titles, watermarks and debug text off screen unless requested. Put controls in the delivery notes and keep diagnostics outside the game view. Library and browser tab titles are publication metadata.

## Active development time

Use [question 10](../Skills/plan-game/references/intake.md#total-development-time) in `project/plans/manifest.json` to set one total **T** for each new game, remake or full development effort. A remake starts fresh after intake. Carry usage across sessions, versions and fixes within the same effort. If an older plan lacks a valid answer, reuse an explicit total for this effort or ask only question 10 before timed work. Standalone planning, isolated local changes and individual bug fixes require no development log. Independent acceptance always follows the [review rules](../Skills/review-game/SKILL.md#review-time-limit).

| Stage | Share of T |
| --- | ---: |
| Requirements analysis and planning after intake | 5% |
| Core gameplay and systems | 20% |
| Art, scenes, UI, animation and effects | 25% |
| Music and sound effects | 5% |
| Gameplay and control polish | 10% |
| Performance optimization and developer testing | 10% |
| Independent review including retests | 15% |
| Fixes and developer regression tests | 10% |

**Limits.** For finite T, reserve 15% for independent review and cap all other rows together at 85%. Those other rows are scheduling targets. Adjust them within that allowance as needed, protecting time for fixes and regression. Never borrow between development and review. Compute review seconds as `floor(T × 15 / 100)` and give the remaining seconds to development. Allocate fractional stage seconds by largest remainder in table order within development. Use the [budget calculator](../Skills/plan-game/scripts/time_budget.py) from the repository root after recording the answer.

```sh
Skills/.venv/bin/python -B Skills/plan-game/scripts/time_budget.py
```

Pass cumulative active and review seconds with `--work-used` and `--review-used`. Use `--work-extra` and `--review-extra` only for explicitly authorized additions to one allowance in seconds. Do not add a revised total twice.

**Unlimited.** Keep the proportions as planning guidance and record actual use. No stage, round or cumulative time limit applies. Deliver promptly when requirements pass. Stop for a genuine blocker or a user stop request. Never fill time with idle or ineffective work.

- **What counts.** From the end of intake, log active planning and plan revisions, asset production, coding, builds, tests, in-game debugging, polish, fixes and regression. Exclude project setup, intake, waiting for confirmation, pauses, idle time, unproductive repetition, publication and cleanup. Count independent review separately. Keep required [test durations](#browser-performance-comparisons-and-sustained-runs) intact. Flag likely overruns early.
- **Calculation and evidence.** Record actual start and end times to the second with time zones, work performed, artifacts or logs, and pause intervals and reasons for each phase. Remove inactive periods for each participant, then merge active intervals and count overlaps once. Sum seconds without rounding up. Never pad, fabricate or estimate usage. Start and end times alone or file timestamps cannot prove active work.
- **Delivery and acceptance.** Finish in-game polish, edge cases and regression checks before delivery. Deliver as soon as all applicable requirements pass. Use remaining time to address issues until the game passes or a genuine blocker intervenes. Development time does not determine acceptance. Disclose gaps in timing records without changing the verdict.
- **When time runs out.** Immediately stop work charged to the exhausted allowance. Save the work and records. Report elapsed time, completed work, quality gaps, missing evidence and remaining tasks. Never claim completion with unresolved checks or reclassify fixes as local tasks. Resume only with explicit user authorization. For a changed total, update question 10 and recompute all shares without clearing usage. Record the previous total, authorization and new total. An explicit extension limited to one allowance increases only that balance. Apply the [review cutoff](../Skills/review-game/SKILL.md#review-time-limit) for independent acceptance.

## Performance and runtime logs

- **Stability.** Game logs and the browser console must show **zero errors (0 Error)** from launch through normal play and exit. Keep complete logs. Count warnings separately and document their sources and impact. Assess real defects revealed by warnings under the corresponding criteria. Enforce zero warnings too if the user explicitly requires it.
- **Frame rate benchmark.** Run the web release build in a foreground browser on the target device at an actual render resolution of `1920×1080` with vertical sync disabled. The default minimum average over the entire run is `60 FPS`. The 3D template leaves rendering uncapped by default while dynamic resolution still targets 60 FPS. Preserve portrait aspect ratios within the benchmark frame and test layout and controls separately at the target portrait viewport.
- **Measurement.** Define a reproducible route, start and end events and duration in advance, covering the core loop and heavy scenes. Divide actual frames rendered over the full run by measured seconds and retain raw records. Document build, device, GPU, browser version, actual render dimensions, vertical sync state and how it was verified. Refresh rate, callback counts and local peaks cannot replace measured frames.
- **Evidence gaps.** If vertical sync cannot be disabled or verified off, dimensions differ or measured frame counts are missing, retain observations, mark frame rate **Unverified** and list conditions for a retest.

### Rendering optimization and visual checks

Follow the [optimization procedure](../Skills/implement-game/references/acceptance.md#rendering-optimization) to locate the bottleneck before selecting techniques. Remeasure cost and visual quality after each change and retain trade-offs supported by measurements.

- **Reduce redundant drawing.** In 2D inspect atlases, visible tiles and static layer caching. In 3D batch static geometry by spatial partition and material, retaining frustum culling. Prefer sharing or instancing identical meshes. Update dynamic and destructible parts separately. Compare draw calls, buffer allocations and texture upload volume per frame.
- **Lighting and compositing.** For static scenes evaluate baked vertex occlusion, lightmaps or cached static shadows. Check memory growth and shadows cast by moving objects. If single-view WebGPU repeatedly uploads whole frames, compare [a separate canvas with Flutter compositing](packages/engine3d.md#public-api). Retest WebGL 2 fallback, filters and full-page screenshots.
- **Dynamic resolution.** By default the 3D template scales only scene width and height, each between 70% and 100% of its base value. Test reductions under load, cooldown and gradual recovery. Keep HUD and touch layers at native resolution. Recheck fine lines, distant outlines, critical cues, shadows and antialiasing. Verify movement speed, input and timing at high refresh rates.

### Browser performance comparisons and sustained runs

Include both tests below in development plans for new games and remakes. Preserve raw data per the [developer testing procedure](../Skills/implement-game/references/acceptance.md#browser-performance-tests) and independently verify it against the [acceptance checklist](../Skills/review-game/references/checklist.md#browser-performance). Retest affected areas for local changes.

| Test | Conditions and purpose |
| --- | --- |
| Fixed-resolution benchmark | Verify actual render dimensions throughout under the frame rate conditions above. If needed, disable dynamic scaling in the same source and document differences from shipping settings. CSS viewport size, upscaled output and lower-resolution results cannot substitute for actual resolution. |
| Shipping configuration | Keep the shipping frame cap, dynamic resolution and normal browser scheduling. Compare before and after optimization at the target pixel ratio. Cover normal play, the second half of the same round, peak load, recovery, transitions and restarts. Also test high pixel ratios on mobile and distinguish desktop emulation from physical devices. |

1. **Comparison conditions.** For remakes, rebuild the original source with the same toolchain as the baseline. For new games use the first build that reproduces equivalent gameplay load. Hold device, browser, renderer, viewport, pixel ratio, warm-up, route and sampling windows constant. Record different backends, toolchains and older releases separately. If no comparable baseline exists, explain why and retain current measurements without extrapolating gains.
2. **Duration.** By default run each shipping configuration continuously for 10 minutes. Cover actual late play and known stutters in long rounds. Restart short rounds repeatedly and mark each boundary. Compare full runs, first and second halves and heavy intervals separately. For sustained growth, late degradation or reported leaks, add at least 30 minutes of repeated load and reclamation monitoring, covering the reproduction cycle. Honor longer planned durations.
3. **Frame times and visuals.** Report frame count, duration, mean FPS, P95, P99 and maximum frame intervals and the count above 100 ms. Identify the counting point and distinguish scene submission from presentation. Record render size distribution, the fraction of native-size frames and recovery after load subsides. Compare visuals and controls at matching viewpoints under normal load, peak load and recovery. Never lower art standards, cut gameplay load or blur UI to pass.
4. **Memory and interference.** Sample JS heap usage and resident memory of the renderer and GPU processes separately at low frequency. State the metric, interval, mean, peak and decline when returning to equivalent states. Never sum process memory as total game usage or infer a leak from one peak. Use separate diagnostic runs for forced collection, heap snapshots, detailed traces and monitoring overhead comparisons. Disable performance statistics, historical sampling and uploads in shipping builds. Keep only short-term counters required by runtime policies.
5. **Verdict.** Judge frame rate, sustained stability and visual quality separately. Check planned stutter and memory budgets. Reproduce and diagnose sustained degradation, unreleased resources and visual loss. Confirmed violations of mandatory requirements fail. If required environments, comparable records or retest evidence are missing, mark the item **Unverified** and document impact and retest methods. A passing average frame rate cannot offset other failures.

## Delivery note requirements

At implementation handoff, create or update `project/交付说明.md` in the game project root. Unless the user explicitly requests additions, cover only these four items.

1. How to run the game, including any new self-test command-line options and their usage.
2. Key bindings and other supported input methods.
3. Trade-offs made.
4. Unfinished work, including unverified items.

Keep detailed test records, logs, screenshots and verdicts in the acceptance report or its linked evidence.

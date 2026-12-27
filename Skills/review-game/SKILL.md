---
name: review-game
description: Review a SakuraGame Flutter web game with a new independent subagent each round. Play the submitted build, record and listen to its output, prioritize visuals, and check gameplay, audio, builds, controls, plugins, assets, and performance. Deliver an evidence-backed report and local playtest link. Use for acceptance, release readiness, or prepublication checks. When the user finishes acceptance, stop this game's preview and clear Tools/Agent/.
---

# Game acceptance review

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules. Set `PLAN_SKILL` to the installed `plan-game` directory.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

Read the [game quality standards](../../Books/QualityStandards.md) first. Review the actual Flutter web app under `project/game/` and its build against `project/plans/`. [plan-game](../plan-game/SKILL.md) defines thresholds. [implement-game](../implement-game/SKILL.md) builds the game and gathers evidence. This skill independently verifies the evidence and delivers a verdict.

## Independent review

- **The lead agent initiates review.** For every initial review and retest, create a new reviewer who took no part in planning or implementation. In Codex use `spawn_agent` with `fork_turns="none"` for independent context. Specify the review role, user requirements, repository root, this skill's path, version, plans, and raw evidence locations. Require [firsthand play](#firsthand-play) and [firsthand listening](#firsthand-listening), a play log, original recordings, and listening notes from this round. Include issues and reproduction steps for retests. Never prescribe a verdict or let the lead or developer substitute for the reviewer.
- **The reviewer judges independently.** On receiving the assignment, perform steps 1–5 directly without creating another reviewer. Prioritize visuals, personally inspect gameplay and motion evidence, score independently, and recalculate development time from records for retrospective use. Follow the [report template](references/report-template.md). Return task name or ID, version, itemized evidence, issues, and overall verdict. Leave local playtesting for the lead. Never copy developer conclusions, modify the game or plans, lower thresholds, or fix issues yourself.
- **The lead verifies and delivers.** Observe the [review time limit](#review-time-limit). Check reviewer identity, version, play and listening logs, recording playback, alignment of timestamps with inputs and visuals, and evidence coverage. Then perform steps 6–7. Return same-version gaps to the original reviewer for testing and judgment within the remaining round. A changed version needs a fresh retest. Preserve the original verdict. Never fill in records on the reviewer's behalf or override the verdict to pass.
- **For wrap-up alone**, the lead proceeds directly to step 8. Do not start acceptance when merely discussing review rules or editing this skill.

### Review time limit

Initial reviews, retests, supplemental checks and focused reviews share **15% of the total T** selected in [question 10](../plan-game/references/intake.md#total-development-time). Use the [same effort and budget rules](../../Books/QualityStandards.md#active-development-time) as planning and implementation. Deliver early when evidence is complete.

| Round | Target as a share of T |
| --- | ---: |
| Initial review | 7.5% |
| First retest | 3.75% |
| Second retest | 2.25% |
| Further rounds and separate focused checks | 1.5% each while time remains |

1. **Check the balance.** Before dispatch read the manifest and all reports for this effort, including those staged in `project/review/`. Reconstruct gaps from timestamps. Never assume zero. Sum actual elapsed seconds including interrupted rounds. Fixes, version changes, personnel changes, parallel tasks and new sessions never reset this total. Never dispatch or resume with no review time left.
2. **Set deadlines.** Run `"$P" -B "$PLAN_SKILL/scripts/time_budget.py" --manifest "$PROJECT_ROOT/project/plans/manifest.json" --round-number R --review-used N` with 1 for initial review, 2 and 3 for the first two retests, or 4 for later or separate focused checks, and N for elapsed review seconds. Pass any authorized review-only additions with `--review-extra`. Round each target up to a whole second. Limit the target and twice that target (hard limit) to the remaining balance. Reserve the last sixth of the resulting hard interval for wrap-up. Read the system clock immediately before `spawn_agent`. Add the returned offsets to dispatch time. Give the reviewer T, cumulative usage, balance, start, target, testing cutoff and hard deadline to the second with time zone. Same-round supplements retain these deadlines.
3. **Measure elapsed time.** Count from dispatch until the lead delivers step 7 or interrupts the round. Include reading plans, building, waiting, playing, recording, listening, supplemental checks, lead verification, starting the preview and writing the report. Count concurrent work once. Exclude development fixes between rounds, waiting for user feedback between rounds and step 8 cleanup.
4. **Plan within budget.** Prioritize user-specified issues, applicable requirements and retest paths. Reserve time for lead verification and delivery. Exceed the target only for a required check that could change the verdict when both checking and delivery fit before the hard deadline. Record the reason and remaining work. Never extend for optional checks or duplicate evidence.
5. **Enforce the cutoff.** Stop new tests and evidence collection at the testing cutoff and wrap up immediately. Limit blocking operations to the next timing checkpoint, reserving interruption time. At the hard deadline stop all review work immediately and call `interrupt_agent` on any running reviewer. Do not wait or resume that round. End supplemental checks and retests when the balance runs out. Stop collecting evidence immediately if the user asks.
6. **Deliver from available evidence.** Record round start and end, elapsed time, cumulative use and remaining time. On interruption identify the last completed step without inventing a verdict. Mark incomplete applicable checks Unverified, describing gaps and how to close them. Confirmed blockers still mean Blocked. Without a blocker, missing independent conclusions or required evidence mean Pending verification. Never lower thresholds for lack of time.

For **Unlimited**, record dispatch and actual elapsed time. Mark all limits and deadlines Unlimited. Omit time-based cutoffs and interrupts. All evidence, stop requests and delivery requirements still apply.

At exhaustion preserve the current verdict and evidence. Explain pending checks. Resume only after an explicit budget increase leaves review time available. Development-only additions never increase review time. Publication requires a pass for the current version. A version that passed within the limit needs no repeat solely because the balance reached zero.

### Firsthand play

**In every initial review and retest, the reviewer must personally play the submitted version as an ordinary player through at least one core loop.** This applies even when omitted from the plan or retesting a local fix. Never reuse a prior play log.

- Start at the real web build's normal entry point. Use player-accessible actions, inspect the current screen, decide what to do from feedback, and verify results. Browser tools may show the screen, send individual inputs, and collect evidence. Never substitute a preset script, replay recorded inputs, skip levels via internal calls, or modify state directly for this check.
- For discrete rounds, play until victory, defeat, or results. For open-ended or endless games, complete the planned core actions and reach a verifiable milestone or finish an activity. Check follow-up actions such as restart, continue, or save and exit as designed. Retests must also reproduce the original issue path.
- In the play log, list key actions, observed feedback, decisions based on it, and the final outcome in order. Connect inputs to visuals by step or timestamp. **Code, automated tests, screenshots, recordings, or developer evidence alone cannot establish a pass.** Neither a lead agent's entry check nor the user's own playtest can substitute.

<a id="亲自试听"></a>

### Firsthand listening

**During firsthand play in every initial review and retest, the reviewer must record actual game output and personally listen back to the new recording.** Record and listen again even for older plans without this requirement, visual-only fixes, and unchanged audio files.

- Use `audio-plan.md`, the development plan, gameplay, and the [audio checklist](references/checklist.md#audio-review) to trigger music and effects. Record system audio from the normal entry point, preserving the mix heard by the player. A gameplay recording with system audio is acceptable if you listen to the track. Preserve system volume and mute settings, avoid other apps' audio, and never record the microphone.
- Listen to each segment. Apply the [audio scoring and disqualification criteria](../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria) independently per scene. Calculate totals and check disqualifiers. In the listening log, link original recordings and start/end times to play steps. State what you heard and why it supports the verdict. **Playback logs, asset requests, waveforms, loudness, and automated tests alone cannot establish listening quality.** Isolated assets, developer recordings, and earlier listening reviews cannot replace this round's recording and playback.
- Use Not applicable only where the approved design explicitly excludes a sound category or loop. For intentionally silent games verify the recording channel, record and replay the session, and confirm silence throughout and playability. Missing plans or silent recordings alone cannot establish inapplicability.

## Review procedure

For XR, read `displayModes` and `xrInputs` under the [manifest contract](../plan-game/references/plan-contract.md#manifestjson). Include explicit XR needs in earlier plans and repeat [on-device XR testing](../plan-game/references/acceptance.md#on-device-xr-testing) per mode. The preview link below works locally only. Separate the tested environments, outcomes, and gaps for the standard page and each XR mode.

1. **Identify scope and version.** Read `manifest.json`, `game-design.md`, `development-plan.md`, `plugin-plan.md`, `art-plan.md`, `audio-plan.md`, and applicable supplementary plans under `project/plans/`. Determine scope from `dimension`, `orientation`, `inputMethods`, `playMode`, and planned environments. Extract existing `AC-xx`, `F-xx`, prerequisites, actions, thresholds, and evidence from mandatory gameplay criteria and the development acceptance plan. Add missing [required quality checks](../plan-game/references/acceptance.md#required-quality-checks) by name for older plans. Record the actual project snapshot or build ID. Identify items affected by missing plans and continue verifiable work.
2. **Verify implementation evidence and web build.** Apart from firsthand play and listening, reuse evidence only when version, criterion, and target environment match. [Run missing developer checks](../implement-game/references/acceptance.md). Use `flutter pub get`, `flutter analyze`, `flutter test`, and `flutter build web` in `project/game/` to check dependencies, tests, and build. Serve the actual output over local HTTP. For a planned subpath use its `--base-href` to verify entry, script, and asset requests. If the normal entry is confirmed to be a blank template, fail entry playability and mark inaccessible gameplay checks Unverified.
3. **Play and listen, prioritizing visuals, then verify controls and performance.** Select devices, orientation, viewports, and inputs from the acceptance plan. [Play firsthand](#firsthand-play) in a browser with live visuals and controls, recording audio and [listening back](#firsthand-listening). During play, prioritize the [art checklist](references/checklist.md#art-review), including [modular environments](references/checklist.md#modular-environments) where present. Compare screenshots, frame sequences, or videos per scene, checking disqualifiers and recording dimension scores and reasons. Review complete runtime logs. [Verify browser performance](references/checklist.md#browser-performance) for both the fixed benchmark and sustained release runs. Verify planned keyboard, mouse, touch, controller, and switching behavior individually. Reuse runtime diagnostics. Obtain real touch, physical controller, actual GPU, and listening evidence on the devices and by the methods required.
4. **Verify real game rules.** For a separate rules layer, reuse tests, diagnostics, or replays with planned seeds, initial states, inputs, and thresholds. Choose skilled, weakened, and idle paths as designed. For open-ended play, verify milestones, building, save and exit, or safe idling. Require failure on inactivity only where explicitly planned. Use the same rules as the running game.
5. **Check assets, metadata, and development records.** Follow the [checklist](references/checklist.md) against plans, app and plugin `pubspec.yaml` files, actual keys, and runtime results. Verify [mandatory plugins](../plan-game/references/plugins.md#mandatory-plugins) individually, then planned configurations, behavior trees, art, scenes, and networking. Check title, original description, dimension, cover, controls, localization, and licenses. Summarize [active development time](../../Books/QualityStandards.md#active-development-time) for full development. On retest reuse the same effort's records and verify additions. Note gaps.
6. **Start local playtesting.** The lead follows the next section to launch the preview, open the real entry in a browser, and confirm the version. Return new issues to this round's reviewer under the [time limit](#review-time-limit). If time is insufficient, document findings and missing evidence.
7. **Deliver the verdict.** Follow the [report template](references/report-template.md) with itemized outcomes and evidence. Provide a clickable preview link or explain startup failure. For issues, describe reproduction conditions, impact, suggested fixes, and retest scope. Route code, asset, plan, or test changes with issue and acceptance IDs to implementation or planning. [publish-game](../publish-game/SKILL.md) handles publication.
8. **Finish on user confirmation.** On explicit statements such as “I'm done testing” or “Review complete, publish it,” [stop previews and clean up](#stop-previews-and-clear-temporary-files). If publication is also requested, finish cleanup before starting the publication workflow.

## Local playtesting

Verify [environment and tool versions](../../Books/Deployment.md#environment-and-tool-versions) and run from the repository root.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/preview_game.py" --workspace "$PROJECT_ROOT"
```

For a planned subpath, pass `--base-href /my-game/` with the actual value. The script builds the current `project/game/`, writes output and HTTP logs in `Tools/Agent/review-game/`, and starts a local-only service. After confirming HTTP 200 at the entry it prints a Markdown link and PID.

Open the link, verify the game accepts input, and check startup errors and key asset requests. On success, include the script's link in the final reply. Record game name, URL, PID, and log path in the report. Leave the service running for the user. Record startup details for each new retest instance. For build, startup, or browser failures include specifics and evidence.

### Stop previews and clear temporary files

1. **Stop this game's previews.** Locate all initial and retest instances through reports or startup output. Inspect each with `ps -ww -p <PID> -o command=`. Verify a local `http.server` with `--directory` pointing to `web/` beside the matching `server.log`. Use `kill -TERM <PID>` only for matches. Confirm exit or release of the recorded port. Skip exited instances. Skip and report reused PIDs. Preserve the main GameHub and other games' services.
2. **Stage evidence before publication.** Once all these instances stop, move this game's reports and necessary referenced evidence still in `Tools/Agent/` to `project/review/`. Include inputs and visuals, original recordings and listening logs from each round, scene art evidence, referenced browser frame and memory records, and referenced development time logs and supporting material. Update links and preview status. Keep only cited materials. Never copy entire production workspaces, test scripts, old builds, or dependency caches. Verify playback through report links before cleanup. Use `project/review/` only for this review and prepublication checks. A successful [release archive](../publish-game/SKILL.md#4-clean-up-and-archive) removes it. Never add review materials or publication logs to archived projects.
3. **Clear temporary files.** Even if the preview already exited, [release this game's registration, verify other tasks, and clear the directory](../../AGENTS.md#temporary-workspace-and-cleanup) after handoff. Report service shutdown, evidence staging, and cleanup separately.

## Verdicts

| Item result | Meaning |
| --- | --- |
| Pass | Current-version evidence covers the required environment, actions, and thresholds. |
| Fail | Evidence demonstrates a violation of the pass conditions. |
| Unverified | Applicable, but version, environment, tools, implementation prerequisites, or evidence are incomplete. Describe the gap and retest method. |
| Not applicable | Outside the approved project scope. Cite the plan. |

Independent review, [firsthand play](#firsthand-play), and [firsthand listening](#firsthand-listening) are mandatory for a pass. Neither developer tests nor earlier verdicts can substitute. Never mark firsthand play or listening Not applicable.

- If a confirmed defect prevents completion of the core loop, fail the relevant required check and mark the game Blocked. Mark unreachable downstream checks Unverified.
- Mark firsthand play Unverified for missing play, environment limitations preventing loop completion, missing current play logs, or inadequate evidence.
- Mark firsthand listening Unverified for missing valid recordings, inability to hear the output, missing personal playback, or insufficient listening evidence for applicable dimensions. For unexplained silence, check the recording channel, user gesture unlock, and in-game mute status and record again. A confirmed breach of required audio criteria fails the item and blocks acceptance.
- For these evidence gaps, inability to create a reviewer, interrupted review, or version mismatch, the lead records causes and retest methods. Preserve confirmed blockers. Otherwise mark Pending verification.

Judge visuals first using the [art criteria](../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria), then in-game audio using the [audio criteria](../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria). Any major scene missing a total or dimension threshold or triggering a disqualifier is P0 and blocks acceptance. A confirmed missing mandatory plugin also blocks acceptance. Continue other possible checks within the [time limit](#review-time-limit).

Use [development time](../../Books/QualityStandards.md#active-development-time) for retrospective analysis only. Neither duration nor timing record completeness affects the verdict.

Required quality and gameplay checks both count. Fail confirmed missing deliverables and measured shortfalls. Mark affected items Unverified when test conditions or evidence such as visuals or performance measurements are missing. Apply overall verdicts in priority order.

1. **Blocked.** Any confirmed P0 or failed required check.
2. **Pending verification.** No confirmed blocker, but required evidence is missing.
3. **Pass.** This round's reviewer personally played and listened, supplied verifiable play logs, original recordings, and listening notes, and independently passed the game. All applicable requirements have passing evidence for the current version. Record known nonblocking issues and gaps in optional checks.

P0 covers runtime problems or violations of mandatory criteria. P1 affects experience, readability, or difficulty. P2 concerns local polish. Apply the quality standards and any higher approved thresholds. For enjoyment, game feel, and listening quality, record actual hands-on findings.

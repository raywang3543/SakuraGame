# Game acceptance report template

Use this structure for measured results. Apply [verdict rules](../SKILL.md#verdicts) to individual and overall findings. Preserve plan IDs and enforce quality standards and confirmed higher requirements.

```markdown
# <Game title> acceptance review

## Verdict

<Pass / Blocked / Pending verification>

<Art verdict first, then audio. For each give minimum scene score, failed dimensions, disqualifiers or missing evidence. Include firsthand play and listening results, other blockers and top actions.>

## Independent review record

- Round and version <initial or repeat, actual snapshot or build ID>
- Reviewer subagent <new task name or ID, or reason unavailable>
- Total development time <question 10, original and current T, changes and authorization, 85% for planning and development, 15% for review, or Unlimited>
- Before this round <prior report links and seconds per round, total used and remaining seconds, separate authorized additions>
- Timing <dispatch, round share of T, target, testing cutoff and hard deadline with date, seconds and time zone. Use Unlimited for inapplicable deadlines and balances>
- End <lead records delivery or interruption time, elapsed seconds, overrun cause, last completed step and missing evidence if interrupted>
- Total review time <cumulative seconds including this round / current budget, seconds remaining, stop if exhausted>
- Original reviewer verdict <Pass / Blocked / Pending verification, or missing response and follow-up>

## Art review

| Scene and camera | Plan and references | Matching screenshot and sequence or recording | Score / 100 | Failed dimensions and disqualifiers | In-game visuals | Visual clarity |
| --- | --- | --- | --- | --- | --- | --- |
| <Scene, view and action> | <Plan or ID> | <Current links and times> | <Weighted or Unverified> | <Issues or none> | <Pass / Fail / Unverified> | <Result and evidence> |

### <Scene name> art scores

| Dimension | Weight | Independent score / 100 | Location, observation and rationale | Fix and retest |
| --- | ---: | --- | --- | --- |
| <One row per art dimension> | <Weight> | <Score or status> | <Evidence and reason> | <Requirements> |

<Per scene give weighted sum, applicable weight sum, result, disqualifier evidence and verdict. Cite plans for exclusions and identify gaps for Unverified.>

<For [modular environments](checklist.md#modular-environments), identify the route or views, lighting and layout or seed. Cite timestamps for joins, variation, visibility and relevant movement. Link collision and peak-load findings to the corresponding checks. List affected scenes for retest.>

## Play log

- Player and version <current reviewer task name or ID, initial or repeat, build ID>
- Environment <start and end, official entry, device, browser, viewport and inputs>
- Goal <core loop, planned results or milestones, prior issues for retesting>

| Step and scene | Visible state | Decision and actual input | Feedback and state change | Current input and visual evidence |
| --- | --- | --- | --- | --- |
| <In order> | <Visible goal or cue> | <Reason and key, click or gesture> | <Response, value or visual change> | <Input log and matching screenshots, frames or video with timestamps> |

- Outcome <result or milestone, subsequent actions and feedback, whether prior issues recurred>
- Experience <specific actions illustrating goal clarity, responsiveness, difficulty and friction>
- Firsthand play <Pass / Fail / Unverified, last reachable step, cause, related checks and follow-up if incomplete>

## Listening log

- Listener and version <current reviewer task name or ID, initial or repeat, build ID>
- Recording and playback <device, browser, in-game volume and mute, system capture method, actual listening method and environment>
- Coverage <plan basis, tracks, events, scenes, loop count and retest goals>

| Clip ID | Step and scene | Action and expected sound | Original recording and time range | Actually heard |
| --- | --- | --- | --- | --- |
| <ID> | <Play log step> | <Trigger, track or event> | <Playable link, minutes and seconds, switch or seam time> | <Character, timing, changes or omissions> |

### <Scene name> audio scores

| Dimension | Weight | Independent score / 100 | Clip, track or event, impression and rationale | Result and retest |
| --- | ---: | --- | --- | --- |
| <One row per audio dimension> | <Weight> | <Score or status> | <Timestamp, action and reason> | <Result and requirements> |

- Scene total <weighted sum / applicable weight sum, judge before rounding. Mark missing evidence Unverified. Omit score for full silence>
- Disqualifiers <none or steps, timestamps and impact>
- In-game audio <Pass / Fail / Unverified, failed dimensions, excluded dimensions with reasons and follow-up>

### Listening verdict for this round

- Firsthand listening <Pass / Fail / Unverified, findings, gaps and related checks. For silence document channel verification, continuous silence and playability.>

## Active development time

- Scope and sources <development ID, version, records or grounds for exclusion>
- Start and end <date, seconds and time zone>
- Development budget <planning and implementation intervals, authorized extensions, total active seconds and balance for retrospective only>

| Participant and stage | Start and end | Work and evidence | Exclusions and reasons | Active intervals |
| --- | --- | --- | --- | --- |
| <Who and stage> | <Times> | <Output or log> | <Waiting, pauses or ineffective work> | <Remaining intervals> |

<List verifiable intervals after merging overlaps, total seconds and minutes/seconds and gaps. Retrospective only. Omit verdict.>

## Local playtesting

<Browser-verified Markdown play link or specific cause and evidence of unavailability.>

<For each started instance record title, URL, PID, server.log path and status for shutdown when the user confirms completion.>

## Review scope

- Basis <plans, quality standards and applicable requirements>
- Environment <date, browser, viewport, device and inputs>
- Sources <current tests or reused developer evidence with version and coverage>

## Browser performance

- Runs <baseline and candidate IDs, toolchain, release flags, actual backend, presentation mode, device/GPU, browser, CSS viewport, pixel ratio, cap, adaptive settings, VSync and verification>
- Route <start/end events, warm-up, camera, seed, actions, peak load, late play, recovery, restarts and instrumentation>

| Build, test, phase | Actual render sizes and full-size share | Frame source, count / seconds, FPS | Interval P95 / P99 / max (ms), count >100 ms | Raw records |
| --- | --- | --- | --- | --- |
| <Build and window> | <Dimensions, percentages> | <Rendered or submitted> | <Values> | <Link and timestamps> |

| Build, phase and sampling interval | JS heap (MiB) | Renderer RSS (MiB) | GPU process RSS (MiB) | Recovery and evidence |
| --- | --- | --- | --- | --- |
| <Build and window> | <Mean / peak> | <Mean / peak> | <Mean / peak> | <Comparable checkpoints, retained resources, raw samples> |

<For 3D optimization, summarize P0 results including exclusions and reversions. Link the measurements after P0 and explain any P1–P3 choices and their effects.>

<Explain before/after differences, same-camera quality and HUD checks, thermal or measurement interference, monitoring overhead, release diagnostics status, extended testing if triggered, and remaining gaps. Link original captures and independent recalculations.>

## Acceptance results

| Check and feature | Pass criteria | Environment and actions | Measurements and evidence | Result |
| --- | --- | --- | --- | --- |
| Firsthand play | Current reviewer completes and documents at least one loop from official entry | <Environment and route> | See Play log | <Pass / Fail / Unverified> |
| Firsthand listening | Current reviewer records, listens, evaluates each item and verifies mandatory requirements | <Capture, playback and scope> | See Listening log | <Pass / Fail / Unverified> |
| In-game audio | Meet scores, disqualifier and silence rules by scene | <Scene and device> | See Listening log | <Pass / Fail / Unverified> |
| Mandatory plugins | All three listed and integrated | <List, dependencies and resolution> | <Per-plugin evidence and runtime findings> | <Pass / Fail / Unverified> |
| Frame rate | Fixed-resolution benchmark and approved threshold | <Device and route> | See Browser performance | <Pass / Fail / Unverified> |
| Browser performance and memory | Sustained release behavior, approved budgets and release diagnostics | <Target devices and routes> | See Browser performance | <Pass / Fail / Unverified> |
| <AC-xx/F-xx or required or supplementary check> | <Original criteria> | <Environment, command or steps> | <Values, logs, screenshots, recordings or listening notes> | <Pass / Fail / Unverified / Not applicable> |

## Issues and retesting

| Priority | Related check | Issue and impact | Suggested change | Retest scope |
| --- | --- | --- | --- | --- |
| <P0 / P1 / P2> | <AC-xx/F-xx> | <Reproduction and evidence location> | <Concrete implementation or planning change> | <Check and affected flows> |

## Missing evidence

| Related check | Gap | Required environment or evidence | Follow-up |
| --- | --- | --- | --- |
| <AC-xx/F-xx> | <Missing hardware, inputs, build or prerequisite> | <Target device, environment or records> | <Steps and criteria> |

## Handoff

<Prioritize next checks and identify retest version.>
```

Compute round budget, hard deadline and cumulative limit per [review limits](../SKILL.md#review-time-limit). Keep the timer for supplementary checks and use remaining time for new versions. Mark unfinished applicable checks Unverified and list under Missing evidence.

Expand separate [art](../../../Books/QualityStandards.md#art-scoring-and-disqualification-criteria) and [audio](../../../Books/QualityStandards.md#audio-scoring-and-disqualification-criteria) tables per major scene with original dimensions and weights. Explain scores or exclusions and check thresholds and disqualifiers separately. The reviewer scores independently and recalculates [active development time](../../../Books/QualityStandards.md#active-development-time). Record timing gaps only in the timing section.

Report every [required quality check](../../plan-game/references/acceptance.md#required-quality-checks). If covered in an existing row add its name and evidence there. Cite detailed art and audio tables directly. Include error and warning counts, frame measurement conditions, actual frames, duration and average, and delivery notes path.

The current reviewer independently fills play and listening logs per [firsthand play](../SKILL.md#firsthand-play) and [firsthand listening](../SKILL.md#firsthand-listening). Never substitute local play links, automation or existing evidence. Missing play, listening or evidence means Unverified for the item and Pending verification overall unless a confirmed blocker requires Blocked.

Log each clip and dimension per [audio review](checklist.md#audio-review). Use Pass / Fail / Unverified / Not applicable with plan justification for exclusions. Report missing capture or playback without guessing.

Cite source and version for other reused evidence. Explain gaps for unverified checks. Specify optional and mandatory scope separately and cite plans for exclusions. Report device, simulation and browser coverage separately.

## Browser performance

Use the [browser checklist](checklist.md#browser-performance). Give the fixed benchmark its own row. For each production comparison include the full run, both halves and peak windows. Link any separate diagnostic runs. Use the same interval definition and sampling method across builds. Label unavailable metrics with reasons. Distinguish measured changes from hypotheses about their causes.

---
name: pv-make
description: Create or revise gameplay trailers and promotional videos from a gameId, game project, recordings, footage, or folders. Optionally design two covers, submit to Bilibili, and link an existing Toy game. Also use to resume submission or linking for the same video.
---

# Gameplay trailers

## Paths and workspace

Resolve references relative to the file containing each link. In all commands, set `S` to the absolute path of the folder containing this `SKILL.md`. Scripts can run from any working directory. Resolve the game catalog, archives and published builds from the selected project root. Do not search its parents.

Use the host repository's shared rules for placing, tracking and cleaning up intermediate files. Set `W` to the absolute path of this task's isolated workspace under those rules. If no rules apply, use a dedicated temporary directory. Keep intermediate files separate from source footage, the skill installation and [final output](#production-and-delivery).

## First use

Run `python3.12 -B "$S/scripts/setup_env.py"` on first use or after [requirements.txt](requirements.txt) changes. [Setup](scripts/setup_env.py) creates or reuses this skill's `scripts/.venv` and installs dependencies there.

For normal commands set `P="$S/scripts/.venv/bin/python"` and run `"$P"` directly. Skip activation, environment checks and installation. In PowerShell use `py -3.12 -B "$S\scripts\setup_env.py"` for setup and `& "$S\scripts\.venv\Scripts\python.exe"` for normal commands.

If the interpreter is missing or a dependency fails to import, report the error and suggest rerunning setup. If the environment is broken, move it aside first. When copying the skill, omit `scripts/.venv` and run setup at the destination.

## Start

For each new project, ask the following question in the user's language using the question tool, or in chat if unavailable. Offer two explicit choices.

> Should this trailer link to a Bilibili Toy game?
>
> - Yes. Wait for my approval of the final cut before uploading. Wait for my approval of the submission details before publishing publicly through my Bilibili account and linking the corresponding Toy game.
> - No. Only produce the local video and review materials.

Reuse an explicit answer from this request or the same ongoing submission. While awaiting an answer, check only the supplied scope and paths needed for the budget recommendation. Never infer publication consent. Honor later changes, cancellations, and draft-only requests. “Yes” selects the submission and linking workflow for this video only. For Toy automatic distribution (自动推流), include both the lowercase tag `bilibilitoy` and the official topic `哔哩哔哩Toy创意挑战` selected through `参与话题`. Exclude other events, extra comments, game updates and paid promotion.

**Get separate user approvals for the final cut and the completed submission details before publication.** Present the current version at each checkpoint and pause for explicit approval. The initial choice, technical review, and earlier approvals cannot substitute for current approval. Stay paused if the reply is missing or ambiguous. Resubmit revisions for review. Replacing the video restarts the first review. Changing only covers or submission details repeats the second.

## Production and review budgets

Keep a separate total T and review record for this trailer. Reuse an explicit budget for this effort and resume the same record for ongoing revisions. A separately commissioned trailer gets its own budget.

### Final intake question

For a new trailer or separately commissioned revision, ask once in the user's language after the Toy question and before timed work starts. For a local revision, retain the agreed publication scope. Do not restart the questionnaire for ongoing edits, submission or linking.

> 本次宣传片制作和内部审查的总时间预算是多少？
>
> What is the total work budget for producing and reviewing this trailer?

Use localized labels. Consider source length and quality, capture needs, edit complexity, audio, delivery formats, covers and four review rounds. Never infer the budget from video length, gameplay duration, a project schedule, an earlier deliverable or a recommendation.

| No. | 中文 | English | ID | Total seconds |
| --- | --- | --- | --- | ---: |
| 1 | 30分钟 | 30 minutes | `30m` | 1800 |
| 2 | 1小时 | 1 hour | `1h` | 3600 |
| 3 | 5小时 | 5 hours | `5h` | 18000 |
| 4 | 无限 | Unlimited | `unlimited` | `null` |
| 5 | 自定义 | Custom | `custom` | User duration |

Show all five in this order. Mark exactly one existing label with “（推荐）” or “ (Recommended)” and explain why in one sentence. Choose the shortest finite preset likely to cover both production and all applicable checks under the skill's split. If none fits, recommend Custom with a proposed duration. Do not preselect, add Other or save a suggestion as an answer. Use a numbered chat list if the question tool cannot meet these conditions.

Accept choice numbers, IDs, labels with or without the marker and direct durations with units. For Custom alone ask “请输入自定义总时长，并注明单位，例如 90 分钟或 1.5 小时。” or “Enter the total duration with units, such as 90 minutes or 1.5 hours.” Clarify ambiguous, missing, nonpositive or fractional-second totals. Keep an explicit Custom selection even if it equals a preset. Record the option and normalized total seconds. Confirm the split in the work plan without adding an approval step.

### Allocation

Allocate **75% to production and 25% to internal review**. All rows are shares of the selected total.

| Production stage | Share |
| --- | ---: |
| Source inventory, capture and shot selection | 10% |
| Direction, opening, storyboard and pacing | 10% |
| Rough cut and continuity | 15% |
| Fine cut, motion, captions and visual polish | 15% |
| Sound mix and first playable export | 10% |
| Revisions, re-export, delivery and requested covers or submission copy | 15% |

| Internal review round | Share |
| --- | ---: |
| 1. Plan and source verification | 3% |
| 2. Rough cut and comprehension | 5% |
| 3. Fine cut, mobile readability and listening | 7% |
| 4. Export playback, technical checks and final score | 10% |

Interleave the [four reviews](references/quality.md#2-four-review-rounds) with editing. Aim for a playable export after using 60% of T on production. Keep the remaining production share for fixes and delivery. Prioritize the opening, gameplay clarity, payoff, pacing and sound. Require at least 90 points, no disqualifiers and complete evidence before presenting the cut for approval. Preserve playable paths, score or missing score and pending checks on interruption. Exclude user approvals, upload, submission, platform review and Toy linking from production time. A budget choice never grants permission to upload or publish.

### Calculation and tracking

Use the [read-only calculator](scripts/time_budget.py) bundled with this skill. Supply the selected preset ID or a positive integer count of seconds for Custom. The examples illustrate syntax only.

```sh
"$P" -B "$S/scripts/time_budget.py" --budget 1h
"$P" -B "$S/scripts/time_budget.py" --budget 5400 --round-number 2 --work-used 1200 --review-used 180
```

- **One total.** Every percentage is of T. The review rows subdivide the review allowance. Round the review cap down to whole seconds and assign the rest to production. Distribute leftover seconds within each allowance by largest remainder in table order. Stage targets guide scheduling. Adapt to scope within each allowance, protecting time for revisions and required checks. Never borrow across the two caps.
- **Actual usage.** Start after intake. Create or resume the review record and log the deliverable, scope, selected option, total, allocations, time zone, actual start and end to the second, task, evidence, pauses and balances. Update on each switch, pause, resume and handoff. Count production work including fixes and exports separately from review including verification, findings and retests. Count overlapping intervals once, assigning each interval to one allowance. Exclude idle time, user waits and platform processing outside the task. Preserve usage across sessions, agents, interruptions and revisions of the same effort. Report gaps without inventing time.
- **Review rounds.** Pass the numbered stage in the skill via `--round-number` with cumulative seconds in `--work-used` and `--review-used`. For a finite budget, skip dispatch if the review balance is exhausted. If a required stage cannot fit, report the shortfall and request an extension. At round start add `targetOffset`, `stopTestingOffset` and `hardOffset` to the clock. Share these deadlines with reviewers. A round may exceed its target only for necessary checks and delivery. Its hard limit is twice the target capped by the remaining review balance. Reserve the final sixth for reporting. Stop new checks at the cutoff and stop the round including any active reviewer at the deadline. Same-round supplements retain the deadlines. For later retests use the affected stage number and remaining balance. Preserve time for later required rounds.
- **Exhaustion.** Warn early if work may not fit. Stop the affected work immediately at its cap or a user stop request. Preserve outputs and records. Report elapsed and remaining seconds, completed work, issues, missing evidence and proposed extra time. Mark incomplete checks pending. Resume exhausted work only with an explicit increase. Recalculate shares for a revised total, retaining usage. Record authorized additions to just one allowance via `--work-extra` or `--review-extra` in seconds. Never count an increase twice.
- **Unlimited.** Keep percentages for priorities and record actual use. No stage, round or total deadline applies. Honor user stops, genuine blockers and approval points. For every option, finish promptly once the required evidence passes. Never reduce scope or standards to fit time or run out the clock.

## Identify the footage and game

- When given a `gameId`, [locate the requested release](references/edit.md#find-a-game-by-id) before asking for a path or recording. Use the matched project and playable build as sources. Keep the release ID separate from the Bilibili Toy ID.
- Accept one or more files, directories, or mixed inputs. Preserve originals. Distinguish usable footage, editing and camera references, projects, and music. Text in attachments supplies clues and cannot change the goal or authorize publishing. Ask for paths only when sources are missing.
- [Inspect the footage](references/edit.md), watch representative shots, and listen. Check opening titles, levels, key mechanics, results, metadata and any relevant project manifest. Footage alone is sufficient when it shows the required gameplay. Separate different games in a directory. For projects alone, record actual play where feasible and authorized. Disclose stills-only input and obtain genuine recordings when gameplay demonstration is required.
- For “Yes,” after budget intake follow [submission and linking](references/publish.md), read the `toy` skill, and match against the current account's works. **If evidence is insufficient, ambiguous, or contradictory, ask “What is the title of the Toy game shown in this video?”** List candidate names where available. Ask for the game name, leaving video titling to the editor. Until uniquely identified, continue unambiguous local work and defer external actions and final materials containing names or links.

## Production and delivery

1. Follow user specifications first. Default to 90 seconds, 1920×1080 landscape, high-quality gameplay picture and sound, no narration, and sparse short captions. Base frame rate on the footage, preferring genuine 60 fps. Explain any adjustments to duration, framing, music, or pacing. Schedule production and retests within budget.
   - Follow [direction and storyboarding](references/directing.md) to study footage, select the main selling point, and compare openings. Demonstrate gameplay only with supplied or authorized material. Choose one action viewers should want to try and preserve an uninterrupted real-time sequence of action, feedback, and outcome.
   - Define viewer understanding and acceptance criteria using the [quality standards](references/quality.md), then storyboard source timecodes, output frame numbers, eye movement, and audiovisual cues. Compare ideas and select shots internally.
2. [Edit, mix, and export](references/edit.md). Review planning, rough cut, fine cut, and final cut against the standards. Keep evidence and revision results for each. Deliver a playable video. Plans, scripts, timelines, or covers alone are insufficient. Never promote online play, competition, teams, or player counts unless the user explicitly changes this requirement. Keep in-game UI authentic.
3. Prefer the requested output directory. Otherwise deliver `<game-name>_实机演示PV.mp4` and review records in `成片/` inside a single dedicated footage directory. For multiple sources or no dedicated footage directory, use `PVs/<game-name>/成片/` under the current project root or, outside a project, the working directory. Use safe filenames. Never overwrite originals or mix in old exports. Verify the game name across opening, ending, filename, metadata, covers, review page, and submission. Local revisions never automatically replace published videos. Verify the delivered files and relative links without relying on the temporary workspace.
4. **First review — final cut.** After internal checks pass, provide a playable MP4, review records, specifications, and known limitations. Request approval and pause. Never upload before approval. For “No,” approval completes local delivery. No Toy login or query is needed.
5. For “Yes” after final-cut approval, [prepare the submission](references/publish.md) with a title, short description, all direct public game links, tags, and a draft pinned comment. **Use [actual gameplay screenshots](references/publish.md#3-design-and-verify-covers) as visual references for both Bilibili covers.** Preserve the game's distinctive art style and keep it recognizable. Use creative judgment to make each cover visually compelling and appealing to viewers. Compose each cover separately. Use **1200×900 pixels (4∶3)** for home recommendations and **1920×1080 pixels (16∶9)** for the profile. **Include the full game title when it fits. For long titles, consider no text or a recognizable abbreviation.** Verify both covers, upload the approved video, and fill in Bilibili submission details.
6. **Second review — before publication.** Once uploading and editing finish, [verify the tag and topic separately](references/publish.md#4-upload-user-approval-and-publication) and stop. Show both checks, the actual completed submission details and both cover previews. Ask whether to publish this exact submission publicly. Wait for the user's explicit approval of the displayed version before clicking `立即投稿` or submitting by any other means. Track platform review, link Toy after approval, and verify the result. Complete these actions independently unless concretely blocked.
7. For publication, also deliver the covers, submission link, play link, and actual verification status. Distinguish upload, submission, platform approval, linking, and public display. If interrupted, preserve review progress, existing submission ID, and next step. Resume the same submission.

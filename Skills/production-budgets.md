# Trailer and GDD time budgets

Use the [trailer](pv-make/SKILL.md#production-and-review-budgets) or [GDD](gdd-make/SKILL.md#production-and-review-budgets) allocation for the current deliverable. Each has its own total T and record. Never read or write the game's manifest for budgeting. A later game, GDD or trailer gets its own choice.

## Final intake question

Ask once in the user's language at the end of intake, before starting timed work. Use the question in the relevant skill. Reuse a clear work budget supplied for this effort and preserve it on resume. Never infer it from video length, gameplay duration, a project schedule, an earlier deliverable or a recommendation.

| No. | 中文 | English | ID | Total seconds |
| --- | --- | --- | --- | ---: |
| 1 | 30分钟 | 30 minutes | `30m` | 1800 |
| 2 | 1小时 | 1 hour | `1h` | 3600 |
| 3 | 5小时 | 5 hours | `5h` | 18000 |
| 4 | 无限 | Unlimited | `unlimited` | `null` |
| 5 | 自定义 | Custom | `custom` | User duration |

Show all five in this order. Mark exactly one existing label with “（推荐）” or “ (Recommended)” and explain why in one sentence. Choose the shortest finite preset likely to cover both production and all applicable checks under the skill's split. If none fits, recommend Custom with a proposed duration. Do not preselect, add Other or save a suggestion as an answer. Use a numbered chat list if the question tool cannot meet these conditions.

Accept choice numbers, IDs, labels with or without the marker and direct durations with units. For Custom alone ask “请输入自定义总时长，并注明单位，例如 90 分钟或 1.5 小时。” or “Enter the total duration with units, such as 90 minutes or 1.5 hours.” Clarify ambiguous, missing, nonpositive or fractional-second totals. Keep an explicit Custom selection even if it equals a preset. Record the option and normalized total seconds. Confirm the split in the work plan without adding an approval step.

## Calculation and tracking

Use the [read-only calculator](plan-game/scripts/time_budget.py) from the repository root. Supply the selected preset ID or a positive integer count of seconds for Custom. The examples illustrate syntax only.

```sh
python3 -B Skills/plan-game/scripts/time_budget.py --profile pv --budget 1h
python3 -B Skills/plan-game/scripts/time_budget.py --profile gdd --budget 5400 --round-number 2 --work-used 1200 --review-used 180
```

- **One total.** Every percentage is of T. The review rows subdivide the review allowance. Round the review cap down to whole seconds and assign the rest to production. Distribute leftover seconds within each allowance by largest remainder in table order. Stage targets guide scheduling. Adapt to scope within each allowance, protecting time for revisions and required checks. Never borrow across the two caps.
- **Actual usage.** Start after intake. Create or resume the review record and log the deliverable, scope, selected option, total, allocations, time zone, actual start and end to the second, task, evidence, pauses and balances. Update on each switch, pause, resume and handoff. Count production work including fixes and exports separately from review including verification, findings and retests. Count overlapping intervals once, assigning each interval to one allowance. Exclude idle time, user waits and platform processing outside the task. Preserve usage across sessions, agents, interruptions and revisions of the same effort. Report gaps without inventing time.
- **Review rounds.** Pass the numbered stage in the skill via `--round-number` with cumulative seconds in `--work-used` and `--review-used`. For a finite budget, skip dispatch if the review balance is exhausted. If a required stage cannot fit, report the shortfall and request an extension. At round start add `targetOffset`, `stopTestingOffset` and `hardOffset` to the clock. Share these deadlines with reviewers. A round may exceed its target only for necessary checks and delivery. Its hard limit is twice the target capped by the remaining review balance. Reserve the final sixth for reporting. Stop new checks at the cutoff and stop the round including any active reviewer at the deadline. Same-round supplements retain the deadlines. For later retests use the affected stage number and remaining balance. Preserve time for later required rounds.
- **Exhaustion.** Warn early if work may not fit. Stop the affected work immediately at its cap or a user stop request. Preserve outputs and records. Report elapsed and remaining seconds, completed work, issues, missing evidence and proposed extra time. Mark incomplete checks pending. Resume exhausted work only with an explicit increase. Recalculate shares for a revised total, retaining usage. Record authorized additions to just one allowance via `--work-extra` or `--review-extra` in seconds. Never count an increase twice.
- **Unlimited.** Keep percentages for priorities and record actual use. No stage, round or total deadline applies. Honor user stops, genuine blockers and approval points. For every option, finish promptly once the required evidence passes. Never reduce scope or standards to fit time or run out the clock.

# Verification decisions

Use this guide to decide what to investigate when a check fails. The [repository workflow](../../../../../AGENTS.md#game-skill-workflows) defines approval points. The [quality standards](../../../../../Books/QualityStandards.md) define the required evidence, performance conditions, scores and disqualifiers.

## Match a claim to evidence

| Claim | Minimum useful observation | If the result is unclear |
| --- | --- | --- |
| The mechanic works | Reproducible [rule or interaction check](game-flow.md#choose-evidence-by-behavior) tied to an agreed outcome | Reduce to the shortest real input sequence that separates success from failure. Check setup and seed. |
| A state reads clearly | [Gameplay views](review-rubric.md) before, during and after the transition at the intended distance | Compare the silhouette, timing and competing signals in the same scene. |
| Feedback is audible | [Firsthand listening](../../../../../Skills/review-game/SKILL.md#firsthand-listening) to the current mix with actions and timestamps | Isolate a cue to diagnose it, then listen again during play. |
| A performance change helps | [Matched release runs](../../../../../Skills/implement-game/references/acceptance.md#browser-performance-tests) with visual comparisons | Check renderer, actual resolution, device, route, load and measurement point before attributing the gain. |

## Decide what to repeat

1. Identify the earliest failing state. Record the input, expected behavior, observed result and player impact. Separate missing evidence from a reproduced defect.
2. Check the responsible rule, asset, timing or integration boundary. For model defects use [production checkpoints](game-3d-model-review.md#production-checkpoints). For recurring design failures use [design revision](game-brief.md#revise-a-decision).
3. Repeat the failed check and affected downstream checks on the corrected build. Include adjacent actions and shared scenes. Preserve the accepted thresholds.
4. Follow [developer testing](../../../../../Skills/implement-game/references/acceptance.md) and the [active development budget](../../../../../Books/QualityStandards.md#active-development-time). Apply [independent review](../../../../../Skills/review-game/SKILL.md#independent-review) to initial acceptance and each retest, within the [review time limit](../../../../../Skills/review-game/SKILL.md#review-time-limit).

## Handoff and decisions

For a new game or remake, obtain plan approval before implementation. Keep developer observations separate from the independent verdict. After a pass, wait for explicit publication approval. When a change affects an approved plan, follow [feedback and retesting](../../../../../AGENTS.md#feedback-retesting-and-publication). For a standalone task deliver only the requested stage.

## Reporting P2 to the user

Describe remaining polish items by scene and player impact. Separate them from failed requirements and missing evidence. Include reproduction steps, current findings and any dependency on a user decision. Use the [verdict rules](../../../../../Skills/review-game/SKILL.md#verdicts) for formal results and the [publication workflow](../../../../../Skills/publish-game/SKILL.md) for release.

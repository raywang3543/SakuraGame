# From a brief to a playable design

Use these questions while writing the [core design](../../../../../Skills/plan-game/references/plan-contract.md#game-designmd). Follow its section order, identifiers and parameter counts. Keep the player's original requirements distinct from experience targets and implementation assumptions using the [design workflow](../../../../../Skills/plan-game/references/design-workflow.md#1-summarize-the-brief-and-choose-a-design-approach).

## Make the idea recognizable

- What can a player recognize in the first two seconds from the camera, layout, character scale and available actions?
- Which repeated decision or physical action carries the enjoyment of this genre? What changes if the player chooses differently?
- How does the session end or continue? Choose an outcome natural to the [primary loop](game-genres.md), including ongoing goals where appropriate.
- What distinctive rule changes a familiar decision? What is the most memorable moment, and which visible or audible change proves it happened?

For a delivery game, a fragile load might make the shortest route risky. A player can brake before a turn or take a longer path. The climax could be the final crossing as the load shifts and the destination comes into view. Compare routes with equal starting conditions and check whether players can anticipate the risk.

## Prepare the handoff

| Design question | Where to resolve it |
| --- | --- |
| How does the player act, recover and learn? | Use [controls and camera](game-3c-modules.md), [feedback](game-feel-craft.md) and [systems](game-design-system.md). Walk through the first meaningful input, a mistake, recovery and the next decision. |
| What makes this world distinct? | Set one [art direction](game-stylization.md) in `art-plan.md` and link it from the core design. Match the gameplay camera, signs of danger and intended capture for the cover. |
| How will players hear changes? | Give each [sound](game-audio.md) a purpose and trigger in `audio-plan.md`. Identify intentional silence. |
| Which choices need evidence? | Use [research](game-lookup.md) for uncertain assumptions. Tie the highest-risk features to [observable checks](../../../../../Skills/plan-game/references/acceptance.md) and the [engineering approach](game-flow.md). |

## Revise a decision

Check the smallest assumption that explains the failure. If a jump falls short, compare takeoff speed, available runway and gap width before changing the entire level. If the action itself keeps failing, follow the [iteration guidance](../../../../../Skills/plan-game/references/design-workflow.md#3-write-the-core-game-design). Record the reason for the change and update affected plans, assets and checks together. Reconfirm plan changes under the repository workflow.

# Playable ads

Use this guide only for an explicitly requested playable ad. Follow [ad acceptance](../../../../../Skills/plan-game/references/acceptance.md#playable-ads) and the [SakuraGame engineering workflow](game-flow.md). Default to portrait Web and a short solo session. Use the approved orientation, inputs, language and delivery target. Include only the [requested interface elements](../../../../../Books/QualityStandards.md#clean-gameplay-visuals) in the plan. Confirm any platform constraints that affect the design before implementation.

## Plan a short playable arc

Pick one action from the [primary loop](game-genres.md). Let the player experience the action and its consequences before introducing a harder decision. Choose a short, representative sequence of levels. A first design might use three short levels over 30–60 seconds. These timings and difficulty values are tuning examples.

| Beat | Player experience | Evidence |
| --- | --- | --- |
| First frame | The scene, controllable object and goal are visible. The first action is available immediately. | Capture the first playable frame and the first response. |
| First success | A safe, legible choice produces a visible result within a few inputs. | Show the input and the state change that earned the result. |
| Rising pressure | A limited resource, tighter path or approaching threat makes the next choice consequential. | Compare a skilled route, a recoverable mistake and a loss where applicable. |
| Twist | Keep the controls familiar and change one decision, such as which gate is safe or which obstacle moves. | Demonstrate why the earlier tactic needs to change. |
| Result | Show the actual outcome, an appropriate next action and a separate replay option. | Reach each designed result through real play and verify its controls. |

For fixed levels follow the [per-level configuration rules](../../../../../Skills/plan-game/references/plan-contract.md#per-level-configuration). Group pacing, resource limits, hint delays and difficulty settings by purpose. Keep localized copy and any approved destination separate from gameplay tuning.

## First input and tutorial

- Put the gesture on the real target from the first playable frame. Trace the actual tap, drag or hold. Keep a drag path clear of important labels. Pair the gesture with a short localized instruction where approved.
- A valid first action applies the real rule and gives immediate feedback. An off-target input neither scores nor consumes a life. Dismiss the gesture on the first valid action. If the plan calls for it, show guidance again after inactivity.
- Keep the first guided move safe. Introduce irreversible choices only after the consequence has been demonstrated. Prevent input held through a transition from accidentally accepting the next choice.
- Distinguish waiting for the first action from an active round. A tutorial animation can continue while gameplay waits. Record when hazards and timers begin.

## Difficulty and outcomes

Compare ordinary and difficult routes at fixed starting conditions. Make difficulty observable through spacing, competing targets or a shorter decision window. Protect the opening move and preserve at least one feasible route. For generated puzzles replay a legal solution for each representative board.

For a resource that only depletes, a useful pressure measure is the fraction of its initial value spent. Compare the peak by level. For example, aim below 0.35 during the introduction and around 0.6–0.9 during a close recovery. If the resource refills, record the lowest remaining amount and the reason for each refill. Tune the curve against real play.

Define the expected idle outcome **after play starts**. A moving threat can reach the defense line. A turn-based puzzle can wait for the next move. For a planned time limit, specify its start, expiry and tie rule. Check immediately before, at and after expiry. A test runner timeout provides no evidence of a gameplay loss.

## Layout and feedback

Use the actual Flutter layout constraints and safe areas. A 390×844 logical-pixel phone is a useful portrait reference. For example, reserve the upper band for approved progress information, the center for gestures and the lower band for controls. Leave space for the host's close control. On short screens reflow the bands before reducing touch targets. Preserve the current round across resize.

- Reserve room for the largest number and longest translation. Anchor feedback to the affected object. Merge rapid rewards on a single target when separate labels would obscure it.
- Give the result panel priority over clear banners, warnings and tutorial hints. Keep active targets visible during a gesture. Recheck orientation and each promised [control path](../../../../../Skills/plan-game/references/plan-contract.md#ui-control-mappings).
- Use [proportional feedback](game-feel-craft.md) and [scene audio](game-audio.md). Verify real gesture activation, muted play and reduced motion. On suspension pause the appropriate clocks and audio. Resume only when all pause causes have cleared.
- For crowds, separate the simulated count from any approved visual aggregation. Verify that the display communicates the actual advantage and that collisions and rewards remain correct. Measure the heaviest state under the [performance standard](../../../../../Books/QualityStandards.md#performance-and-runtime-logs).

## Results, replay and call to action

Present the result automatically after the final action settles. Keep enough of the final view visible to explain the outcome. Use a short title and one useful consequence or tip. Match the message to actual progress. On failure make the recovery route clear.

The call to action (CTA) and replay have separate handlers. Ignore the release of the gesture that ended play. Only deliberate CTA activation can request the approved destination. Guard repeated taps. If a destination is pending, verify the local intent without external navigation. Confirm that a blank-area tap, timer, resume or replay cannot activate the CTA.

State whether replay retries the lost level or resets the whole session. Restore the intended counters, actors, timers, input state and sound once. Retain earlier progress only if the plan specifies it. Try repeated replays after both outcomes.

## Genre examples

Choose examples that fit the brief. The final column suggests a comparison to include in the feature's acceptance case.

| Genre | Action and progression | Observable check |
| --- | --- | --- |
| Racing | Hold to accelerate, steer around warned gaps and pass rivals on a boost line. | Release slows the car. A clean overtake changes rank as the cars cross. |
| Runner with math gates | Steer through visible arithmetic gates before the final opponent. | Recompute each change from the chosen gate. Compare a strong route and a missed multiplier. |
| Party race | Choose gear before each terrain change. Preview ice or a gap before selecting skates or wings. | The matching gear gives a visible advantage in the next zone. |
| Swim race | Steer through bends, draft and collect boosts ahead of the finish. | Verify a passable course and recovery after a bumper hit. |
| Swirl stack | Drag a cone under a falling stream. Rapid corrections cause leaning. | A stable path reaches the goal. A wobble warns before a topple. |
| Crowd battle | Aim a stream of units through multipliers to push a front line. | Compare gate arithmetic, visible pressure and the final boss outcome. |
| Hero defense | Move an auto-firing squad to reach a pickup without exposing the base. | The squad stands still without movement input and fires only at eligible targets. |
| Idle tycoon | Gather, deliver, serve and spend on an upgrade that changes the next trip. | Trace stock and cash through each transfer. Verify the upgrade changes throughput. |
| Gem puzzle | Swap neighboring gems to clear blockers. Teach a power-up on the first board. | Resolve cascades before another swap. Verify the board can be cleared within its move budget. |
| Drop puzzle | Clear support tiles so a payload falls into a receiver. | Check that each payload falls only after its support clears and counts exactly once. |
| Tower climb | Pick a weaker opponent, absorb its strength and choose the next floor. | A legal order reaches the boss. A stronger target gives a warning. Check idle behavior against the agreed rule. |
| Pull the pin | Guide the first safe pin. Later choices release particles or expose a hazard. | Verify the opening cannot fail. Compare safe and hazardous orders on a later puzzle. |
| Jam sort | Select a vehicle with a clear route to a carrier or spare slot. | A blocked move preserves the board. Test the final free slot and the last departure. |
| Eat and grow | Steer toward smaller prey and away from warned lunges. | Check size thresholds and camera framing before and after growth. |
| Card battle | Drag a card into a legal region and spend regenerating energy. | A canceled drag costs nothing. One placement spends once and changes the lane. |
| Gallery or defense shooter | Aim at approaching targets and expose a weak point. | Compare armored hits, weak-point hits and a breach at the defense line. |
| Adventure | Collect keys, read rhythmic traps and bring treasure to an exit. | Test locked doors before and after pickup and verify the guardian's shortcuts. |

## Example of a replayable input sequence

For a guided pin puzzle, capture the opening with the safe pin indicated. Tap empty space and verify that the remaining moves and reward stay unchanged. Pull the indicated pin, record the release and check that one action is counted. On the next board compare a successful route with a hazardous order. Replay the lost board and check that the new gesture starts with fresh state.

Repeat with a pause immediately before the final release. Inspect the score, the result panel and the number of CTA requests before and after resuming. The release that completes the puzzle must produce zero CTA requests. A subsequent deliberate CTA tap should produce exactly one local request.

## Review the ad

Use the same feature IDs for repeatable rule checks and gameplay recordings. Record the build, inputs, elapsed time, device, viewport and observed outcome. Test the shortest and longest supported layouts, locales and replay paths. Distinguish the tutorial capture from the active-play cover.

If scoring is requested, follow the [six-category scoring rule](../../../../../Skills/plan-game/references/acceptance.md#playable-ads). Use 0 for an observed failure, 1 for partial fulfillment and 2 for the complete planned behavior. Mark missing evidence Unverified. The [game quality standards](../../../../../Books/QualityStandards.md) still apply.

| Category | Evidence for full credit |
| --- | --- |
| First frame | The player can act immediately and sees the result where the action occurs. |
| Tutorial | The hint identifies the real target, accepts the gesture and dismisses or returns at the intended time. |
| Difficulty curve | The first success, pressure and changed decision are observable. Designed outcomes match the rules. |
| Result and CTA | Each end state is reachable. A deliberate activation emits one intent. Replay resets the intended state independently. |
| Audio and runtime | The planned mix or intentional silence holds through activation, pause and replay. The build meets the approved host constraints. |
| Layout and scaling | Controls remain reachable and localized content stays legible without obscuring the action or host controls. |

## External delivery

Record the intended host, CTA behavior, permitted destinations and any additional packaging or distribution request. For an explicitly requested network export verify its current size, file, lifecycle, storage, navigation and SDK requirements against the provider's specification. Test the actual package in its target container. Keep the playable Web build and any network-specific deliverable clearly identified. Follow the [publication workflow](../../../../../Skills/publish-game/SKILL.md) for a SakuraGame release.

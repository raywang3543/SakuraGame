# Feedback timing and readability

Apply [game feel and systems](../../../../../Skills/plan-game/references/mechanics.md#game-feel-and-systems) to each major action. Identify the trigger, where the player is looking, the response they need and the next moment they can act. Use the same event to coordinate animation, effects and [audio cues](game-audio.md). Keep outcomes in the simulation.

## Scale feedback to the event

These are starting points for an action game. Tune in the actual camera and mix. A deliberate pause is useful only when it makes the result clearer.

| Event | Motion and contact | Optional local hold | Supporting cues |
| --- | --- | --- | --- |
| Select or collect | Short compression and release at the target | None | A transient tick and a small glint |
| Parry or solid hit | Brief recoil on the attacker and a directional reaction on the target | 45–70 ms | Directional sparks and a distinct impact |
| Boss break or decisive counter | Stronger displacement followed by a readable recovery | 80–120 ms | A short pulse, a change of rhythm and room in the mix |

For a local hit-stop, briefly freeze the participants affected by the impact. In network play keep shared rules and local presentation clocks separate. Specify whether movement, hit windows and animation clocks pause together. Keep camera settling and interface transitions responsive. Buffer eligible inputs, define which action may interrupt another and consume each accepted command once. Test a press during the hold, at release and immediately afterward.

## Make contact believable

For close combat compare distance, facing, line of sight and target height before assisting an attack. Clamp a forward lunge to the remaining nonnegative distance outside the desired separation. If actors already overlap, resolve separation independently. Verify a miss beside the target and a strike at the edge of reach.

Show anticipation, contact and follow-through from the gameplay camera. Direct sparks and recoil along the contact direction. Keep a planted foot stable through the strongest pose. For articulated actors check [joint and grip continuity](game-3d-animation.md#verify-motion-in-play).

## Keep the next action readable

- Let a warning show both location and time. Pair a contracting ring with a changing contour or a sound that resolves at impact. Keep the safe region visible at maximum effect density.
- Compare minor and major events in the same shot. Reduce competing trails, flashes and camera movement before making the main cue brighter. Check reduced motion and muted play.
- Test the longest permitted readout beside the busiest action. Anchor it to a safe region, account for text expansion and keep touch targets clear. Follow [interaction checks](game-3c-modules.md) for input and camera behavior.
- Replay the same input after tuning. Mark the command, first response, contact and return of control on a timeline. Inspect delays and duplicate feedback at ordinary speed and frame by frame.

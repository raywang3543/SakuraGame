# Gameplay and interaction

Identify the repeated action, immediate feedback and next decision. Choose one primary loop by the core verb and add a secondary loop only for complementary rules. Mark numerical starting points `[assumption]` until playtesting.

| Primary loop | Source of enjoyment | Questions to test |
| --- | --- | --- |
| `puzzle-pressure` Spatial puzzles | Plan within limited space, information and moves | How is solvability guaranteed? Can players distinguish available, partly covered and hidden objects? How do they spot and resolve a nearly full tray? |
| `strategy-combo` Strategic combinations | Understand risks before choosing among builds with scarce resources | Which choices and builds work? How are synergies, costs, enemy intent and counters shown? |
| `skill-flow` Timing and control | Gain through timing, routing or control | How does safe practice lead to pressure and combined challenges? Can players recover from common mistakes? Does mastery reliably help? |
| `progression-rng` Progression and random rewards | Decide, progress and earn rewards that change later choices | When does progress first appear? What are the sources and sinks? What limits unlucky streaks? How are caps and invalid states checked? |
| `sandbox-explore` Sandbox and exploration | Set goals using landmarks, routes and interactive states | Can players orient themselves, reach targets and see responses? Can camera, movement or transitions lock up? What ends play? |

### Set initial targets for the selected loop

Use relevant starting points only. Mark them `[assumption]`. User-defined pacing, rules and budgets take precedence.

| Primary loop | Initial targets and common failures |
| --- | --- |
| `puzzle-pressure` | Fast games can offer a win in 10–20 seconds, then add space pressure and limited recovery. Require checks for impossible layouts, unintended occlusion and missing capacity warnings. |
| `strategy-combo` | Offer at least two viable choices at key decisions and two winning strategies after progression. Check for dominant choices crowding out combinations and imperceptible upgrades. |
| `skill-flow` | Increase difficulty gradually, reward mastery and allow near-miss recovery or post-hit protection. Try about 0.4 seconds for survival action. Check for inevitable early deaths, flat difficulty and skill-independent results. |
| `progression-rng` | Fast modes can offer noticeable early growth every 20–30 seconds and guaranteed rewards to limit droughts. Unlock new decisions. Check for repeated taps without feedback, overflow and premature level caps. |
| `sandbox-explore` | Provide landmarks and responsive objects. Check clipping, falling out, sticking and camera obstruction. Base outcomes on exploration, missions or branches. Specify what truly counts as victory when needed. |

## Controls, camera, and space

- **`discrete-ui`**. Show availability and failure for taps, drags and turns. Separate cards, cells and drop targets from the board and preserve clues under partial occlusion. Keep costs, remaining space and threats scannable. Consider drag previews, duplicate submission guards and a full HUD. Start touch controls at 48–56 CSS pixels.
- **`realtime-2d`**. Define actions and screen space before camera and collision. Platformers can start with 80–120 ms of coyote time and about 100 ms of jump buffering. Specify variable height, checkpoints, exits and expected behavior at speed, across frame rates, with opposing keys, focus loss and touch cancellation.
- **`realtime-3d`**. Size doors, bridges, slopes, vehicles and tight spaces for both collider and camera. Document camera avoidance, easing, portrait framing, wall sliding and escape rules. Require finite positions and velocities, clear ground contact and recognizable player and target silhouettes throughout.

Define drift entry, hold and recovery, landmarks, laps and rank for racing. Specify threat warnings, visibility and spatial cues for horror exploration. Define text advance, state choices, endings and recap for narrative games. Derive other genres' outcomes and difficulty from their core verbs.

## Game feel and systems

- Give major actions at least three proportionate channels such as movement, visuals and sound. Distinguish minor, medium and climactic events. Show causes and consequences of success, hits and failure. For hit stops plan input buffering, target response and follow-through.
- Warnings should convey location along with timing or direction. Use safe areas and relative HUD positioning. Preserve readability at peak density and zoom. Combine color, shape, motion or audio for key states.
- Teach a few combinable actions through safe practice, combined tests and a climax. Progress and rewards should change future choices. Document economic sources, sinks and runaway feedback to curb.
- Check jump range against gaps, vehicle and camera dimensions against passages, and win thresholds against reachable scores. List the most influential parameters in the [configuration plan](plan-contract.md#config-planmd) when required. Expand observable outcomes per [acceptance rules](acceptance.md).

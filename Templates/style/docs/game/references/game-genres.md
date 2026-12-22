# Core loops and genre choices

Use [gameplay and interaction](../../../../../Skills/plan-game/references/mechanics.md) to choose the primary loop and initial tuning assumptions. Select a complementary loop only when it changes a player decision. Keep the genre chosen in the brief. Choose [controls and camera](game-3c-modules.md) separately from the loop.

## Make the loop observable

### Puzzle and space pressure (`puzzle-pressure`)

In a tray puzzle the player trades current space for access to future matches. Let the player see which pieces are selectable, which are partly covered and which are genuinely hidden. Introduce one safe placement, then force a choice between freeing a slot and uncovering a needed piece.

For generated layouts, preserve a solution path or check the generated board with a solver. Replay legal actions against the actual rules. Test the last free slot, an interrupted drag and the order of simultaneous clears. A run that happens to finish gives evidence for that board only.

### Strategy and combinations (`strategy-combo`)

Give the player a scarce resource, a visible threat and competing ways to respond. A defensive card might buy time for a slower engine while a direct attack protects a fragile ally. Show costs, order of resolution and the consequence of each choice.

Compare a coherent build, a plausible alternative and an unfocused sequence under the same seeds. Look for dead hands, an option that dominates regardless of setup, or a combination whose payoff players cannot perceive.

### Timing and control (`skill-flow`)

Start with room to practice a turn, dodge or jump. Increase pressure through spacing, timing or combinations. A close recovery should leave a recognizable opportunity for a better move next time.

Compare early, on-time and late inputs. Look for unavoidable hits, delayed recovery or opponents that teleport into position. For score play compare survival or milestones at equal elapsed time. Check the [feedback sequence](game-feel-craft.md) around both success and failure.

### Progression and random rewards (`progression-rng`)

Make an upgrade change the next decision. For example, an extra worker can open a second route while a storage upgrade lets the player postpone a trip. Expose the trade-off before spending. Use [economy checks](game-design-system.md#balance-resources-and-rewards) for droughts, caps and runaway growth.

Compare ordinary and unlucky runs through the first meaningful upgrade. Check empty inventory, insufficient currency, full storage and the highest supported value. Repeated actions should continue to produce understandable results.

### Exploration and open worlds (`sandbox-explore`)

Use a visible landmark to suggest a destination and a change in the world to acknowledge arrival. Give the player a reason to revisit an earlier route. For a branching story, reveal the consequence of a prior choice in a later scene.

Test reachable and unreachable paths, camera escape from tight spaces and returning from an interaction. Use a discovery, construction, mission or story outcome appropriate to the design. Preserve open-ended play when no win or loss is intended.

## Genre-specific probes

| Genre | Situation to exercise |
| --- | --- |
| Platformer | Leave a ledge at speed, jump just before landing, vary hold time, miss a landing and resume from a checkpoint. |
| One-button action | Hold through a restart, then release and press again. Check that the new round receives only the intended action. |
| Racing | Enter, hold and release a drift. Compare route landmarks, rival lines, checkpoint order, laps and rank. |
| Horror or escape | Follow spatial clues in both light and shadow. Check that warnings and required interactions remain perceptible. |
| Narrative | Distinguish completing a line from advancing it. Follow each meaningful branch to an outcome and verify remembered choices. |
| Co-op survival | Compare threat cues and ally recovery from the viewpoints of both players. Verify shared outcomes using the [LAN checks](game-flow.md#choose-evidence-by-behavior). |

For an explicitly requested [playable ad](game-playable-ad.md), adapt the loop to a short session with a clear first action and a distinct ending.

# SakuraGame engineering and verification

Use this guide to map a design to the Flutter Web application and choose how to verify player actions. Follow the [repository workflow](../../../../../AGENTS.md#game-skill-workflows) for the requested task and [environment guide](../../../../../Books/Deployment.md#environment-and-tool-versions) for tool versions.

## How to use this library

Start with the [design workflow](../../../../../Skills/plan-game/references/design-workflow.md) for planning, the [implementation skill](../../../../../Skills/implement-game/SKILL.md) for approved work and the [review skill](../../../../../Skills/review-game/SKILL.md) for acceptance. These references supply design questions, examples and ways to diagnose defects. Keep project decisions in the plans and use the package guides for API details. Register adopted visual references under the [source and citation rules](../../../../../Skills/plan-game/references/art-references.md#documentation-and-citations).

## Map the work

| Question | Decision and source |
| --- | --- |
| Where does the design live? | Write the [project plans](../../../../../Skills/plan-game/references/plan-contract.md) in `project/plans/`. Use [brief questions](game-brief.md) to connect mechanics to evidence. |
| Who owns the rules? | Keep game state, simulation, progression, UI and session policy in `project/game/`. Map inputs to actions before applying rules. Render and play feedback from the resulting state. |
| Which packages are needed? | Include all [mandatory plugins](../../../../../Skills/plan-game/references/plugins.md#mandatory-plugins). Follow [plugin selection](../../../../../Skills/plan-game/references/plugins.md) and [integration](../../../../../Skills/implement-game/references/packages.md). Choose the host by dimension. Use [3D animation](game-3d-animation.md) for moving models and [2D animation](game-2d-animation.md) for sprites. |
| How do assets reach the player? | Follow [asset production](../../../../../Skills/implement-game/references/assets.md#asset-directories) and [GameAsset](../../../../../Books/packages/GameAsset.md). Verify the packaged keys in the release build. Release scene-owned resources on replacement. |
| What should happen on interruption? | Define loading, retry, loss of focus, pause, cancellation and restart. Prevent early inputs and late callbacks from changing the next session. Use [audio session rules](../../../../../Books/packages/GameAudio.md#enable-audio-and-manage-sessions). |

## Choose evidence by behavior

Use stable feature and acceptance IDs across plans, implementation and evidence. For a hybrid game combine the relevant rows.

| Behavior | Reproduce | Observe |
| --- | --- | --- |
| Rules and balance | Save the seed, initial state, action sequence, time step and planned stopping point. Run the actual rules with skilled, weaker and idle inputs where meaningful. | Compare legal moves, resource limits and the designed outcome. For an endless run compare milestones or survival. For open exploration use reachable goals. |
| Real-time movement | Repeat acceleration, collision, reversal, recovery and restart at representative frame rates. Record elapsed time and state alongside input. | Inspect finite positions, clearance, response timing and camera continuity in consecutive frames. |
| Interaction | Exercise each standard input independently and each promised XR combination per the [control mappings](../../../../../Skills/plan-game/references/plan-contract.md#ui-control-mappings). Include focus changes and recovery. | Check one result per intended action, visible feedback and a way back from each state. |
| LAN | Follow [GameNet](../../../../../Books/packages/GameNet.md) and the approved transport. Create and join a room, exercise concurrent actions, disconnect, recover and leave at target capacity. | Compare authority, player identity and shared outcomes across devices. Distinguish local rehearsals from cross-device verification. |
| XR | Follow [mode-specific checks](../../../../../Skills/plan-game/references/acceptance.md#on-device-xr-testing) on supported devices. | Verify view alignment, tracking, interactions, fallback and exit. Count one simulation step across all views. |

## Example of a reproducible check

For a gate opened by a switch, record the initial gate state, a press, a held input and a release. Check the state change count in the rules. In the browser, approach from both sides while the gate opens. Compare visible clearance with the collision boundary, then restart midway and repeat. Record which input produced each observation and the exact build used.

Follow [verification decisions](game-gates.md) for handoff. Keep diagnostic controls and measurements outside the player view.

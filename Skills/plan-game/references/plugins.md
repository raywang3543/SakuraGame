# Plan local Flutter plugins

## Mandatory plugins

Include and integrate all three local plugins for every game. The same rules apply to new games, remakes, existing projects, local changes, and fixes. Older plans are no exception.

| Template directory | Dart package | Responsibility |
| --- | --- | --- |
| `GameAsset` | `game_asset` | Load game assets |
| `GameAudio` | `game_audio` | Manage game audio |
| `GameInput` | `game_input` | Adapt player input |

- Give each its own row in `plugin-plan.md` and check directory, purpose, and dependencies. Resolve omissions and update the development plan before delivery in every branch.
- During implementation verify project copies, direct app dependencies on all three packages, actual resolution paths, and applicable runtime integration. Return incomplete lists to planning and [install missing packages](../../implement-game/references/packages.md). Missing packages never excuse skipping work or checks.
- Intentional silence, no music, or no standalone assets affect production and runtime behavior only. Keep all three dependencies and verify the planned behavior. Never add unused assets or play sounds merely to prove integration.
- Check each package independently during acceptance. A confirmed missing mandatory entry or integration fails a required item and blocks acceptance. Mark insufficient evidence Unverified, never Not applicable.

## Package selection

First list all [mandatory plugins](#mandatory-plugins). Use questionnaire answers and `game-design.md` to select additional packages. In `Templates/project/packages/` read the actual `pubspec.yaml` and guides to check Dart names and dependencies.

| Selection condition | Template directory and Dart package |
| --- | --- |
| Dimension | Choose one host. Use `engine2d` (`kinetic_engine_2d`) for 2D or `engine3d` (`kinetic_engine_3d`) for 3D. |
| 3D locomotion blending, animation states, procedural joints, masked layers, mixed GLB and procedural motion, retargeting, IK, dynamic bones or ragdolls | Include [GameAnimation3D](../../../Books/packages/GameAnimation3D.md) (`game_animation_3d`, directory `GameAnimation3D`) with `kinetic_engine_3d`. Skip for 2D, static models and simple transforms. A single looping clip can use engine3d directly. |
| Any of `mobile_vr`, `webxr_vr`, `webxr_ar`, `webxr_mr` in 3A, or explicit XR requirements in an [older plan](plan-contract.md#manifestjson) | Keep `kinetic_engine_3d` (directory `engine3d`). Automatically add [`game_xr`](../../../Books/packages/GameXR.md) (directory `GameXR`). List each once. Skip GameXR for ordinary 2D or standard 3D alone. |
| Play mode | For LAN add `GameNet` (`game_net`). For the built-in WebRTC route also add `GameNet/flutter_adapter` (`game_net_flutter`). |
| Gameplay requirements | Select `GameConfig` (`game_config`) for per-level data or other configuration needs. Use `GameAI` (`game_ai`) when behavior trees coordinate agent decisions. |
| Runtime language models | Select [GameLLM](../../../Books/packages/GameLLM.md) (`game_llm`, directory `GameLLM`) for in-game model profiles, generated NPC dialogue or narrative, natural-language commands, or model-driven decisions and tool calls. |

GameLLM is optional. Omit it for scripted dialogue, behavior trees alone, and content generated only during development. Select GameAI and GameLLM independently. A single-player game can call a model without GameNet. For a selected GameLLM feature, follow the [access decision](intake.md#runtime-language-models) and [planning requirements](plan-contract.md#runtime-language-models). Include `game_llm (directory GameLLM)` once as a direct dependency with `None` in the local dependencies column.

Link each plugin in `plugin-plan.md` to specific features. Reference the list in the development plan. Include applicable integration and acceptance needs for web gamepads, pointer and touch, room signaling, and multi-client synchronization. Integrate pointer interactions through Flutter or the engine host.

For GameAnimation3D, identify motion sources, named joints, masks, contact phases and IK chains in the art plan. For [contact or dynamics](../../../Books/packages/GameAnimation3D.md#constraints-and-dynamics) list targets, motion limits, collision proxies and recovery states. Use the game physics integration separately for interactions with live rigid bodies. Specify transitions, interruption rules, event timing, visual update rates and in-game checks in the development plan. Keep gameplay and hit detection in the simulation.

Default to GameNet WebRTC for LAN. Consult [GameNet capabilities](../../../Books/packages/GameNet.md) and [signaling startup](../../../Templates/project/packages/GameNet/README.md#start-signaling) before choosing player count. This route supports 2–4 players. Specify who runs signaling, how to start it, client access, and same-origin or cross-origin configuration. Plan room creation, joining, synchronization, and recovery tests at target capacity. If exceeding defaults, record a feasible alternative and existing evidence of web transport and capacity. Document room-layer replacement boundaries and verification if relevant. Deliver pending decisions or unconfirmed core capabilities as open items.

## Handoff checklist

Obtain Dart names and known transitive local dependencies from each template's `pubspec.yaml`. For existing projects inspect `project/game/pubspec.yaml` and `project/packages/` too.

Keep one table in `plugin-plan.md` with the literal header `| Package | Purpose | Dependencies |` in every language. Include every required local plugin and transitive local dependency once. All three mandatory plugins must be direct app dependencies. Start rows with a pipe. Begin the first cell with the Dart package name from `pubspec.yaml`. An optional link must resolve from the final `project/plans/` to the package's `pubspec.yaml`. Follow the name with its relative template directory in the form (directory `GameNet/flutter_adapter`). Write “None” for no dependencies. Explain the feature and why the dependency is direct or transitive. Check `dependencies` recursively, distinguishing local path dependencies from SDK and package manager dependencies.

List `game_audio` as depending locally on `game_asset` and give `game_asset` its own row. Link the list from the development plan. Document existing packages, sources and web capabilities to verify, and integration and acceptance needs. Leave copying, `pubspec.yaml` edits, and dependency resolution to implementation.

## Optional supplementary plans

Determine scope from individual package entries in the first column of `plugin-plan.md`. Include the [configuration plan](plan-contract.md#config-planmd) when `game_config` is listed and the [behavior tree AI plan](plan-contract.md#ai-planmd) for `game_ai`. Omit plans for unlisted packages.

For `game_llm`, keep simple calls in `development-plan.md`. Use a separate [llm-plan.md](plan-contract.md#runtime-language-models) for complex interactions such as multiple personas with shared memory or multi-step tool calls. GameLLM alone requires no behavior tree plan.

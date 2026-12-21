# Web game design workflow

After the question-by-question interview and all `Books/packages/` plugin guides required by the [skill entry point](../SKILL.md#finalize-and-hand-off-the-plan), plan against confirmed constraints, the Flutter Web project and actual references. Document decisions in six main files and applicable supplements. Limit writes to plans, art references and notes under `project/plans/`. Assign remaining work to implementation.

Use this workflow for new games, full remakes and incomplete plans. For one existing answer use [single-answer edits](questionnaire-edit.md). Follow the local workflow and artifact contract. Ignore upstream project tiers. Consult relevant resources below for actual gameplay, assets and devices. Use their tool, production, playtest and publishing instructions to plan handoffs.

## File creation order

1. **Write core files directly.** After organizing answers, create or update `manifest.json` and `game-design.md` in `project/plans/`. Record confirmations and assumptions. Define gameplay, controls, camera, direction and asset purposes, variants and counts. Draft the inventory now if useful.
2. **Prepare art references and plugin lists in parallel.** Consult [art references](art-references.md). From `remake-game`, follow [remake concept updates](art-references.md#update-concept-art-for-a-remake) to identify scenes needing new images. Otherwise follow the [concept art workflow](art-references.md#generate-concept-art) for target gameplay views and a reference index by major scene. Apply [package selection](plugins.md#package-selection) to answers and design to write `plugin-plan.md`.
3. **Write supplementary plans in parallel once prerequisites are met.** Use the table below. After art references and plugins are settled, finalize `asset-scope` filenames in the design based on actual formats and scope. Use them in detailed entries.

   | Plan | Prerequisites and delivery |
   | --- | --- |
   | `development-plan.md` | Finish core design and `plugin-plan.md`. Link directly to the plugin list. |
   | `art-plan.md` | Finalize design and complete art reference preparation. |
   | `audio-plan.md` | Once `game-design.md` defines gameplay and scenes, proceed alongside plugins and art references. |
   | Configuration and behavior tree AI | Finish design and plugins. Determine files per [optional supplementary plans](plugins.md#optional-supplementary-plans). |

4. **Deliver on completion.** Register adopted references in `manifest.json` and link applicable supplements from `game-design.md`. Use shared feature IDs for mandatory checks. Follow [file delivery](plan-contract.md#file-delivery) for retired sections and record open questions.

## 0. Establish the starting point

After the interview choose a route based on project state, explicit choices and attachments. Preserve confirmed inputs. Use prototypes and placeholder tests only as evidence of current state.

| Route | Planning action |
| --- | --- |
| New or continuing an owned project | Inspect project, plans and attachments. Start new work from the brief and existing work from verified gameplay, perspective, assets and test results. |
| New game, remake or specified demo | Reuse [effect demo findings](art-references.md#consult-effect-demos). Complete pending matches before writing. Record selected effects and implementation details. |
| Named gameplay reference | Verify the title through [targeted research](#2-research-before-finalizing) and extract applicable mechanics. Design original characters, names, stories, art and code. |

Consult the [Co-op 3D starter plan](../../../Templates/style/examples/coop-3d/design/plan.md) and [pending acceptance example](../../../Templates/style/examples/coop-3d/design/verification.md) where relevant for format and handoff. Their settings, values and tables are illustrative.

## 1. Summarize the brief and choose a design approach

Follow [game quality standards](../../../Books/QualityStandards.md). Start with a representative gameplay scene, then cover other major scenes. Define visibility, changes after input and permitted UI before implementation choices. Never cut confirmed scenes, variants or art details for agent time, tokens or effort. For budget or device limits seek quality-preserving options first and refer scope changes to the user.

Read the [game brief specification](../../../Templates/style/docs/game/references/game-brief.md), then apply relevant sources below. Mark explicit requirements `[locked]`, experience and acceptance goals `[target]` and inferred solutions `[assumption]`. Prioritize rights, platform, budget and user constraints before genre identity, legibility, acceptance and creative freedom. When locked choices conflict with verified capabilities, ask the user per [manual answers](intake.md#handle-manual-answers) and continue clear work. Log deferred conflicts, evidence and alternatives in `handoffBlockers`. Update affected design, supplements and checks after decisions.

Explain each decision and its basis at the start of `game-design.md`.

| Decision | Rules |
| --- | --- |
| 3Cs | Read [interaction and space](../../../Templates/style/docs/game/references/game-3c-modules.md) and [feel and legibility](../../../Templates/style/docs/game/references/game-feel-craft.md). Apply `discrete-ui`, `realtime-2d` or `realtime-3d` according to controls and camera. Record player actions, controls, camera, primary and secondary inputs, and outcomes or ongoing goals. |
| Primary loop | Read [core loops and genres](../../../Templates/style/docs/game/references/game-genres.md). Choose `puzzle-pressure`, `strategy-combo`, `skill-flow`, `progression-rng` or `sandbox-explore` and at most one complementary loop. Apply matching rules. Preserve the user's genre. When `genre` is `custom` derive the loop from the original `genreNotes`. |
| Implementation and testing | Read [engineering and verification](../../../Templates/style/docs/game/references/game-flow.md). Plan repeatable rules tests for rule-heavy games, automated state checks and browser play for real-time games, or both for hybrids. Match Flutter Web and existing local packages. |
| Research trigger | Identify the question or explain why existing evidence suffices. |

Use questionnaire choices for Web orientation, solo or LAN play and inputs. For explicitly requested playable ads read the [ad specification](../../../Templates/style/docs/game/references/game-playable-ad.md) and apply [ad acceptance](acceptance.md#playable-ads). Consult [game design principles](../../../Templates/style/docs/game/references/game-design-system.md) for deeper economics, feedback or perception work.

For [each XR mode](plan-contract.md#manifestjson) plan viewpoint, scale, reach, movement, recentering, feedback and [UI mapping](plan-contract.md#ui-control-mappings). Specify standard page orientation, check mobile stereo landscape split and frame headsets by device views. Document stereo legibility, spatial UI distance and passthrough backgrounds in the art plan. Define devices, browsers, permissions, switching and fallback in development. Use [on-device XR testing](acceptance.md#on-device-xr-testing) for performance budgets and evidence.

## 2. Research before finalizing

Use brief style and theme with [reference selection](art-references.md#choose-references-from-the-brief) to consult art and specialist guidance. Prioritize requested references and project materials. Reuse demo findings for new games and remakes. Register adopted sources in `references/art/index.md`.

For named references, typical layouts, complex physics or controls, guaranteed puzzle solutions or uncertain engine features, read [research rules](../../../Templates/style/docs/game/references/game-lookup.md) and define the question. When search is available make one or two targeted read-only queries, starting with the named work. Verify existing capabilities, extract examples and baselines, inspect minimal same-engine examples, then design an original solution. Without search document reasoned approximations, tunable parameters, unverified baselines and later tests.

Save actual findings and sources under `project/plans/references/research/`. Register visuals per [art references](art-references.md). Summarize each adopted source, spatial or visual conventions, mechanics, initial parameters and adaptation in about five to eight lines. Distinguish verified parameters from design defaults. Finalize simple self-contained requests directly.

## 3. Write the core game design

Use the [nine-section brief](plan-contract.md#game-designmd). Combine genre, 3Cs and feel with [gameplay and interaction](mechanics.md) to define specific actions, scenes and Web tests. For open styles derive medium, lighting and palette from gameplay and name conventions to avoid. For locked styles define perspective, silhouette and hierarchy.

Apply [mandatory checks](acceptance.md#mandatory-acceptance-and-state-tests) to scenes, thresholds and rationale. For tuning follow [core parameter counts](plan-contract.md#game-designmd) and give units, initial values or thresholds. Plan iteration order. Correct value deviations first. Revise and log targets or assumptions if the approach fails. Revisit the core action after two consecutive loop failures.

## 4. Plan implementation, assets, and review

- **Plugins**. Apply [package selection](plugins.md#package-selection) to answers and gameplay, inspect project and templates read-only and list all required local packages, purposes and dependencies in `plugin-plan.md`.
- **Development and acceptance**. Schedule in-game comparisons and polish for every game. Select relevant [visual review checks](../../../Templates/style/docs/game/references/review-rubric.md). Map [acceptance rules](acceptance.md) to Flutter Web, feature IDs, steps and evidence. Plan reproducible routes and boundaries for rules games and observable states, key frames and inputs for real-time games. Mark implementation checks Pending verification.
- **Art and media**. Set a shared direction per [art and assets](art-references.md), then split by purpose. For 2D use [file and screenshot rules](art-references.md#asset-files-and-screenshots). For 3D list GLB files and specifications per [model rules](art-references.md#3d-games) and separately define [map editor environment requirements](art-references.md#3d-environment-requirements). Embed available concept art there by scene. Link the shared direction in `art-plan.md` from the art section of `game-design.md`. Follow [media handoff](media-planning.md) for production order and candidate acceptance. Record sources, permissions, costs and integration tasks in development.
- **Audio**. Per [audio planning](audio-planning.md) specify uses, intended effects and final filenames for music and sounds. Cite source paths for reuse. Write new music as an [audio-make](../../audio-make/SKILL.md) brief explaining gameplay and scene changes. Give new effects separate prompts. List speech purposes in the core inventory. Deliver `audio-plan.md` even for silent or music-free projects and identify unused sound categories.

## 5. Save the plans

Follow the [artifact contract](plan-contract.md) for manifest, design, plugin, development, art, audio and applicable configuration and AI plans. Put gameplay, difficulty and mandatory checks in design. Link plugins from development and detail implementation and testing there. Put visual requirements in art and music/effect usage, intent and reuse or production specifications in audio.

Include locks, compatibility notes, feature references, asset and configuration paths, specialist details and level data in their files. Deliver `project/plans/` and adopted references.

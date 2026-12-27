# Edit an existing game plan

For every remake, finish collecting changes with [question 10](intake.md#total-development-time) before checking for unchanged answers or writing the plan. Start a fresh budget and planning record even if the selected duration matches the archive. For an ongoing effort, retain its approved answer and elapsed time unless the user changes the total.

## Choose the scope

For broad requests such as “Help me change the current game,” ask “Which aspects of the current game would you like to change?” Add “Select one or more.” For Chinese use the scope question and labels in [zh-CN.json](zh-CN.json). Show all options in the order below. Use a multi-select form if it supports multiple choices and an Other field together. Otherwise number the options in chat. Accept several numbers or names plus text, such as “1, 4, and add touch controls.”

| No. | Option | Check first after confirming details |
| --- | --- | --- |
| 1 | Art | Direction, scenes, characters, or UI in `art-plan.md` and relevant references. |
| 2 | Balance | Difficulty, balance, parameters, and level data in `game-design.md` and existing `config-plan.md`. |
| 3 | Gameplay design | Rules, controls, level objectives, and core loop in `game-design.md` and corresponding implementation and acceptance plans. |
| 4 | Music | Music, scenes, or playback rules in `audio-plan.md`. |
| 5 | Other (manual entry) | Locate plan documents from the description. |

Use scope selection only to establish intent. Carry forward specific requests and ask together for missing goals across selected areas. For Other alone, ask for a description. Follow the single-answer rules below where appropriate. Otherwise update affected sections and checks based on existing plans and actual dependencies, then [verify and deliver](#verify-and-deliver). If no plan exists, explain the gap and ask for a usable plan or an explicit request to create one.

## Identify the question

Read `project/plans/manifest.json`. Locate the question by number, name, field, or natural-language description using the [questionnaire](intake.md). “Switch to portrait” maps to question 7. Use the [normalization rules](intake.md#handle-manual-answers) and [options](options.json) to parse the new answer relative to the current one. “Add touch” appends to `inputMethods`. “Keep only touch” replaces the selection.

Ask only what is needed to resolve an ambiguous question, new answer, or conflict with another approved requirement. If the plan is missing, manifest unreadable, or old answer unclear, identify the gap and ask for a usable plan or explicit creation request. Reserve the full questionnaire for explicit full planning requests.

## Assess impact and edit

Compare answers including notes and selection sources. Outside a fresh remake, if mandatory plugins are present, the answer matches, and nothing else changes, tell the user directly. Otherwise minimize changes to affected manifest fields and invalidated constraints, assumptions, and derived fields. Check whether preset notes still apply. Keep `projectSlug` when changing only the display name.

Use this table to locate likely impacts. Trace actual references and feature IDs and change only passages reflecting or depending on the prior answer. Preserve user approvals for other questions.

| Question | Check beyond the manifest |
| --- | --- |
| 1 Title | Displayed game name across design and other plans. |
| 2 Description | Concept, introduction, and gameplay summary. For changes to actions, goals, or rules, check the loop, implementation, acceptance, and relevant supplementary plans. |
| 3 2D / 3D | Engine host, camera, spatial controls, art specs, development, and review. For 3D complete the [conditional questions](intake.md#conditional-3d-questions). After confirming 2D, remove both conditional fields, GameXR, and XR-only planning. |
| 3A Display and immersion | “Add” retains current modes. “Keep only” replaces them. Ask only for missing 3B selections for new XR modes. Remove interactions with deleted modes. Removing the last XR mode removes `xrInputs`, GameXR, XR designs, and checks. Keep at least one display mode. |
| 3B Spatial interactions | Check device capabilities, mapping, spatial feedback, fallback, and on-device tests for the changed mode. Preserve other modes and question 9. |
| 4 Genre | Gameplay approach, loop, difficulty, features, and tests. Check configuration, AI, plugins, and assets according to impact. |
| 5 Art style | Direction, references, materials, production specifications, and related visual checks. |
| 6 Theme | Concept, world, art, and references. Check affected events, assets, and sound. |
| 7 Landscape / portrait | Framing, HUD, safe areas, control layout, responsive behavior, and device tests. |
| 8 Single-player / LAN | `network`, rooms and disconnection, network plugins, integration, and multiplayer checks. Remove online-only rules and fields for single-player. |
| 9 Inputs | Update [control mapping](plan-contract.md#ui-control-mappings) columns for selected inputs. Check bindings, instructions, integration, and required tests individually. Verify mandatory plugins and update selections, purposes, or dependencies. |
| 10 Total development time | Recalculate the [schedule](plan-contract.md#development-planmd) and review limits. Preserve time spent on the same effort. A reduced limit may leave no time. Report this before continuing. |

For changes to dimension, art style, camera, or object movement, reassess affected assets under the [2D pixel art stacking rules](art-references.md#sprite-stacking-in-2d-pixel-art-games) and [frame animation rules](art-references.md#2d-frame-animation). Update `asset-scope.art`, the asset table, integration, and tests together.

Always check [mandatory plugins](plugins.md#mandatory-plugins) first. Fill gaps and synchronize acceptance criteria. For others check only affected packages and local dependencies under the [selection rules](plugins.md). Consult the [deliverable contract](plan-contract.md) for relevant art, audio, configuration, AI, or review constraints.

For remakes, [regenerate and clean up concept art](art-references.md#update-concept-art-for-a-remake) only if art assets change. Otherwise reuse references. Routine single changes may also reuse references. Mark obsolete images with the previous design in the index, update current links, and retain originals. On explicit request [regenerate affected scenes](art-references.md#generate-concept-art).

## Verify and deliver

When actions are added, removed, or changed, update corresponding mappings and test steps. Check each standard input and XR combination against [UI control mappings](plan-contract.md#ui-control-mappings).

Limit work to affected plans, reference notes, concept art, and crops in `project/plans/`. Preserve unrelated manual content, feature IDs, and filenames. Add or retire necessary supplementary plans, updating handoff scope and links under [file delivery](plan-contract.md#file-delivery). Address other plan gaps only when relevant to this change.

Verify actual files and sections written, changed fields, impacted IDs and links, and related acceptance checks. Report changes made, files edited, and resulting open items. For changed questionnaire answers include questions and new answers. For a remake or a changed total include the updated allocations. End the invocation here.

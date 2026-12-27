---
name: plan-game
description: Use a questionnaire to plan a new SakuraGame web game or a complete remake, or update an existing plan based on scope or specific requirements. Edit individual answers by question number, title, or natural language. Plan configuration, behavior trees and runtime language model features as needed.
---

# Plan a game

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

For the development budget run `"$P" -B "$S/scripts/time_budget.py" --manifest "$PROJECT_ROOT/project/plans/manifest.json"` after recording the answer.

Use the user's language for questions, options, recommendations, explanations, and replies unless they specify another language. For Chinese, use the [Chinese questionnaire strings](references/zh-CN.json) verbatim, including option labels. For English, use the wording in the intake guide and options table. Keep the same question numbers and manifest IDs in every language.

For new games and remakes, check the [effect demo findings](references/art-references.md#consult-effect-demos) first. Complete any missing steps and reuse existing findings.

Target `project/game/` for the Flutter web app. Create or update the planning documents in `project/plans/`, creating the directory if missing. For an existing project, inspect actual files to establish its state. For a new one, plan around the target directory. Limit workspace changes to plans, reference notes, and concept art. Leave plugin integration, development, and runtime verification to implementation.

Read the [game quality standards](../../Books/QualityStandards.md) before choosing a workflow. For new, remade, or incomplete plans, apply the [required quality checks](references/acceptance.md#required-quality-checks) to document visual targets, control feedback, and verification methods in the core design, art, audio, and development plans. For local changes, update only affected designs and checks and retain other approvals.

## Choose a workflow

Check and apply the [mandatory plugin requirements](references/plugins.md#mandatory-plugins) in every branch. For new and revised plans, each input in `manifest.json` under `inputMethods` must independently support every action in the standard interface. Each XR mode must cover all its actions through its `xrInputs` combinations. Document the [UI control mappings](references/plan-contract.md#ui-control-mappings) and require separate verification of every method for acceptance.

Choose the workflow based on the request.

- For new plans, complete remakes, or filling gaps in a plan, follow both sections below.
- If a number, name, or description identifies one existing questionnaire answer, go straight to [editing one answer](references/questionnaire-edit.md#identify-the-question). For explicit single-answer requests, resolve missing question details, replacement answers, or missing original plans within that branch.
- If the user wants to change the current game without specifying scope, first ask the [multiple-choice scope question](references/questionnaire-edit.md#choose-the-scope). For stated areas or specific requirements, reuse the information provided, ask only for necessary details, and update affected plan sections.

When entering from `remake-game`, decide whether to create images in every branch based on the actual impact on art assets. If affected, [regenerate concept art](references/art-references.md#update-concept-art-for-a-remake) only for affected major scenes before delivery. Reuse existing references elsewhere.

## Collect answers in order

1. Read the [questionnaire and normalization rules](references/intake.md) and [options](references/options.json). If plans exist, read `manifest.json` and affected documents. Retain applicable answers and hand-written content.
2. Carry forward answers already supplied and cover all ten core questions. For 3D in question 3, ask about display modes (3A), then spatial interactions (3B) if any XR mode is selected. Follow the [conditional 3D questions](references/intake.md#conditional-3d-questions) before question 4. For unanswered questions 1–9 use the fixed wording for the user’s language verbatim in order, list all applicable options, mark a recommendation, and offer “Other (manual entry).” Apply the [multiple-input rules](references/intake.md#select-multiple-input-methods) to question 9. When a requirement clearly cannot be met, immediately [explain limitations and alternatives](references/intake.md#handle-manual-answers) and ask the user to choose. Record original intent, assumptions, and implementation obligations.
3. The target platform is always web. Infer perspective, core loop, and LAN gameplay from existing requirements. When unspecified, make reasonable choices and record them as assumptions. Keep these out of the fixed questionnaire.
4. For new or changed gameplay involving runtime language models, apply the [conditional GameLLM follow-up](references/intake.md#runtime-language-models) before the time question. Recheck [plugin selection](references/plugins.md#package-selection) when adding or removing these features in any workflow.

Finish every new game and remake with [question 10](references/intake.md#total-development-time) after all other questions, including scope and single-answer branches. Reuse an explicit answer for this effort. Otherwise mark exactly one of the five durations as recommended for the current scope, keeping the original order. Start tracking active planning when intake closes and carry the [selected total](../../Books/QualityStandards.md#active-development-time) into the plan. For standalone edits to unrelated answers, leave the budget alone.

## Finalize and hand off the plan

For this full planning workflow, read every plugin guide under [`Books/packages/`](../../Books/packages/) before writing plan files. Use them to select packages, identify reusable interfaces, and define the host app's integration responsibilities.

Prioritize existing plugin capabilities. Plan additional implementation in the main app only where existing APIs fall short. Document the gap and scope of that work. Record responsibilities in the [development plan](references/plan-contract.md#development-planmd).

Use the [2D art rules](references/art-references.md#2d-games) to choose production methods for new images. For 2D pixel art, [assess each asset for sprite stacking](references/art-references.md#sprite-stacking-in-2d-pixel-art-games). Plan to use [sprite-stack-make](../sprite-stack-make/SKILL.md) by default during implementation for suitable assets. For ordinary images and stack source images viewed from above, default to [svg-make](../svg-make/SKILL.md) and PNG export when an image generator or readable concept art is missing. Drive animation with runtime code. Limit planning to production specifications and acceptance criteria.

Use the [audio planning rules](references/audio-planning.md) to specify reuse sources, production methods, formats, and listening requirements by scene. For GameHub, set `mainBgm` to the game's start-screen music. Choose another representative loop only if the start screen has no music or the game has no start screen. Omit `mainBgm` if the game has no music.

For the following assets, read the corresponding guide under [`Books/thirdParty/`](../../Books/thirdParty/), check local tools and available MCP capabilities, and plan around supported output formats.

| Deliverable | Tool guidance |
| --- | --- |
| 2D frame-by-frame animation | For new or edited pixel sequences, apply the [frame animation rules](references/art-references.md#2d-frame-animation). Plan Piskel MCP for suitable actions, paired PNG and JSON exports, and state-driven playback in Flame. |
| 2D materials and lighting | Assess lighting per scene. For relief or specular highlights, follow the [material and lighting requirements](references/art-references.md#2d-material-and-lighting-requirements). Prefer Material2D for combined maps and plan in-game lights separately. |
| 2D tilemaps | For new or edited maps, plan terrain, atlases, and decorations under the [tilemap requirements](references/art-references.md#2d-tilemap-requirements). Use DualGridTiles during implementation to produce and export the game asset ZIP. |
| 3D environments | For new or changed environments, follow the [scene requirements](references/art-references.md#3d-environment-requirements). For modular layouts, plan the kit, repeat directions, sample assembly and [in-game checks](references/acceptance.md#modular-environment-checks). Prefer Vegetation Studio for applicable models and lighting. If [Flutter Scene Editor](../../Books/thirdParty/flutter-scene-editor.md) is present, it can handle further assembly, editing, and export. |
| AI behavior tree files | Use [Behavior Trees MCP](../../Books/thirdParty/behaviortrees.md). |

When MCP connectivity or capabilities cannot be confirmed, continue planning from local guides and mark the items for verification. Leave final assets, tree exports, and scene assembly to implementation.

1. Follow the [design workflow](references/design-workflow.md) and [file creation order](references/design-workflow.md#file-creation-order) for prerequisites and parallel work. Lock the brief first, then define controls, camera, core loop, research, and acceptance needs. Apply gameplay, art, audio, and review rules as needed.
2. Record decisions in the manifest and plans under the [deliverable contract](references/plan-contract.md). Use stable feature IDs to connect gameplay, modules, configuration, assets, and checks. [Register art references](references/art-references.md) and update affected documents together as requirements change.
3. Inspect template packages and game dependencies read-only under the [plugin rules](references/plugins.md). List every required local package in `plugin-plan.md`, including those already present. Link the list from the development plan and document integration steps and web capabilities to verify.
4. Write `manifest.json`, `game-design.md`, `plugin-plan.md`, `development-plan.md`, `art-plan.md`, `audio-plan.md`, and [applicable supplementary plans](references/plugins.md#optional-supplementary-plans) directly. [Complete supplementary plans](references/plan-contract.md#supplementary-plan-completeness) by target file. For revisions, follow [file delivery](references/plan-contract.md#file-delivery), updating affected files while preserving applicable manual content.

Deliver the plan directory, selected total and stage allocations for this effort, key assumptions, references, and pending integration and verification tasks. Defer plugin copying, dependency changes and resolution, application code, final assets, runtime configuration, and music production to later stages.

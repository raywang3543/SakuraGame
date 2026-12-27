# Project plan contract

Use `project/plans/`. Place the six main files and any [optional supplementary plans](plugins.md#optional-supplementary-plans) directly there. Keep references in `references/art/` or `references/research/` with paths relative to `plans/`. See [file creation order](design-workflow.md#file-creation-order) for prerequisites, parallel work, and finalization.

## manifest.json

- Require `schemaVersion: 1`, `projectSlug`, `title`, `originalDescription`, `gameplaySummary`, `dimension`, `genre`, `artStyle`, `theme`, `orientation`, `targetPlatform: "web"`, `playMode`, `inputMethods`, and `camera`.
- For new games and remakes require `developmentTime` from [question 10](intake.md#total-development-time). Store the option ID and normalized total, e.g. `{"option":"1h","totalSeconds":3600}`, `{"option":"custom","totalSeconds":5400}` or `{"option":"unlimited","totalSeconds":null}`. Only Unlimited permits null. Keep derived allocations and usage outside the manifest.
- New 3D plans require `displayModes` as a nonempty array of unique IDs from 3A. For XR add `xrInputs` keyed by exactly the selected XR mode IDs. Each value is a nonempty array of unique 3B IDs for that mode. Omit `xrInputs` for standard 3D alone and both fields for 2D. Use [option IDs](options.json) and check [conditional 3D questions](intake.md#conditional-3d-questions).
- If an older 3D plan lacks `displayModes`, inspect its design and plugin list. Assume standard 3D absent XR requirements. Retain explicit XR modes and interactions. Clarify only ambiguities affecting this task. Unrelated changes need no migration.
- For GameHub, set `mainBgm` to the start-screen music specified in the [audio plan](audio-planning.md). Use a different representative loop only if the start screen is absent or has no music. Omit the field for games without music.
- Use lowercase letters, digits, and hyphens for `projectSlug`. Choose a unique value for new projects. Remakes retain the original until [archiving the release](../../publish-game/SKILL.md#4-clean-up-and-archive) synchronizes its slug.
- Keep user details in `genreNotes`, `artStyleNotes`, and `themeNotes`. For a custom genre set `genre: "custom"` and store nonempty verbatim input in `genreNotes`.
- Set `artStyle` and `theme` to final selected IDs. For custom art use `artStyle: "custom"` and preserve nonempty original text in `artStyleNotes`. For a custom theme use `theme: "custom"` and require the original text in `themeNotes`. Optional fields `artStyleSelection` and `themeSelection` record the source. Use `auto` when the agent chose, or the final ID for direct user choices.
- Store confirmed constraints in `constraints` and agent decisions in `assumptions`, both string arrays. Never present inferences as user approvals.
- Store only sources actually used in `references`. Each entry needs `id`, `purpose`, and `path` or `url`. Local paths must point to existing plan files. Give repository option images, written standards, and case studies separate IDs. Point `path` to `references/art/index.md` or individual notes. Record the original repository-relative path and relevant sections for text. Give each generated concept image its own `"kind": "concept-art"` entry using the index ID. Point `path` directly to its image in `references/art/`. Online sources may combine a description file with the original URL.
- Deliver `handoffBlockers` as an optional string array for unresolved conflicts with locked requirements or prerequisites preventing the core design. Identify the requirement, evidence, and pending decision per entry. Update related documents before clearing resolved items.
- For LAN add `network` with `maxPlayers`, `relationship`, `joinFlow`, `disconnectPolicy`, `syncMode`, `transport`, and `signaling`. Describe deployment, browser access, and room creation and discovery in `signaling`. For the repository route use `transport: "webrtc"`, 2–4 players, and `syncMode` of `frame` or `state`. For confirmed alternatives set `transport: "custom"`. Explain transport and boundaries with GameNet in `transportDetails`. Use `capabilityReference` to cite an ID with a local file in `references`. Evidence must cover the chosen browser and player count.

This fragment combines standard 3D, mobile stereo VR, and headset VR.

```json
{
  "dimension": "3d",
  "displayModes": ["standard_3d", "mobile_vr", "webxr_vr"],
  "xrInputs": {
    "mobile_vr": ["head_rotation", "gaze"],
    "webxr_vr": ["head_rotation", "xr_controller"]
  }
}
```

## game-design.md

Start with the approach (3Cs, primary loop, implementation and verification paths, research triggers). In three sentences explain what players recognize in two seconds, which action is most fun, and how play continues or ends. Use `[locked]`, `[target]`, and `[assumption]`. Write the following nine sections in order. Share feature, asset, configuration, and acceptance IDs across detailed and derived plans.

| Order | Section | Contents |
| --- | --- | --- |
| 1 | Concept and distinctive mechanic | Introduce the game in two sentences. Include target players, web, session pacing, and a distinctive mechanic that changes decisions. |
| 2 | Experience and climax | Explain the desired experience through repeated actions. Specify one verifiable visual or audible climax. |
| 3 | Core loop | Describe approximately 30 seconds of actions, feedback, rewards, and the first meaningful input. Diagram actual transitions in Mermaid from entry through core actions and feedback to subsequent states. Include victory and defeat where applicable, milestones and restart for endless survival, or building, save and exit, and continue for sandboxes. Add LAN rooms, disconnection, and departure. |
| 4 | Retention and exploration | Give 2–3 motivations tied to this session's loop and where players encounter them. |
| 5 | Game feel | Use [game feel and systems](mechanics.md#game-feel-and-systems) to define triggers, animation rhythm, pauses, error tolerance, and danger cues. Specify [permitted UI](../../../Books/QualityStandards.md#clean-gameplay-visuals) by state and timing, including UI-free states. Add separate [UI control mappings](#ui-control-mappings). |
| 6 | Sharing and framing | Identify the gameplay frame for the cover and relevant results or milestone images. |
| 7 | Art direction | Describe representative scenes at actual camera angles, with contrast among environments, characters, and signals. Cite the single English direction in `art-plan.md`. |
| 8 | Scope and budget | Record initial inclusions and deferrals, media needs, [frame rate targets and test conditions](../../../Books/QualityStandards.md#performance-and-runtime-logs), and relevant budgets for initial load and package size on representative hardware. Start large worlds with one area representative of gameplay. |
| 9 | Asset list | Identify purposes and alternatives for visuals, sound effects, speech, music, and models as applicable. Link visuals to the asset table and music and effects to the audio plan. |

In Scope and budget, include a separate line `Fixed level count: N` with a confirmed nonnegative integer. Use 0 only for endless, procedural, or other games without fixed levels. For mixed games count only fixed levels. Positive counts require the [per-level configuration](#per-level-configuration) below.

Size each section to gameplay and handoff needs. Number checks under [mandatory acceptance rules](acceptance.md#mandatory-acceptance-and-state-tests). Include 4–6 key adjustable parameters when tuning is needed. Use stable IDs like `F-xx` to connect features, configuration, and assets. Record references used, decisions they influenced, and unverified assumptions. Retain difficulty planning, requirement changes, and future opportunities.

### UI control mappings

Use separate tables per XR mode. For standard interfaces including web entry, fallback, and standard 3D gameplay, follow the input columns below. Record device-specific session startup and permissions in each XR entry row. For each mode use `xrInputs` to specify combined paths for view, movement, pointing, selection, cancellation, exit, and recovery from lost tracking. Every independently promised combination must cover all actions. For tracking-only selections supply actual triggers and their basis. If essential actions remain impossible, confirm tradeoffs with the user.

In Game feel in `game-design.md`, list every player action by standard UI state. Use columns for state, action, expected outcome, and each item in `inputMethods`. Cover actual menus, HUD, settings, dialogs, results, and error recovery. Include muting and unmuting, confirm and cancel, and retry after failure. Exclude passive text and decoration.

Give a concrete single-method path in each cell. Bind directly or describe entry, focus movement, and activation. For example, toggle sound with `M` on keyboard, a pointer click, a tap, or D-pad selection followed by the south gamepad button. Both toggle directions must work and the current state must be apparent.

Before finalizing, check actions row by row and inputs column by column. Replace dependencies on other devices with independent paths. For actual platform restrictions [confirm tradeoffs](intake.md#handle-manual-answers) and record affected actions and methods.

## plugin-plan.md

Follow [plugin list rules](plugins.md). Use one table covering all required local plugins and transitive local dependencies. Give each one row with name and template directory in the first column, then purpose and dependencies.

## development-plan.md

Include Design, Implementation, and Acceptance sections.

- In Design record the confirmed total and a [schedule](../../../Books/QualityStandards.md#active-development-time) with every stage as a percentage of that total. Include calculated seconds for finite budgets, the separate review allowance and planning intervals already spent. For Unlimited show relative priorities and actual usage only. Refresh the schedule on a budget change. Preserve usage on resume and clear the prior effort’s timing entries on a fresh remake.

- In Design link directly to the neighboring `plugin-plan.md` with a relative path. Document integration steps, existing dependencies, web capabilities to verify, and acceptance conditions.
- In Implementation list modules, interaction and data boundaries, dependencies and order, entry points, and filenames. Plan `lib/`, `test/`, and other directories under `project/game/`. Prefer existing modules.
- For features using local plugins, identify reused packages, public interfaces, and host integration or game logic. Reuse existing capabilities directly. Plan additional app work only for concrete gaps and document their scope.
- In Acceptance map [mandatory checks](acceptance.md#mandatory-acceptance-and-state-tests) to design acceptance and feature IDs and include every [required quality check](acceptance.md#required-quality-checks). Plan rules verification, automated state checks, and browser playtests for chosen inputs and states. For multiplayer specify signaling startup and connections. Test synchronization, reconnection, and departure at target capacity.

### Runtime language models

When `plugin-plan.md` lists [GameLLM](../../../Books/packages/GameLLM.md), describe each feature's trigger, player interaction, expected outcome and behavior without a working model in `game-design.md`. In `development-plan.md` specify the settings or service entry point, request lifecycle, game-state changes and [browser acceptance checks](../../review-game/references/checklist.md#gamellm).

For each feature ID, define the role and prompt, context sources and reset rules, output handling, usage limits and fallback. For tool calls, specify allowed actions, argument validation and duplicate prevention. Keep these details in the development plan for simple calls. For [complex interactions](plugins.md#optional-supplementary-plans), put them in `llm-plan.md` and link it from the design and development plans. Keep credentials out of plans.

## Supplementary plan completeness

Index [runtime language model plans](#runtime-language-models) by feature ID. Reserve `asset-scope.ai` for behavior trees. Index configuration, art, audio, and behavior tree plans by target file. Use one entry per filename, disambiguating with relative paths. Give full data or production specs, purpose, scenes, and triggers per file. For example, list `pickup.wav` once with both coin and gem pickup events.

List every in-scope file and data item in full. Examples illustrate format only. Never skip entries with ellipses or “and so on.”

In the Asset list of `game-design.md`, record approved scope in one `asset-scope` block to cross-check supplementary plans. Keep all four keys. List only final art and audio exports. Store sources, scripts, stems, and other intermediates in `Tools/Agent/`. Describe methods without linking temporary files or `project/review/`. Put data and production details only in the corresponding supplementary plan.

```asset-scope
{
  "config": {"board.json": ["/rows", "/columns"]},
  "art": {"runner.png": ["Run", "Hit"]},
  "audio": ["theme.ogg", "pickup.wav"],
  "ai": {"guard.json": ["Patrol", "Chase"]}
}
```

- For `config` list required JSON Pointers by file. Use paths such as `/difficulty/0/speed` for arrays. Escape `~` and `/` as `~0` and `~1` respectively. Only `level-plan.files` declares level files and record locations. Omit pure level files here. In mixed files list only ordinary configuration outside level records. Use `$` for the ordinary root. Provide one complete `json` block per configuration file.
- In `art` list each separately produced action, state, and appearance variant by file. In Priority and specifications separate entries with `<br>`. Give each state name followed by a production description of appearance or action. A single appearance may use an empty array. With no separate art files use `{}` and retain an empty asset table.
- In `audio` include all music and sound effect targets, including reused original formats. List effects even without music. With no audio files use `[]` and explicitly state “Silent throughout” or “No audio files” in the audio plan.
- In `ai` list every branch by file, using parent/child for nested branches. Use `{}` for the corresponding key if no trees or ordinary configuration values exist.

## art-plan.md

Follow the [art reference workflow](art-references.md) to write unified art direction, references, and an asset table. In one English paragraph fix medium, silhouettes, color hierarchy, lighting, and perspective for shared use in prompts and rendering. Cite image and text IDs actually used from `references/art/index.md`.

Use one row per target file and six columns — Filename, Asset, Purpose and feature, Format, Priority and specifications, References. List every action, state, and appearance variant in specifications. Apply [asset rules](art-references.md#asset-files-and-screenshots) according to `dimension`. For 2D honor requested formats, retain original formats for direct reuse, and default other new images to PNG. With `svg-make` use identical runtime filenames in the table and `asset-scope.art`. Describe SVG and scene sources in specifications without separate runtime rows. For standalone 3D models use `.glb` and `GLB` and indicate reuse, conversion, or creation. Route 3D scenes and map editor resources through map editing. Add dependencies, candidate checks, and fallbacks after the table as needed.

For [sprite-stack-make](art-references.md#sprite-stacking-in-2d-pixel-art-games) use paths relative to `project/arts/` in both the table and `asset-scope.art`. Give each asset or independent part a `2d/atlases/<asset-name>/` folder. Register `stack.json` (JSON), `stack.png` (PNG), and planned `normal.png` and `shadow.png` (PNG) separately. Describe inputs and previews in specifications only. Omit angle-by-angle frames for runtime rotation.

Also use identical paths relative to `project/arts/` in the table and `asset-scope.art` for the following 2D resources. Follow [asset directories](../../../Books/packages/GameAsset.md#2d-materials-and-map-assets). Describe production parameters, project JSON, and previews only in specifications.

- For [Piskel MCP](art-references.md#2d-frame-animation) register `2d/atlases/<asset>/<action>/sheet.png` (PNG) and its sibling `sheet.json` (JSON) separately. Associate both with the same action. Describe the frame sequence on the image row and its order and timing on the metadata row. Exclude the editable project, previews and transport ZIP.
- For [Material2D](art-references.md#2d-material-and-lighting-requirements) register the drawn base and combined map separately, e.g. `2d/sprites/materials/courtyard.png` and `2d/sprites/materials/courtyard_engine2d.png`. Describe their pairing and lit areas. Register shared bases once. Omit production-only inputs.
- For [DualGridTiles](art-references.md#2d-tilemap-requirements) register one game asset bundle per map, e.g. `2d/atlases/maps/forest.zip` (ZIP). Specify atlases, layers, and decorations. Avoid duplicate entries for internal files.

For 3D add [environment requirements](art-references.md#3d-environment-requirements) after the table. Describe each scene's regions, landmarks, and gameplay-relevant environment elements for the map editor. For modular layouts include the shared kit, repeat directions, transitions and sample assembly. Reference the same scenes in the [development checks](acceptance.md#modular-environment-checks). Embed original concept images by scene where available.

## config-plan.md

Derive applicable level data, difficulty tiers, and adjustable parameters from approved gameplay in `game-design.md`.

Follow GameConfig naming. Require lowercase `.json` and use only English letters, digits, underscores, or hyphens for directory and file names. Relative paths must be unique ignoring case.

Give each file one field table and a complete `json` block. Use five columns — Field path, Type, Purpose, Unit, Constraints. Write “None” when unitless. Use the core design's JSON Pointers and the types below. Explain level fields once per file. Use `@id` or a custom number field, and paths like `@goal.pickups` for required fields. A type of `level-plan` inherits the declared type. Document primary keys, references, and constraints. Put all initial values and records in JSON. Register ordinary objects and arrays down to each leaf or array element. A parent path only describes its container. Mark objects with genuinely dynamic external keys `freeform-object` with a purpose. Still list known required fields separately.

Start numeric constraints with fixed bounds. Use `12–28` for an inclusive range or `>=2`, `>0`, `<=10`, or `<1` for one-sided bounds. Separate additional notes with commas. Keep JSON and individual level values within bounds. Explain cross-field formulas and playtest calibration goals separately.

List every fixed level by ID, including applicable shared configuration, layout or generation parameters, objectives, and completion conditions. A 20-level game requires complete records for levels 1–20. For procedural or endless play specify all generation rules, parameters, and applicable seed policies.

### Per-level configuration

For fixed levels place a `level-plan` block after the count declaration in `game-design.md`. Define all gameplay-dependent required fields before writing configuration. For example, a game may distinguish levels by map, collection target, and move budget.

````markdown
Fixed level count: 20

```level-plan
{
  "files": {"levels.json": "levels"},
  "numberField": "id",
  "requiredFields": {"map": "array", "goal.pickups": "integer", "maxMoves": "integer"}
}
```
````

- Keys in `files` must match target headings in `config-plan.md`. Values are dotted paths to level records. Use an empty string for the root. Multiple files may each contain an array of level objects or one object.
- Include a `json` block for each entry in `files` with the full implementation data. Give every level a unique integer from 1 to N. `numberField` defaults to `id`. Projects with string identifiers can use `number` for order and include the string ID in required fields.
- In `requiredFields` list actual fields other than the level number, using dotted paths for nested fields. Types include `integer`, `number`, `boolean`, `string`, `array`, and `object`. Use `array-or-empty` or `object-or-empty` where empty collections are explicitly allowed, such as a tutorial without enemies. For shared configuration, include actual reference fields and verify targets. Omit `level-plan` without fixed levels but retain generation rules and parameters in the relevant plan.

## audio-plan.md

Follow [audio planning rules](audio-planning.md). Use target filenames as headings for all reused and new tracks and effects, including separately delivered variants. Give each a use and expected effect. Include source paths for reused files or ready-to-submit prompts for new ones. Create this document even for explicit silence or no music and identify excluded sound categories.

## ai-plan.md

Describe agent behavior from gameplay in `game-design.md`.

- Use Behavior Trees MCP. Read the [Behavior Trees MCP guide](../../../Books/thirdParty/behaviortrees.md) and [GameAI runtime guide](../../../Books/packages/GameAI.md) first. Plan with built-in nodes from `list_node_types` and consult `get_example` for structure as needed. Specify custom nodes, categories, input parameters, and runtime registration. Plan implementation checks with `validate_tree` and Behavior3 JSON export via `convert_tree` where needed. Document runtime paths under GameAI rules.
- Use tree filenames as section headings. List all needed files with agent types, responsibilities, scenes, related features, and applicable parameter differences.
- For each file use an `ai-tree` JSON block specifying Agent, Responsibility, Scene, Related features, and Default behavior. Use a priority-ordered Branches array. Each object has five text fields — Name, Trigger, Action, Continue or interrupt conditions, and Observable result. Nest the same structure in Subbranches. Specify decision parameters such as distance and time as actual values or configuration references.

## File delivery

1. For full planning write the six main files, applicable supplementary plans, and references in `project/plans/`. Retain `references/art/` even without images. Revise affected files only and preserve applicable manual content. Follow [single-edit delivery scope](questionnaire-edit.md#verify-and-deliver) for one answer. Before retiring a supplementary plan, migrate applicable details, remove the obsolete file, and update the plugin table, asset scope, and linked entries.
2. Connect the six main files, plugins and transitive dependencies, supplementary plans, levels, and mandatory checks by target file and feature ID. Link existing repository or plan files relative to their final location. Use inline code for future target paths. Specify observable gameplay results, thresholds, and evidence for mandatory checks. Record budgets, authorizations, unconfirmed capabilities, proposed alternatives, and `handoffBlockers` in relevant documents.
3. Deliver `project/plans/` immediately after writing, with files, actual references, key assumptions, and implementation tasks.

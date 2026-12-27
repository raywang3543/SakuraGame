# Questionnaire and answer normalization

Use the fixed question wording verbatim in the user's language. For English, use the table below. For Chinese, use the questions, option labels, recommendations, and selection instructions in [zh-CN.json](zh-CN.json). For other languages, translate the prompts faithfully. In forms use the question alone as the title. Show options and explanations separately.

For questions 1–9 (including 3A and 3B) apply these rules. Question 10 has its own fixed order and custom entry.

- Mark one option “Recommended” for every question. Base it on the user's information and prior answers. With little context, suggest an accessible starting point. Record it only if selected.
- Offer one ready-to-use recommendation each for title and description based on available clues, followed by “Other (manual entry).” Accept the user's own text directly.
- List all single- and multiple-choice options for the field from the [options table](options.json). Limit 3B by mode as below. Include “Let the agent decide” where available. Put the recommendation first and keep the remaining options in table order. Offer “Other (manual entry).” For questions 4–6, use this one field for Custom descriptions. Mark multiple-select questions clearly.
- Use the form's built-in Other field if present. If it cannot show all choices together or support required multiple selections or text input, number every option in chat and accept numbers or direct answers.

| Order | Fixed question | Response | Manifest field | Rules |
|---|---|---|---|---|
| 1 | What is the game called? | Suggested or custom text | `title` | Required. Chinese display names are allowed. |
| 2 | Describe the game in one or a few sentences. | Suggested or custom text | `originalDescription` | Preserve the approved wording. Derive actions, goals, and how play continues or ends afterward. |
| 3 | Is the game 2D or 3D? | Single choice | `dimension` | Map descriptions such as 2.5D to the actual engine dimension. Keep the description in notes if useful. |
| 3A | Which display and immersive modes should the game support? | Select one or more | `displayModes` | 3D only. Recommend standard 3D absent other preferences. |
| 3B | Which spatial interactions should each XR mode support? | Select one or more per XR mode | `xrInputs` | Only for selected XR modes. Record separately by mode. |
| 4 | What is the main gameplay genre? | Single choice | `genre`, `genreNotes` | For presets, note subgenres and hybrid mechanics. For Custom, set `genre` to `custom` and preserve the original text in `genreNotes`. |
| 5 | What is the main art style? | Single choice | `artStyle`, `artStyleNotes` | Note brushwork, era, and blended styles. |
| 6 | What is the main theme? | Single choice | `theme`, `themeNotes` | Note scenes, worldbuilding, and narrative details. |
| 7 | Should the game use landscape or portrait orientation? | Single choice | `orientation` | This describes device orientation. Choose the camera during design. |
| 8 | Is the game single-player or LAN multiplayer? | Single choice | `playMode` | |
| 9 | Which input methods should the game support? | Select one or more | `inputMethods` | Collect and save as described below. |
| 10 | What is the total development time for this game? | Single choice | `developmentTime` | Last question for both creation and remake. |

## Runtime language models

Use the game description, existing plans and requested changes to check [GameLLM selection](plugins.md#package-selection). Skip this follow-up for ordinary NPCs, scripted dialogue and behavior trees alone. Reuse a settled choice. Only when a runtime model is needed and access is unclear, ask one unnumbered question before question 10 or during the affected standalone edit. Use `modelAccess` in [Chinese](zh-CN.json) or localize the following wording.

“How should the game access the language model?”

- Players configure a model, with local gameplay available without one.
- Players must configure a model before playing.
- Use an existing developer-provided model service.
- Let the agent decide.

Recommend the first option when local gameplay is viable. Respect the game's core requirements. For a supplied service, identify the existing client interface and record missing prerequisites. Keep development client-only. Record the choice in `constraints` or an inferred choice in `assumptions`. Never collect credentials in the questionnaire.

## Total development time

Ask question 10 last, once per new effort. For a remake, finish the change questions first and ignore the archived answer. Reuse a duration explicitly given for this effort, including on resume. Never infer one from a recommendation, an old plan or a game session length.

Show exactly five choices in [table order](options.json) without reordering, preselecting a default or adding Other. If the form cannot do this, number them in chat. Use `developmentTimeHint` in Chinese. In English explain that the total includes planning, implementation, developer testing, independent review and fixes. For Custom, include a unit, e.g. 90 minutes or 1.5 hours.

Mark exactly one existing choice “Recommended” using the localized `recommended` label (e.g. `1小时（推荐）`). For a new game consider the full brief. For a remake consider the requested changes, reusable assets and regression coverage. Recommend the shortest preset likely to cover both development and independent review, including mandatory tests. If none fits, recommend Custom and suggest a duration. Explain the main reason in one sentence. Keep the marker out of the stored ID and accept the displayed label with or without it.

| Choice | ID | `totalSeconds` |
| --- | --- | --- |
| 1 | `30m` | 1800 |
| 2 | `1h` | 3600 |
| 3 | `5h` | 18000 |
| 4 | `unlimited` | `null` |
| 5 | `custom` | Positive whole seconds converted from the supplied duration |

Accept displayed numbers, localized labels, IDs or a duration with units. Normalize a direct duration matching a preset to that preset and other durations to Custom. Preserve an explicit Custom selection. For Custom alone ask “Enter the total duration including units.” (Chinese `customDevelopmentTime`). This completes question 10. Clarify missing units, invalid, nonpositive or ambiguous durations without guessing. Store the [normalized answer](plan-contract.md#manifestjson) and calculate the [stage shares](../../../Books/QualityStandards.md#active-development-time). Flag a likely shortfall early, especially for sustained tests. Keep the selected duration and mandatory checks unless the user explicitly changes them.

## Conditional 3D questions

- For 2D, skip to question 4. For 3D, list all five [modes](options.json) in 3A. Standard 3D and multiple XR modes may coexist. Skip 3B for standard 3D alone. XR-only games retain a standard page for entry, retry, and exit. Deliver full standard 3D gameplay only if selected. Reuse explicit answers. For unspecified VR devices, distinguish split-screen mobile from WebXR headsets first.
- In 3B, list spatial interactions per selected mode. Accept grouped replies such as “Head rotation and gaze on mobile, head rotation and controllers in WebXR VR.” Mobile stereo supports only rotation and gaze. List all five for WebXR and explain that controllers, hand and position tracking depend on hardware, browser, and permissions. Consult [plugin capabilities](../../../Books/packages/GameXR.md) and obtain device details that affect the design. For incompatible combinations, [confirm tradeoffs](#handle-manual-answers).
- Accept multiple displayed numbers, localized names, or IDs for both questions. Deduplicate and save under the [manifest contract](plan-contract.md#manifestjson). Number choices in chat when forms lack multiple selection. Distinguish XR controllers from standard web gamepads. Rotation and position tracking may drive the camera without independently handling confirm or cancel.

## Select multiple input methods

Explain that each selected method will independently support every standard UI action, including menus, settings, and dialogs. Keep question 9 for XR. If answered, ask only about gaps in entry, authorization, retry, or exit on target devices. List actions used solely to launch or authorize a session under the mode's entry notes. A phone tap to authorize does not automatically add touch to `inputMethods`. Inside XR, design for the combinations in 3B.

Add “Select one or more” to question 9. Include keyboard, mouse/pointer, touchscreen, standard web gamepad, and Other (manual entry). Use multiple selection when supported. Otherwise number choices in chat and allow multiple numbers (e.g. `1, 3`) or names (e.g. “keyboard, touchscreen”) together.

Interpret the displayed numbers. Accept localized labels, IDs, and combined phrases like “keyboard and mouse.” Store unique IDs in `inputMethods` as an array even for one selection. “Keyboard, mouse, and touch” becomes `["keyboard", "pointer", "touch"]`.

## Handle manual answers

Apply the table's text rules to 1 and 2. For 3–9 accept displayed numbers, localized labels, IDs, or free text, including information given before the question.

Normalize 4–6 by content. Match displayed numbers, full labels, or IDs first. Selecting or typing “Pixel art” both yield `pixel`. Keep explicit preset IDs and put extra details in notes. For a clear nonpreset answer use `custom` and save the user's original text in the corresponding Notes field. If only Custom is selected and the brief lacks detail, ask what they want.

Handle other answers as follows.

- **Recognizable.** Save the matching ID or IDs according to the question's selection rules. Retain extra details.
- **Unclear or empty.** Use existing information and record inferences in `assumptions`. If different interpretations change the plan, ask directly for missing details.
- **Clear but unsupported.** Preserve the user's words and any supported selections. Immediately explain what cannot be met, why, and feasible alternatives. Ask the user to choose, then update affected parts accordingly. They may choose an alternative or explicitly defer the original need. Handle conflicts in any question or brief this way.

For “Let the agent decide,” choose the final style or theme ID and write it to `artStyle` or `theme`. Optionally record the source in `artStyleSelection` or `themeSelection` as `auto`.

Derive `gameplaySummary` and `camera` from the materials. For LAN, follow [package selection](plugins.md#package-selection) to define player count, cooperation or competition, hosting, joining, late entry, reconnection, host exit, transport, and synchronization. Where unspecified, propose initial rules based on gameplay and package capabilities and record assumptions. Include web pointer, gamepad, and touch layouts in development and review without adding platform or gameplay questions.

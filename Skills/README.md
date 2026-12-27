# SakuraGame skills

[简体中文](README.zh-CN.md) · [Project overview](../README.md)

Open the SakuraGame repository root in your AI agent and describe what you want to do. You can ask for a full game or a single task, such as previewing a water effect or turning a recording into a trailer. Select a skill name below to read its `SKILL.md`.

Set `S` to the absolute folder containing the active skill's `SKILL.md` and `PROJECT_ROOT` to the selected project's root. Run project commands there. Resolve each skill's own resources from its installation and each dependency from the corresponding skill. Keep related game skills together when moving them. Resolve project files, templates and outputs within the selected project without searching its parents. Follow the [shared workspace rules](../AGENTS.md#temporary-workspace-and-cleanup) for intermediates. Platform tools, signing material and explicitly supplied external paths retain their own locations.

## Shared Python environment

`audio-analyze`, `audio-make`, `pv-make`, `sprite-stack-make` and `svg-make` share `Skills/.venv`. Keep each skill's dependencies in its own `requirements.txt`. The [combined list](requirements.txt) references those files so pip resolves all constraints together.

From the repository root, run `python3.12 -B Skills/setup_env.py` (PowerShell `py -3.12 -B Skills\setup_env.py`) once and after dependency changes. [Setup](setup_env.py) requires Python 3.12 or later, checks the installed packages and prepares the default audio SoundFont. Use `--skip-soundfont` to install only Python dependencies.

Run scripts with `Skills/.venv/bin/python` (PowerShell `& .\Skills\.venv\Scripts\python.exe`). No activation is needed. When moving the skills, keep the directory structure and omit `.venv`. To rebuild a broken environment, stop tasks using it, move it aside and rerun setup. To work with a single skill outside this tree, install its own requirements in a separate environment and use that interpreter.

## Game design and development

| Task | Skill | What it does |
| --- | --- | --- |
| Research games or write a commercial GDD | [gdd-make](gdd-make/SKILL.md) | Analyzes a game, compares competitors, investigates an idea or prepares a commercial game design document. Answers focused questions in chat and delivers reports and GDDs under `GDDs/` by default. |
| Start a new game | [create-game](create-game/SKILL.md) | Copies the Flutter game template from `Templates/project/game/` into `project/game/` so planning can begin. |
| Remake a published game | [remake-game](remake-game/SKILL.md) | Uses the original `gameId` to restore a working copy from `Products/` into `project/`. The published game remains playable. |
| Plan a game or revise its scope | [plan-game](plan-game/SKILL.md) | Turns questionnaire answers into plans for gameplay, controls, art, audio and acceptance checks in `project/plans/`. Can also update a single answer and the affected sections. |
| Build or fix a game | [implement-game](implement-game/SKILL.md) | Implements the approved plan in Flutter, changes individual features or fixes review findings. Runs developer tests and collects evidence for independent review. |
| Check release readiness | [review-game](review-game/SKILL.md) | A new independent reviewer plays the build and checks visuals, audio, controls, plugins and performance. You get a verdict, supporting evidence and a local playtest link. |

**Both `create-game` and `remake-game` replace the entire `project/` directory.** If it contains work to keep, the agent asks how to preserve it before proceeding.

For a new game or remake, you approve the project plan before implementation and authorize publication after the game passes review. See the [project workflow](../AGENTS.md) and [quality standards](../Books/QualityStandards.md).

## Effect demos and game assets

| Task | Skill | What it does |
| --- | --- | --- |
| Find an effect | [brief-search](brief-search/SKILL.md) | Searches the [demo catalog](../Templates/style/catalog/briefs/briefs.json) by name, key or description. Lists matches and can provide a preview link for a scene or the full catalog. |
| Add an effect | [brief-make](brief-make/SKILL.md) | Builds and tests a standalone Flutter demo in [`apidemo/`](../Templates/style/catalog/briefs/apidemo/), captures a WebP screenshot and records the description and paths to the source and screenshot in `briefs.json`. |
| Draw vector art | [svg-make](svg-make/SKILL.md) | Plans a composition, draws or edits SVG illustrations and icons, and converts bitmap images, logos or line art into editable vectors. Checks the rendered result. |
| Build a sprite stack | [sprite-stack-make](sprite-stack-make/SKILL.md) | Slices a top-down PNG and matching grayscale heightmap into a layered sprite atlas and manifest for Flame. Can also export normals, shadows and a 360° preview. |
| Make music and sound effects | [audio-make](audio-make/SKILL.md) | Composes and arranges game music, including loops and adaptive layers. Creates game and UI sounds, exports sheet music and audio, and reviews tracks by ear. |
| Analyze music by ear | [audio-analyze](audio-analyze/SKILL.md) | Uses only the uploaded or local recording to analyze song structure, instrumentation and shifts in mood. Adds timestamps and distinguishes audible details from musical interpretations and personal impressions. |

## Publishing, packaging and promotion

| Task | Skill | What it does |
| --- | --- | --- |
| Publish to GameHub | [publish-game](publish-game/SKILL.md) | Builds and deploys the web game to [GameHub](../GameHub/README.md), installs its icons, archives the project in `Products/` and verifies the playable link and game ID. |
| Build a local package | [release-game](release-game/SKILL.md) | Saves the selected platform's build under `Releases/`. Options include an Android APK, iOS IPA, macOS app, Windows ZIP or a Bilibili Toy web project and ZIP. For Toy, see [interaction checks, navigation and unlocking on return](../Templates/SDK/bilibiliToy/README.md#check-follows-and-video-interactions). |
| Create a trailer | [pv-make](pv-make/SKILL.md) | Edits gameplay footage into an MP4 trailer. For an optional Bilibili submission, it prepares two covers, seeks separate approvals for the final cut and submission details, and links an existing Toy game after platform approval. |

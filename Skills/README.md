# SakuraGame skills

[简体中文](README.zh-CN.md) · [Project overview](../README.md)

Open the SakuraGame repository root in your AI agent and describe what you want to do. You can ask for a full game or a single task, such as previewing a water effect or turning a recording into a trailer. Select a skill name below to read its `SKILL.md`.

## Game design and development

| Task | Skill | What it does |
| --- | --- | --- |
| Write a commercial GDD | [gdd-make](gdd-make/SKILL.md) | Creates or revises a game design document for project approval and production. Delivers a PDF, editable sources, artwork, configuration files and review records under `GDDs/`. |
| Start a new game | [create-game](create-game/SKILL.md) | Copies the Flutter game template from `Templates/project/game/` into `project/game/` so planning can begin. |
| Remake a published game | [remake-game](remake-game/SKILL.md) | Uses the original `gameId` to restore a working copy from `Products/` into `project/`. The published game remains playable. |
| Plan a game or revise its scope | [plan-game](plan-game/SKILL.md) | Turns questionnaire answers into plans for gameplay, controls, art, audio and acceptance checks in `project/plans/`. Can also update a single answer and the affected sections. |
| Build or fix a game | [implement-game](implement-game/SKILL.md) | Implements the approved plan in Flutter, changes individual features or fixes review findings. Runs developer tests and collects evidence for independent review. |
| Check release readiness | [review-game](review-game/SKILL.md) | A new independent reviewer plays the build and checks visuals, audio, controls, plugins and performance. You get a verdict, supporting evidence and a local playtest link. |

**Both `create-game` and `remake-game` replace the entire `project/` directory.** If it contains work to keep, the agent asks how to preserve it before proceeding.

For a new game or remake, you approve the project plan before implementation and authorize publication after the game passes review. See the [project workflow](../AGENTS.md) and [quality standards](../Books/QualityStandards.md).

Trailers and commercial GDDs each have a separate [work budget](production-budgets.md). Choose 30 minutes, 1 hour, 5 hours, Unlimited or Custom with one recommendation based on scope. Trailers reserve 25% for internal review and GDDs reserve 20%. Neither consumes game development time.

## Effect demos and game assets

| Task | Skill | What it does |
| --- | --- | --- |
| Find an effect | [brief-search](brief-search/SKILL.md) | Searches the [demo catalog](../Templates/style/catalog/briefs/briefs.json) by name, key or description. Lists matches and can provide a preview link for a scene or the full catalog. |
| Add an effect | [brief-make](brief-make/SKILL.md) | Builds and tests a standalone Flutter demo in [`apidemo/`](../Templates/style/catalog/briefs/apidemo/), captures a WebP screenshot and records the description and paths to the source and screenshot in `briefs.json`. |
| Draw vector art | [svg-make](svg-make/SKILL.md) | Plans a composition, draws or edits SVG illustrations and icons, and converts bitmap images, logos or line art into editable vectors. Checks the rendered result. |
| Build a sprite stack | [sprite-stack-make](sprite-stack-make/SKILL.md) | Slices a top-down PNG and matching grayscale heightmap into a layered sprite atlas and manifest for Flame. Can also export normals, shadows and a 360° preview. |
| Make music and sound effects | [audio-make](audio-make/SKILL.md) | Composes and arranges game music, including loops and adaptive layers. Creates game and UI sounds, exports sheet music and audio, and reviews tracks by ear. |

## Publishing, packaging and promotion

| Task | Skill | What it does |
| --- | --- | --- |
| Publish to GameHub | [publish-game](publish-game/SKILL.md) | Builds and deploys the web game to [GameHub](../GameHub/README.md), installs its icons, archives the project in `Products/` and verifies the playable link and game ID. |
| Build a local package | [release-game](release-game/SKILL.md) | Saves the selected platform's build under `Releases/`. Options include an Android APK, iOS IPA, macOS app, Windows ZIP or a Bilibili Toy web project and ZIP. For Toy, see [interaction checks, navigation and unlocking on return](../Templates/SDK/bilibiliToy/README.md#check-follows-and-video-interactions). |
| Create a trailer | [pv-make](pv-make/SKILL.md) | Edits gameplay footage into an MP4 trailer. For an optional Bilibili submission, it prepares two covers, seeks separate approvals for the final cut and submission details, and links an existing Toy game after platform approval. |

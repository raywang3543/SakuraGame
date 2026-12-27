# SakuraGame

[简体中文](README.zh-CN.md)

SakuraGame helps you build games with AI agents. Start with a one-sentence idea and turn it into a 2D or 3D game you can play in a browser. You can also pick a published game from the library and build a new version from a copy of the original.

## What you can do

- **Turn an idea into a game plan.** The agent asks what players do, how they control the game, and how the game responds. Together you define the art, sound, and acceptance criteria. Start with a rough idea or bring an existing design.
- **Build and playtest the game.** The agent implements the approved mechanics, interface, and assets, then checks that players can complete the core gameplay loop. The review tells you what passed, what needs work, and what still needs testing.
- **Remake a published game.** Keep the core mechanics and change the levels, difficulty, controls, or art, or redesign the gameplay. The remake starts from a copy and publishes as a separate game. The original stays playable.
- **Browse and play published games.** Search the library by name, filter by 2D or 3D, and play in a browser. For games with a project archive, you can start a remake from the library.

## Project highlights

SakuraGame is an open-source Flutter framework for building games with AI agents. **It follows a commercial game production workflow from requirements and design review through development, testing, independent acceptance, release, and archiving.** The [project guidelines](AGENTS.md) define responsibilities, deliverables, and acceptance criteria at each stage. No development experience is required. Start with one sentence and let the agent use the built-in development guides to ask follow-up questions. You approve the plan, scope changes, and release.

| Capability | How it works |
| --- | --- |
| Flutter UI layout | The agent translates a reference image or description into a Dart widget tree and layout constraints. Use `Stack` for HUD overlays and `LayoutBuilder` and `SafeArea` to adapt the interface to different screens. |
| [WebGPU rendering](Tools/WebGPU/README.md) | Apply the Flutter 3.50.3 patches and rebuild to prioritize WebGPU on compatible browsers. Skia Graphite handles UI and 2D drawing. Flutter Scene selects its 3D backend independently. If initialization fails, Flutter resumes its usual renderer selection for 2D and Flutter Scene falls back to WebGL 2. |
| [Nine game modules](Books/packages/) | Flame 2D and Flutter Scene 3D share asset, audio, and input plugins. Add level configuration, behavior trees, multiplayer synchronization, or XR interactions as needed. |
| Editable assets | Even without specialized generative models, agents can compose scores and export MusicXML and MIDI, synthesize effects, draw SVGs, generate material maps, and build and light scenes procedurally. |
| [Independent review](Books/QualityStandards.md) | A fresh reviewer plays each build submitted for review, listens to the mix, and checks performance. Fixes require a new review. Each major scene must score at least 95/100 for both visuals and audio, with at least 90/100 per applicable dimension. The default benchmark requires an average of at least 60 FPS at 1080p with VSync off, plus a separate 10-minute run with shipping settings. |
| [Seven visual tools](Books/thirdParty/) | Agents can adjust parameters in bulk over MCP. You can edit pixel animations, behavior trees, maps, and vegetation, preview material lighting in real time, and audition music and sound effects. |
| [Reusable effects](Templates/style/catalog/briefs/briefs.json) | Turn techniques from external references or your projects into standalone demos with screenshots and source code. The library includes 16 demos. Smaller models can reuse shaders and animation code from frontier models to reproduce effects under the same rendering conditions. |
| [GameHub library](GameHub/README.md) | Browse covers, preview theme music, search, and filter by 2D or 3D in a web interface designed for large screens. Return from full-screen play without losing your place. |
| [Local publishing and multiplayer](Books/packages/GameNet.md) | After acceptance, one prompt authorizes the agent to publish to your local GameHub. Everyone on your home network can play in a browser without installing updates on each device. With signaling configured, multiplayer games support 2–4 players in the browser, WebRTC synchronization, and reconnection. |
| [Cross-platform builds](Skills/release-game/SKILL.md) | Publish one project to the web, build an Android APK, iOS IPA, macOS app, Windows client, or [Steam build for Windows and macOS](Templates/SDK/GameSteam/README.md), or export a Bilibili Toy web project and ZIP. |
| [Input across devices](Books/packages/GameInput.md) | Map virtual joysticks, touch buttons, keyboards, and standard web gamepads to game actions. Configure stick dead zones, support gamepad hot plugging, and bind mouse clicks and drags as needed. |

## Clone the full project

The main repository and all seven tool repositories are public and available over HTTPS.

### First checkout

```bash
git clone --recurse-submodules https://github.com/raywang3543/SakuraGame.git
cd SakuraGame
git submodule status --recursive
```

This checks out BehaviorTrees, MidiConverter, PlinkFX, VegetationStudio, Material2D, DualGridTiles, and [Piskel](https://github.com/raywang3543/piskel) under `ThirdParty/` at the commits pinned by the main repository. The last command lists the seven submodules and their checked-out commits.

[Material2D](Books/thirdParty/material2d.md) generates material maps from ordinary images and previews lighting in real time. [DualGridTiles](Books/thirdParty/dualgridtiles.md) lets you edit dual-grid terrain and export map assets for engine2d.

[Piskel](ThirdParty/piskel/README.md) is a local pixel and animation editor under `ThirdParty/piskel/` with a web service on port 7012, an Electron client and a stdio MCP server. See the [Piskel workflow](Books/thirdParty/piskel.md) for frame editing, atlas export and Flame playback.

### Existing checkout

If you used a plain `git clone`, run this from the repository root.

```bash
git submodule update --init --recursive
```

Run the same command after pulling updates to keep the submodules in sync. See the [tool guides](Books/thirdParty/) for dependencies, startup commands, and MCP configuration.

If you previously initialized submodules under `Tools/`, old checkouts may remain there after an upgrade. If your version tracked Material2D or DualGridTiles as ordinary directories, save local changes before running `git pull --no-recurse-submodules`. If dependencies, configuration, or build artifacts remain in those directories after the pull, move the remaining directories outside the repository as a backup. Then run `git submodule update --init --recursive`.

### Install tool dependencies

All skills use the [shared Python environment](Skills/README.md#shared-python-environment). Install Python 3.12.x and run `python3.12 -B Skills/setup_env.py` from the repository root (PowerShell `py -3.12 -B Skills\setup_env.py`).

Use Node.js 24 and pnpm 10.30.1. You can clone, install, and run each tool independently. Each repository keeps its own `pnpm-lock.yaml` and `node_modules`. By default, pnpm shares its store across projects on the same disk for the same user. Install only the tools you need. For example, to start Material2D, run the following commands.

```sh
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
pnpm store path
pnpm start
```

When migrating from npm, move the tool's old `node_modules` aside before installing from the lockfile. Repeat the install if a submodule update changes the lockfile.

[BehaviorTrees](Books/thirdParty/behaviortrees.md) installs only the dependencies for local MCP use by default. Run `pnpm run mcp:test` in `ThirdParty/BehaviorTrees` to check the six tools. The web and desktop launchers install additional dependencies as needed. Use `pnpm run setup:cli` for the CLI or `pnpm run setup:dev` for the full development environment. Use Node.js 24.x for all BehaviorTrees commands.

[Piskel](ThirdParty/piskel/README.md#dependency-profiles) installs Web, Electron and MCP runtime dependencies by default. Its launchers temporarily add build tools when the editor needs rebuilding. Tests and lint install the full development profile. Run `pnpm run setup:runtime` in `ThirdParty/piskel/` after development to remove those tools.

### Share the Electron runtime

After installing dependencies, run `pnpm run client` from any tool's root directory. You can also use `./start-client.sh` or `start-client.bat` on Windows. The first launch downloads and verifies Electron as needed. Web-only use requires no Electron setup.

The `ThirdParty/.shared-electron` marker tells the desktop tools to share `ThirdParty/.electron/<version>/<platform>-<arch>/`. Standalone clones use their own `.electron/` directories. Git ignores these directories. Manually packaged standalone apps still bundle their own runtime.

When upgrading, run `pnpm install --frozen-lockfile` in each tool directory. If you have launched a desktop client before, pnpm may retain the old extracted runtime. Close the client, move its old `node_modules` aside, reinstall, and remove the backup once you have verified the installation. To check the shared path, run `node -p "require('electron')"` in each installed tool directory. In Piskel, run `pnpm run client:test` to check the local editor and its launchers.

When upgrading Electron, update the version, `patches/electron.patch`, and lockfile in all desktop tools together. Each repository includes its own patch for standalone installation.

## Deploy the game library

Follow the [SakuraGame deployment guide](Books/Deployment.md) to start the library on a new machine, migrate published games, or verify browser access from another device.

## Work with an agent

Open the repository root as your project in Codex, Claude Code, DeepSeek Harness, WorkBuddy, or another AI agent that can work with local files. Start a new conversation, ask the agent to read the [project guidelines](AGENTS.md), and answer its questions as you go.

### Create a game

Describe the theme, what the player does, and any controls or visual style you already have in mind.

> Help me create a 2D food delivery game set in a night market. Players cycle through alleyways to deliver meals before they get cold. Let's work out the gameplay together first.

### Remake a published game

Find the original in the library, click **Remake** (重做), and paste the copied prompt into your chat. Tell the agent what to keep and what to change. You can also give it the original game ID directly.

> Help me remake game `<original-game-id>`. Keep the food deliveries, shorten the routes in the first few levels, and make it rain at the night market.

The final question for a new game or remake sets the total development time. Choose **30 minutes, 1 hour, 5 hours, Unlimited, or Custom**. For Custom, enter a duration with units such as “90 minutes”. Planning, implementation and fixes share 85%, with 15% for independent review. See the [stage allocations](Books/QualityStandards.md#active-development-time). Unlimited keeps the time log without deadlines. Waiting for your approval is excluded.

### Approve the plan, review the game, and publish

1. **Approve the plan.** The agent pauses after delivering the plan. Ask for changes or confirm that development can proceed.
2. **Review the results.** Read the agent's findings and try the game yourself. If something needs work, describe what happened and at which step. The agent will repeat the review after the fix.
3. **Authorize publication.** Once the game passes review, explicitly tell the agent to publish. You'll get a game link and ID to play the game or start another remake.

## License

The [MIT License](LICENSE) covers SakuraGame's original code and documentation. Third-party code and assets retain their own licenses and copyright notices.

**VegetationStudio** and its modified versions follow the [license for koerye/foliage-mass-prototype](https://github.com/koerye/foliage-mass-prototype/blob/b8f8d3c2c2e2c5661220911f47c0603d213f7ba2/LICENSE).

- **Software and source code.** You may modify and redistribute the tool for noncommercial purposes. Keep the original copyright notice and `LICENSE` with all copies and substantial portions. Obtain the copyright holder's written permission before distributing the tool commercially or embedding it or its code in a commercial game.
- **Generated assets.** You may run or modify the tool internally to create models, textures, and other assets for commercial games. You can distribute these assets without royalties, attribution, or a copy of the tool's license. Separate terms still apply to any third-party materials you import.

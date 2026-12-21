# SakuraGame

[简体中文](README.zh-CN.md)

SakuraGame helps you build games with AI agents. Start with a one-sentence idea and turn it into a 2D or 3D game you can play in a browser. You can also pick a published game from the library and build a new version from a copy of the original.

## What you can do

- **Turn an idea into a game plan.** The agent asks what players do, how they control the game, and how the game responds. Together you define the art, sound, and acceptance criteria. Start with a rough idea or bring an existing design.
- **Build and playtest the game.** The agent implements the approved mechanics, interface, and assets, then checks that players can complete the core gameplay loop. The review tells you what passed, what needs work, and what still needs testing.
- **Remake a published game.** Keep the core mechanics and change the levels, difficulty, controls, or art, or redesign the gameplay. The remake starts from a copy and publishes as a separate game. The original stays playable.
- **Browse and play published games.** Search the library by name, filter by 2D or 3D, and play in a browser or client. For games with a project archive, you can start a remake from the library.

## Clone the full project

The main repository and all six tool repositories are public and available over HTTPS.

### First checkout

```bash
git clone --recurse-submodules https://github.com/raywang3543/SakuraGame.git
cd SakuraGame
git submodule status --recursive
```

This checks out BehaviorTrees, MidiConverter, PlinkFX, VegetationStudio, Material2D, and DualGridTiles under `ThirdParty/` at the commits pinned by the main repository. The last command lists the six submodules and their checked-out commits.

[Material2D](Books/thirdParty/material2d.md) generates material maps from ordinary images and previews lighting in real time. [DualGridTiles](Books/thirdParty/dualgridtiles.md) lets you edit dual-grid terrain and export map assets for engine2d.

### Existing checkout

If you used a plain `git clone`, run this from the repository root.

```bash
git submodule update --init --recursive
```

Run the same command after pulling updates to keep the submodules in sync. See the [tool guides](Books/thirdParty/) for dependencies, startup commands, and MCP configuration.

If you previously initialized submodules under `Tools/`, old checkouts may remain there after an upgrade. If your version tracked Material2D or DualGridTiles as ordinary directories, save local changes before running `git pull --no-recurse-submodules`. If dependencies, configuration, or build artifacts remain in those directories after the pull, move the remaining directories outside the repository as a backup. Then run `git submodule update --init --recursive`.

### Install tool dependencies

We recommend Node.js 24 and pnpm 10.30.1. You can clone, install, and run each tool independently. Each repository keeps its own `pnpm-lock.yaml` and `node_modules`. By default, pnpm shares its store across projects on the same disk for the same user. Install only the tools you need. For example, to start Material2D, run the following commands.

```sh
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
pnpm store path
pnpm start
```

When migrating from npm, move the tool's old `node_modules` aside before installing from the lockfile. Repeat the install if a submodule update changes the lockfile.

[BehaviorTrees](Books/thirdParty/behaviortrees.md) installs only the dependencies for local MCP use by default. Run `pnpm run mcp:test` in `ThirdParty/BehaviorTrees` to check the six tools. The web and desktop launchers install additional dependencies as needed. Use `pnpm run setup:cli` for the CLI or `pnpm run setup:dev` for the full development environment. Build the classic editor in `apps/editor-classic` separately with its original npm workflow.

### Share the Electron runtime

After installing dependencies, run `pnpm run client` from any tool's root directory. You can also use `./start-client.sh` or `start-client.bat` on Windows. The first launch downloads and verifies Electron as needed. Web-only use requires no Electron setup.

The `ThirdParty/.shared-electron` marker tells the six submodules to share `ThirdParty/.electron/<version>/<platform>-<arch>/`. Standalone clones use their own `.electron/` directories. Git ignores these directories. Manually packaged standalone apps still bundle their own runtime.

When upgrading, run `pnpm install --frozen-lockfile` in each tool directory. If you have launched a desktop client before, pnpm may retain the old extracted runtime. Close the client, move its old `node_modules` aside, reinstall, and remove the backup once you have verified the installation. To check all six clients, install dependencies for the other five tools and run `pnpm run setup:desktop` in `ThirdParty/BehaviorTrees`. Then run `node Tools/test-electron-runtime.mjs` from the SakuraGame root to check the shared path, actual versions, and any leftover runtimes.

When upgrading Electron, update the version, `patches/electron.patch`, and lockfile in all six repositories together. Each repository includes its own patch for standalone installation.

## Deploy the game library

Follow the [SakuraGame deployment guide](Books/Deployment.md) to start the library on a new machine, migrate published games, or connect a client.

## Work with an agent

Open the repository root as your project in Codex, Claude Code, DeepSeek Harness, WorkBuddy, or another AI agent that can work with local files. Start a new conversation, ask the agent to read the [project guidelines](AGENTS.md), and answer its questions as you go.

### Create a game

Describe the theme, what the player does, and any controls or visual style you already have in mind.

> Help me create a 2D food delivery game set in a night market. Players cycle through alleyways to deliver meals before they get cold. Let's work out the gameplay together first.

### Remake a published game

Find the original in the library, click **Remake** (重做), and paste the copied prompt into your chat. Tell the agent what to keep and what to change. You can also give it the original game ID directly.

> Help me remake game `<original-game-id>`. Keep the food deliveries, shorten the routes in the first few levels, and make it rain at the night market.

### Approve the plan, review the game, and publish

1. **Approve the plan.** The agent pauses after delivering the plan. Ask for changes or confirm that development can proceed.
2. **Review the results.** Read the agent's findings and try the game yourself. If something needs work, describe what happened and at which step. The agent will repeat the review after the fix.
3. **Authorize publication.** Once the game passes review, explicitly tell the agent to publish. You'll get a game link and ID to play the game or start another remake.

## License

Original code in this project is available under the [MIT License](LICENSE). Third-party code and assets retain their own licenses and copyright notices. Follow their terms when using or redistributing them.

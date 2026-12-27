# SakuraGame third-party tools

[简体中文](README.zh-CN.md) · [Project overview](../README.md)

Open the SakuraGame repository root in your AI agent and describe what you want to make, such as a looping walk animation or a map with automatic terrain transitions. You can also use each editor in a browser or on the desktop. Select a tool name below for its SakuraGame guide, including MCP setup and export instructions.

## Set up and launch a tool

The seven tools are [Git submodules](../.gitmodules). If you cloned without submodules or pulled a new version of SakuraGame, run these commands from the repository root to check out the revisions recorded by the parent repository and verify their status.

```sh
git submodule update --init --recursive
git submodule status --recursive
```

Use [Node.js 24 and pnpm 10.30.1](../Books/Deployment.md#environment-and-tool-versions). Install dependencies only for the tools you need. Each has its own lockfile and `node_modules` directory. Repeat the install step when its lockfile changes. For example, to open Material2D in a browser at [127.0.0.1:7010](http://127.0.0.1:7010/), run the following from the repository root.

```sh
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
./start-service.sh
```

In any tool directory, run `./start-service.sh` for the web editor or `./start-client.sh` for the desktop app. In PowerShell, use `.\start-service.bat` or `.\start-client.bat`. The tables list the default web ports.

The [`.shared-electron`](.shared-electron) marker lets all seven desktop apps share a runtime under `ThirdParty/.electron/` for each Electron version, platform and architecture. The first launch downloads and verifies Electron if needed. A standalone clone uses its own `.electron/` directory. The web editors work without Electron.

## Dependency profiles

Run these commands in the individual tool directory. A fresh install keeps the packages needed by the web, desktop and MCP entry points, including the small Electron launcher. Use the default install flags so the launcher is available even where the packager requires Electron in `devDependencies`.

| Command | When to use it |
| --- | --- |
| `pnpm install --frozen-lockfile` | Set up a new checkout or refresh a changed lockfile. |
| `pnpm run build` | Rebuild the tool. Temporary dependencies are removed on success or failure. |
| `pnpm run setup:build` | Keep build tools for repeated builds. |
| `pnpm run setup:dev` | Keep the full development environment. Tests, lint and hot reload can select this automatically. |
| `pnpm run setup:runtime` | Stop development processes first. Remove local build and test packages left by development, older installations or interrupted builds. Keep generated files, user data, the pnpm store and shared Electron. |

Launchers reuse current files. Missing or stale output can trigger a build before startup. An MCP request to a running server does not reinstall dependencies. BehaviorTrees and MidiConverter keep esbuild for in-memory compilation at server startup. Piskel prepares its editor on startup. VegetationStudio prepares the source desktop app only when it needs to launch it.

DualGridTiles ships its codecs. Use `pnpm run build:codecs` after changing them. In PlinkFX, `pnpm run build` builds the CLI and MCP bundle, while `pnpm run gallery:build` builds the web and desktop workbench. In BehaviorTrees, use `pnpm run build:web`, `build:desktop`, `build:cli` or `build:deploy` for individual targets.

To check all seven profile managers, run `node --test ThirdParty/profiles.test.mjs` from the SakuraGame root. The test installs locked packages in temporary directories, simulates compiler failures and verifies cleanup. Run `pnpm run setup:test` in Piskel for concurrent startup and profile switching.

## Gameplay and maps

| Task | Tool | Web port | What it does |
| --- | --- | --- | --- |
| Design NPC decisions | [BehaviorTrees](../Books/thirdParty/behaviortrees.md) | 7007 | Connects actions and conditions in a visual tree, checks for cycles and missing children, and exports Behavior3 JSON or BehaviorTree.CPP XML. |
| Paint terrain and place scenery | [DualGridTiles](../Books/thirdParty/dualgridtiles.md) | 7011 | Selects transition tiles from a 4 × 4 atlas as you paint. Places scenery on separate layers and exports a map manifest and PNGs for engine2d. |

## Art and animation

| Task | Tool | Web port | What it does |
| --- | --- | --- | --- |
| Animate pixel art | [Piskel](../Books/thirdParty/piskel.md) | 7012 | Edits sprites frame by frame with layers and playback previews. The MCP atlas export pairs a PNG sprite sheet with JSON frame rectangles and durations. |
| Light a 2D image | [Material2D](../Books/thirdParty/material2d.md) | 7010 | Generates height, normal and specular maps from one image. Move the light to check the result and export a packed texture for engine2d. |
| Build a 3D environment | [VegetationStudio](../Books/thirdParty/foliage-mass-prototype.md) | 7006 | Generates plants and rocks, sculpts terrain and arranges scenes. Exports GLB models or scenes with optional lighting data. |

## Music and sound effects

| Task | Tool | Web port | What it does |
| --- | --- | --- | --- |
| Convert a score to MIDI | [MidiConverter](../Books/thirdParty/midiconverter.md) | 7002 | Opens MusicXML or ABC notation, checks the score and lets you edit and audition notes in a piano roll before exporting standard MIDI. |
| Make game and UI sounds | [PlinkFX](../Books/thirdParty/plinkfx.md) | 7003 | Synthesizes sounds such as footsteps, pickups and clicks. Adjust pitch and duration, compare variations and export WAV or OGG audio. |

Each tool retains its own license. See the [project license notes](../README.md#license) for the terms covering VegetationStudio and the assets it generates.

# MidiConverter score conversion tool

`ThirdParty/MidiConverter` processes scores locally. Open MusicXML (`.xml`, `.musicxml`, `.mxl`) or ABC notation (`.abc`) to parse, validate, edit and export standard MIDI in the browser, with a piano roll and live preview. Web and desktop also accept standard MIDI for playback and render any of these inputs to stereo WAV with built-in synthesis or a local SoundFont. Use the same page through a web server or Electron, or connect an AI client via MCP. Version 1.0.0 (`private`, ESM) uses Vite 8, TypeScript 5.9, musicxml-io and Tone.js with Electron 45 for desktop. Parsing, editing, preview and export run locally without a backend or network service. The local stdio MCP process also keeps data on the device. [Page entry point](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/index.html) · [Package definition](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/package.json) · [Page logic](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/main.ts) · [Editing operations](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/editor-ops.ts) · [Desktop shell](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/electron/main.cjs) · [MCP tools](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/index.ts)

## Features

| Feature | Behavior | Implementation |
| --- | --- | --- |
| Score parsing | Detect by **file contents** regardless of extension. ZIP signature `PK\x03\x04` identifies compressed `.mxl` for `parseAuto(Uint8Array)`. Roots `score-partwise` or `score-timewise` route MusicXML text to `parseAuto(text)`. An `X:` field (after optional BOM, blank lines and `%` comments) or `K:` field routes ABC to `parseAbc`. Otherwise `parseAuto` reports a specific error. An initial `MThd` selects playback-only MIDI import. Limit 25 MB per source file. | [src/main.ts](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/main.ts) `parseBytes` / `loadFile` |
| Score information | The file bar shows title and filename. The player shows duration. Advanced tools → Score details lists part, measure and note counts and detected format. | `refreshDerived` |
| Structural validation | Errors and empty-score warnings appear below export controls. Structural errors disable MIDI export. Empty scores disable both exports. Nonblocking notices appear under Advanced tools. | `refreshDerived` |
| MIDI export | `exportMidiWithTimingMap(score, { defaultTempo: 120 })` produces SMF Type 1 MIDI bytes at 480 TPQ by default and a timing sidecar mapping MIDI time to measures and beats in both directions. | `loadFile` |
| Local SoundFont | Read SF2/SF3, select presets by MIDI channel, render in a dedicated worker and reuse the same WAV for preview and download. | [Panel](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/soundfont-panel.ts) · [Renderer](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/soundfont.ts) |
| Built-in preview | `@tonejs/midi` reads the exported bytes back for Tone.js playback so users hear the exported MIDI. Melodic tracks use `PolySynth` with up to 64 voices. Percussion uses `MembraneSynth`. | `createInstruments` / `scheduleSong` / `renderBuiltin` |
| Playback controls | Play, pause, stop, seek, adjust speed (0.5×, 0.75×, 1×, 1.25×, 1.5×, 2×), assign channel sounds and adjust preview volume. Playback stops and resets to 0:00 at the end. | `togglePlay` / `stopPlayback` / event handlers |
| Piano roll | The lower canvas draws notes across the score's actual pitch range with translucent percussion. The upper canvas draws the playhead. Both scale by device pixel ratio and redraw on resize. | `drawRoll` / `drawPlayhead` |
| Editing | Choose a part, measure, note or pitch and supply parameters for 88 data-driven operations in 8 groups (`src/editor-ops.ts`). Each edit pushes undo history, marks changes and recomputes validation, MIDI, metadata and the roll. Undo with Ctrl/Cmd+Z. | `applyEdit` / `refreshDerived` |
| Downloads | **Export MIDI** wraps bytes in an `audio/midi` Blob. Replace the source extension with `.mid`, falling back to the title or `score` if unnamed. Validation errors disable this button. **Export score** serializes the edited Score in its original or selected format and uses the same Blob and `a.download` flow. The browser lacks the source path, so users replace originals manually after download. | Download handlers / `serializeCurrent` / `downloadScore` |

Keep these details in mind when exporting or previewing.

- **Speed affects playback only.** Scheduling divides note times and durations by `rate` (e.g. `note.time / rate`). MIDI retains original speed. Changing speed rebuilds the schedule and restores position in score time.
- **Use the longer duration.** The page uses `max(sidecar.durationSec, midi.duration)` to handle differences between the tempo map in `@tonejs/midi` and the export timeline.
- **The sidecar stays in the page.** `TimingSidecar` includes `durationSec`, `ticksPerQuarterNote`, measure and tempo `breakpoints` and `expressions` such as sustained notes and ritardando. The page currently uses it only for duration and offers no download.
- **Built-in percussion follows export.** `@tonejs/midi` reports `track.instrument.percussion`, which selects the drum synth. Drum duration is capped at 0.3 seconds and velocity has a minimum of 0.05.
- **The roll adapts to pitch.** Extend the lowest and highest notes by 2 semitones on each side. Expand symmetrically to at least 24 semitones and clamp to MIDI 0–127. Empty scores use A0–C8. Draw guides at each C. Note height stays near 1/88 of canvas height (minimum 1.5 pixels). Only width varies with duration.
- **Validation errors block MIDI and WAV downloads.** MIDI generation, playback and roll inspection remain available for diagnosis. The export area shows errors and disables MIDI export.
- **Empty scores cannot be exported.** A zero-note score, such as plain text misidentified as ABC because of a `K:` line, disables downloads and displays “The score contains no notes and cannot be exported” to prevent empty MIDI files.

## Startup

Web, desktop and MCP require **Node.js 24.x** and pnpm 10.30.1. MCP keeps esbuild for startup. The web and desktop launchers reuse `dist/` and remove temporary build packages after rebuilding. Run `pnpm run setup:runtime` after tests. Run these commands in `ThirdParty/MidiConverter`.

```bash
cd ThirdParty/MidiConverter
pnpm install --frozen-lockfile
```

| Entry point | Command | Details |
| --- | --- | --- |
| Desktop client | `bash start-client.sh` or `pnpm run client` | Electron uses `midi-converter://app/` to read `dist/` directly. **No port or running web server is required.** The script checks dependencies, rebuilds when sources are newer than `dist/`, launches Electron and forwards extra arguments unchanged. |
| Web server | `bash start-service.sh [port]` | Defaults to 7002. Probe for an existing instance and exit with a notice if found. Install and build as needed, then serve `dist/` with Node on the selected loopback port. |
| Web development | `pnpm run dev` | Vite development server at fixed address `127.0.0.1:7001`. |
| Build | `pnpm run build` | Run `tsc --noEmit` for strict type checking, then `vite build` to write `dist/`. |
| Web preview | `pnpm run preview` | Preview `dist/` on `127.0.0.1:7002`. Equivalent to `start-service.sh` without probing. |
| Desktop development | `pnpm run client:dev` | Start `pnpm run dev` first. The client loads `http://127.0.0.1:7001` for immediate source updates. |
| MCP server | `pnpm run mcp` | Start the stdio server (`node mcp/server.mjs`) through an MCP client. Manual launches wait for JSON-RPC on stdin. See [MCP integration and usage](#mcp-integration-and-usage). |
| MCP self-test | `pnpm run mcp:test` | Run the 7 end-to-end checks in `mcp/test.mjs`, including a stdio client connected to a real subprocess. |

Two startup constraints apply.

- **Ports are fixed.** `vite.config.ts` sets development to 7001 and preview to 7002 with `strictPort`. Occupied ports cause immediate failure. Four repository tools share the 7001–7008 range. MidiConverter uses 7001 and 7002. Desktop uses no port.
- **Avoid opening `dist/index.html` directly.** The build references scripts and styles through absolute `/assets/...` paths and uses `type="module"`. Loading via `file://` fails. Use HTTP or the desktop client.

## Usage

1. Click Import score or drag a file into the import area. The picker accepts `.xml`, `.musicxml`, `.mxl`, `.abc`, `.mid` and `.midi`. Dragged files are identified by content.
2. For editable scores, click Export MIDI for `.mid` or Export score for the current score in its original format. Preview playback and seek with the progress bar first if desired.
3. Expand Advanced tools to adjust playback speed, inspect score details or select a target and edit. Undo with Ctrl/Cmd+Z. Choose an output format and click Export edited score.
4. Click Replace score or drag another file onto the file bar to switch.

### Built-in sounds, local SoundFonts and WAV export

The same preset browser and channel menus serve both sources. The built-in library offers four melodic sounds and Synth Drums, numbered 01–05. Click a row to audition without changing the score. Assign sounds in the channel menus after importing a score or MIDI. Built-in melodic channels default to Soft Piano. **导出 WAV** renders those assignments at the original tempo in a separate offline audio context. Removing a local bank restores the current score’s built-in assignments.

Click **加载本地音色库** with or without a score and select an SF2 or SF3 file up to 256 MB. In SakuraGame, one option is `Skills/audio-make/assets/soundfonts/basic/GeneralUser-GS.sf2` when installed. No SoundFont file is bundled with MidiConverter.

The [preset browser](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/preset-browser.ts) lists Chinese and English names with bank and program numbers. Search either language or a number, filter drum kits or melodic presets, and click a row to hear a short sample. Click again or press Escape in the list to stop. Arrow keys move focus and Enter or Space triggers the selected row. Auditioning pauses playback while preserving the song position and cached WAV. The [local name dictionary](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/src/preset-names.ts) recognizes common abbreviations and variations. Unknown entries retain the source name with a custom label for the missing language.

With a local SoundFont, keep the original MIDI programs or override individual channels. Tracks sharing a channel use the same selection. Channel 10 lists drum kits. The three numbers after a preset name are bank MSB, bank LSB and program. Press Play to preview or **导出 WAV** to download. Both modes export up to 10 minutes of music to normalized 44.1 kHz, 16-bit stereo PCM with a two-second release tail. You can cancel during rendering. Preview speed and volume leave the downloaded samples unchanged.

Changing the score or a preset invalidates the audio. Replacing the source retains the bank and clears the channel choices. Removing the bank restores the built-in synth. Direct MIDI imports have no score editor. SoundFonts, channel overrides and WAV files stay local and are excluded from share links, score exports and MIDI downloads. MCP does not render WAV. Run `pnpm run audio:test` for the synthetic SoundFont regression tests.

On parse failure the page restores the import control and prompts you to check the file format.

## MCP integration and usage

MCP follows the layers used in `ThirdParty/BehaviorTrees`, **pure logic → official SDK tool registration → stdio launcher bundled in memory by esbuild**. AI clients such as Claude Desktop, WorkBuddy and ChatGPT can read, validate, edit and convert scores and generate local editor links. The service runs entirely locally without a listening port, network access or account.

### Components and execution

| File | Role |
| --- | --- |
| [mcp/core.ts](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/core.ts) | Core logic for content-based XML/MXL/ABC detection and parsing, `validate` checks, statistics, four-format conversion, operation listing and execution, and link encoding with `deflateRaw` and base64url. |
| [mcp/index.ts](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/index.ts) | Use the `@modelcontextprotocol/server` package's `McpServer` to register 7 tools with zod validation, `annotations` and `instructions`. |
| [mcp/server.mjs](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/server.mjs) | The stdio entry point bundles `mcp/index.ts` and its dependency `src/editor-ops.ts` in memory using esbuild. Load via `module.registerHooks` and pass to `serveStdio`. Requires no disk writes or prebuild. Exports `loadMcpEntry` for tests. |
| [mcp/test.mjs](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/test.mjs) | 7 end-to-end tests (`node:test`), including a real subprocess connection with `StdioClientTransport`. |
| [mcp/mcp.json](https://github.com/raywang3543/MidiConverter/blob/c212ef53995ffb0d9e7220b9d2350501d040561e/mcp/mcp.json) | Example client configuration. |

The server is **stateless**. Each call supplies a score and returns data or a new score. It saves no session and leaves original files untouched. No web server or `pnpm run build` is required.

```bash
cd ThirdParty/MidiConverter
pnpm install --frozen-lockfile              # Install MCP SDK and other dependencies on first use
pnpm run mcp:test    # 7 end-to-end self-tests (all passing in the recorded check)
pnpm run mcp         # Launch from an MCP client. Manual runs wait for JSON-RPC on stdin.
```

### Client configuration

Merge `mcp/mcp.json` into your client settings, such as WorkBuddy's `~/.workbuddy/mcp.json`.

```json
{
  "mcpServers": {
    "midiconverter": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/MidiConverter/mcp/server.mjs"]
    }
  }
}
```

Replace the absolute path in `args` with the actual checkout path and mark the server trusted in the client's custom connectors. When using `command: "node"`, ensure `node` on PATH resolves to Node.js 24.x.

### Tool overview

All tools return JSON text. Text formats (XML and ABC) include `text` and `base64`. Binary formats (MIDI and MXL) include only `base64`.

| Tool | Purpose | Key parameters |
| --- | --- | --- |
| `validate_score` | Parse and validate. Return `valid`, `exportable`, counts of parts, measures and notes, and all errors, warnings and informational messages | Score source |
| `score_info` | Summarize title, format, part IDs and names, measures, notes and estimated duration | Score source |
| `convert_score` | Export MIDI, MusicXML, compressed MXL or ABC with byte count, base64 and duration | Score source + `to` (`midi` \| `xml` \| `mxl` \| `abc`) |
| `list_operations` | List all 88 operations in 8 groups with `id`, `needs` and field definitions | None |
| `apply_operation` | Apply one edit and return the score in its original format, context used and validation results | Score source + `opId` + `values` + `context` |
| `create_editor_link` | Generate a local editor link containing `#score=` | Score source + `baseUrl` |
| `get_example` | Return a built-in ABC example (`scale` / `twinkle` / `canon`). Omit `id` to list examples | Optional `id` |

Supply exactly one **score source**, either `score` (MusicXML or ABC text), `path` (local path including `.mxl`) or `base64` (file contents, convenient for binary `.mxl`). Limit each input to 25 MB.

For `apply_operation`, organize `values` using the field definitions from `list_operations`, indexed by `key`. Optional `context` accepts `partIndex`, `measureIndex`, `noteIndex`, `voice`, `staff`, `position` and `pitch`. Default to the first note of measure 0 in part 0. In an empty measure `noteIndex` is -1. Operations where `needs` is `note` require a resolvable note.

### Typical workflow

Start with `get_example` or a user score. Check for errors with `validate_score`. Inspect structure with `score_info`. Find the operation ID and arguments with `list_operations`. Run `apply_operation` and use the returned `score` as the next source. Call `convert_score` with `to: "midi"` for base64 MIDI or `create_editor_link` for an editor link.

This example transposes the full score up 2 semitones.

```json
{
  "name": "apply_operation",
  "arguments": {
    "score": "X:1\nT:Scale\nM:4/4\nK:C\nC D E F|G A B c|",
    "opId": "transpose",
    "values": { "semitones": 2 }
  }
}
```

Pass the returned `score` to `convert_score` as `score` and set `to` to `"midi"`. Decode the `base64` field for a standard SMF beginning with `MThd`.

### Share links

`create_editor_link` serializes the score, compresses with `deflateRaw` and encodes it as base64url in the fragment (`#score=...`). **The link contains all data and nothing is uploaded.** `src/main.ts` uses `DecompressionStream('deflate-raw')` to decode and load it and listens for `hashchange` so changing the link on the same page reloads the score.

- Web uses `baseUrl` with default `http://127.0.0.1:7002`. Start `bash start-service.sh` first.
- For desktop pass `midi-converter://app/`. In `electron/main.cjs` the `second-instance` handler receives links with `#score=` and forwards them to the window.
- Links longer than roughly 30000 characters trigger a `warning` because some chat apps truncate them.

### Constraints

- `apply_operation` and `convert_score` leave original files intact. Save edited results yourself or export with the editor's download controls.
- The **target format** determines output independently of the input. Supply `mxl` input through `path` or `base64` only.
- Playback and piano roll are page features. MCP permits export even when the page blocks it for validation errors. Check `validate_score` results for `valid` and `exportable` before exporting.

## Code structure

Most page logic lives in `src/main.ts`. The 88 operation definitions live in `src/editor-ops.ts` (859 lines). The standalone `mcp/` directory shares `editor-ops.ts` with the page. One Electron main process file implements the desktop shell.

| File | Lines | Role |
| --- | --- | --- |
| `index.html` | 184 | Page structure, controls and accessible labels for four cards covering upload, score information, editing, and playback and export. |
| `src/main.ts` | 1064 | DOM access, state, file loading with detection, validation and MIDI export, editing panel, undo history, scheduling, piano roll, `#score=` link loading and event binding. |
| `src/editor-ops.ts` | 859 | Data definitions for 88 operations in 8 groups, including field metadata, prerequisites `needs` and `OperationResult` / `Score` normalization shared by page and MCP. |
| `src/style.css` | 303 | Dark theme and responsive layout. At widths ≤ 640px the information grid uses two columns and exports stack vertically. The `[hidden]` rule prevents an element's `display` from overriding hidden state. |
| `vite.config.ts` | 8 | Set development port 7001 and preview port 7002 with `strictPort`. |
| `electron/main.cjs` | 197 | Register `midi-converter://app/` to read `dist/` under a CSP restricting file access to `dist/`. Manage windows, Chinese menus, single-instance behavior, external browser links and `second-instance` links containing `#score=`. Load the development server when `ELECTRON_DEV_URL` is set. |
| `start-client.sh` | 17 | Check dependencies, rebuild when sources are newer than `dist/` and launch Electron. |
| `start-service.sh` | 30 | Validate ports, probe existing servers, delegate preparation and serving to `tooling/serve.mjs`. |
| `mcp/core.ts` | 363 | Core MCP parsing, validation, information, four-format conversion, operation discovery and execution, and link encoding. |
| `mcp/index.ts` | 189 | Register 7 MCP tools with McpServer, zod and annotations. |
| `mcp/server.mjs` | 52 | Bundle stdio in memory with esbuild, `module.registerHooks` and `serveStdio`. |
| `mcp/test.mjs` | 122 | 7 end-to-end tests including a real stdio client connection. |
| `mcp/mcp.json` | 8 | Example MCP client configuration. |

The desktop shell uses the following settings.

- **No port required.** A custom protocol reads local files. Call `registerSchemesAsPrivileged` before `app.whenReady()` to register it as a standard secure origin.
- **Allow blob: in CSP.** The `Content-Security-Policy` header includes `script-src` and `worker-src` directives that both allow `blob:`. Tone.js creates Worker and AudioWorklet modules from blobs. Blocking them stalls playback. Only the SoundFont worker script receives `'wasm-unsafe-eval'` for the SF3 decoder.
- **Isolation by default.** Windows use `contextIsolation: true`, `nodeIntegration: false` and `sandbox: true` without preload. The shell blocks internal and external navigation and new windows. Only `http(s)` links open in the system browser.

## Dependencies

| Package | Version | Purpose |
| --- | --- | --- |
| `musicxml-io` | 0.14.0 | Parse MusicXML, `.mxl` and ABC, validate structure and export MIDI with timing maps. MIT license. |
| `@tonejs/midi` | 2.0.28 | Read exported MIDI bytes for tracks, note timing and duration in the preview and roll. |
| `spessasynth_core` | 4.4.16 | SoundFont parsing, MIDI sequencing, offline synthesis and WAV encoding in the worker. |
| `tone` | 15.1.22 | Web Audio synthesis and Transport scheduling. |
| `typescript` | 5.9.3 | Strict type checking (`strict`, `noUnusedLocals`, `noUnusedParameters`). |
| `vite` | 8.4.4 | Development server and production builds. |
| `electron` | 45.6.1 | Desktop shell (devDependency). |
| `@modelcontextprotocol/server` | 2.5.0 | MCP server SDK with `McpServer`, `serveStdio` and in-memory transport. |
| `@modelcontextprotocol/node` | 2.1.2 | Node runtime adapter for the MCP SDK. |
| `zod` | 4.6.7 | MCP tool input schema validation. |
| `@modelcontextprotocol/client` | 2.5.0 | MCP client (devDependency used only for `mcp:test`). |
| `esbuild` | 0.28.2 | Bundle the MCP entry point in memory at launch (devDependency). |

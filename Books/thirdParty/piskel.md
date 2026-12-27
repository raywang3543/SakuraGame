# Piskel pixel animation with MCP

Use Piskel during [art production](../../Skills/implement-game/references/assets.md#2d-frame-by-frame-animation-with-piskel) for pixel poses that change over time. Select it [per action](../../Skills/plan-game/references/art-references.md#2d-frame-animation). The game loads a PNG atlas and JSON metadata through GameAsset. Players need only the packaged assets and the existing Flame runtime.

## Connect the editor

Check the [tool versions](../Deployment.md#environment-and-tool-versions) and [local launchers and tool list](../../ThirdParty/piskel/README.md). From the repository root run `codex mcp get piskel --json`. Check that the enabled stdio entry runs Node with this checkout's absolute [server path](../../ThirdParty/piskel/mcp/server.mjs). If the entry is missing, register it once in the user's Codex configuration. In a POSIX shell use the following command.

```sh
codex mcp add piskel -- "$(command -v node)" "$PWD/ThirdParty/piskel/mcp/server.mjs"
```

For other clients use the [stdio configuration template](../../ThirdParty/piskel/mcp/mcp.json) with the actual absolute path. Refresh the client if needed. Discover the tools and call `get_state`. If startup times out, run `pnpm install --frozen-lockfile` and `pnpm run build` in `ThirdParty/piskel/`, then retry. Run `pnpm run mcp:test` there to diagnose the server. It installs the [development tools](../../ThirdParty/piskel/README.md#dependency-profiles) on demand. When finished, run `pnpm run setup:runtime` to return to the smaller install. For headless operation install Chromium with `pnpm exec playwright install chromium` and set `PISKEL_HEADLESS=1` on the server.

Startup checks the cached editor and releases temporary dependencies after a rebuild. Individual MCP calls reuse the session. Each stdio connection owns one document in an isolated editor. Web on port 7012 and the standalone desktop client have separate sessions. To see the MCP editor in desktop mode call `editor_window` with `{"visible":true}`. Use `screenshot` to inspect the UI. Before replacing the document or disconnecting, call `save_project` and export any needed custom palette. Session saves and undo history expire. Resume with `open_project` on the saved copy. Preserve user originals.

## Author one action

[Register the temporary workspace](../../AGENTS.md#temporary-workspace-and-cleanup) and create `Tools/Agent/piskel/<asset>/<action>/` first. Use absolute paths on the MCP host. Keep the editable project, inputs, GIF previews and ZIP there. Follow the [pose guide](../../Templates/style/docs/game/references/game-2d-animation.md) for framing and contacts.

- For aligned source poses, call `import_images` with ordered `paths` and explicit `fps`. To slice a regular sheet, set cell `width`, `height`, origin `x`, `y`, `gap` and frame `limit` as needed. Cells load row first. Use a common crop and pivot. Preserve soft alpha outside this importer.
- For direct drawing start with `new_project`. Edit with `frame`, `layer`, `draw`, `set_pixels` and `transform`. Coordinates start at the top left, frame indices start at zero and layer zero is at the bottom. Use `preferences` with `{"ONION_SKIN":true}` to compare poses.
- Set a positive FPS with `project_settings`. The atlas stores one rounded millisecond duration per frame. Repeat an index for a deliberate hold. Explicit `indices` take precedence over `visibleOnly`. Without either option hidden frames are included. Omit `layer` for the composite. Use the same selection in preview and export.

### Example MCP calls

This two-pose spark expands around a fixed center. Replace `<dir>` with the absolute path of a fresh `Tools/Agent/piskel/spark/pulse/` directory. Send each line as a separate call on the same connection. Check `get_state` for unsaved work before proceeding. The PNG preview shows both poses side by side. Inspect the GIF for playback and the actual game for final timing.

```jsonl
{"name":"get_state","arguments":{}}
{"name":"new_project","arguments":{"name":"Spark pulse","width":9,"height":9,"fps":8}}
{"name":"set_pixels","arguments":{"pixels":[{"x":4,"y":4,"color":"#FFF2A0"}]}}
{"name":"frame","arguments":{"action":"duplicate"}}
{"name":"draw","arguments":{"strokes":[{"tool":"stroke","primary":"#FFF2A0","points":[[1,4],[7,4]]},{"tool":"stroke","primary":"#FFF2A0","points":[[4,1],[4,7]]}]}}
{"name":"preview","arguments":{"indices":[0,1],"columns":2,"scale":8}}
{"name":"save_project","arguments":{"path":"<dir>/pulse.piskel"}}
{"name":"export_animation","arguments":{"format":"gif","indices":[0,1],"path":"<dir>/pulse.gif"}}
{"name":"export_animation","arguments":{"format":"atlas","indices":[0,1],"columns":2,"scale":1,"inline":false,"path":"<dir>/atlas.zip"}}
```

## Sync and play

Use the [sync script](../../Skills/implement-game/scripts/sync_piskel.py) after GameAsset setup. Run from the repository root with the ZIP, asset name and action name. Repeated identical syncs are safe. Use `--overwrite` only after checking the changed files for that action.

```sh
Skills/.venv/bin/python -B Skills/implement-game/scripts/sync_piskel.py Tools/Agent/piskel/spark/pulse/atlas.zip spark pulse
```

Expect two frames at 125 ms each and an 18×9 sheet. The script checks the two archive entries, PNG header dimensions, frame bounds and positive durations. It writes these two [planned files](../../Skills/plan-game/references/plan-contract.md#art-planmd) under both `project/arts/` and `project/packages/GameAsset/assets/`.

| Path relative to either directory | Contents |
| --- | --- |
| `2d/atlases/spark/pulse/sheet.png` | Uniform cells in export order |
| `2d/atlases/spark/pulse/sheet.json` | Frame rectangles, durations and the sibling image name |

Register `assets/2d/atlases/spark/pulse/` under `flutter.assets` in [GameAsset](../packages/GameAsset.md#2d-materials-and-map-assets). Follow the [engine2d example](../packages/engine2d.md#piskel-frame-animation). The atlas carries no gameplay pivot, event markers or loop policy. Keep these in Dart. Compare the packaged pair with the exports, then capture [gameplay checks](../../Skills/implement-game/references/acceptance.md#2d-asset-tests) from the current Web build. Retain the evidence required for [review](../../Skills/review-game/references/checklist.md#d-plugins-and-assets) before workspace cleanup.

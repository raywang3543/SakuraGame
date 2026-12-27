# Vegetation Studio procedural vegetation and scene workbench

`ThirdParty/VegetationStudio` is a Three.js workbench for building 3D game environments. Edit parametric vegetation, rocks, clay-style plants, procedural textures and assembled scenes. The web version runs independently. Electron adds a local MCP bridge and file export. [Project guide](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/README.md) · [Package definition](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/package.json)

## Features

| Workbench | Web path | Purpose |
| --- | --- | --- |
| Tree Studio | `/broadleaf.html`, also the main entry point | Start from tree, bamboo, vine, lotus, grass or flower presets. Adjust seed, branch skeleton, canopy, leaves, normals, materials and wind. Supports local edits and LOD. |
| Scene Studio | `/scene.html` | Place vegetation and rocks, compose against a reference image, sculpt terrain, brush grass and paint materials. Open built-in examples or use your own presets. |
| AI workbench | `/ai.html` | Import references to arrange multipart plants and edit component parameters, textures, poses and colors. |
| Rock Studio | `/rock.html` | Generate and adjust stylized rocks. Switch between painterly and cel-shaded materials, preview gray models or wireframes and export GLB. |
| Clay Studio | `/clay.html` | Edit clay-style assets with fused canopy volumes, branch skeletons, declarative geometry blueprints and QEM mesh simplification. |
| Sketch Studio | `/sketch.html` | Draw branch skeletons with 3D strokes, then add foliage and wind. |
| Legacy | `/legacy.html` | Use the legacy tree prototype. |

The node-based texture editor generates leaves, bark, flowers and other assets with color, normal, height and roughness channels. Save textures in the library for reuse. Depending on the workbench, export GLB, separate glTF or FBX files with textures, LOD bundles or transparent screenshots. [Textures and export](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/README.md) · [Clay workbench](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/clay.html) · [Sketch workbench](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/sketch.html)

## Startup

Use **Node.js 24.x**, pnpm 10.30.1 and a WebGL 2 browser. From the repository root, enter the tool directory and install locked dependencies. Builds remove temporary packages, including the first build of the headless texture evaluator (`scripts/texgraph-cli.mjs`). Run `pnpm run setup:runtime` after development or tests.

```bash
cd "ThirdParty/VegetationStudio"
pnpm install --frozen-lockfile
```

| Entry point | Run from the tool directory |
| --- | --- |
| Web development | `pnpm run dev` listens on `127.0.0.1:7005`. |
| Web preview | `bash start-service.sh web` reuses or rebuilds the pages and runs a local Node server with preset, texture and Blender APIs at `http://127.0.0.1:7006/`. |
| Electron desktop | `bash start-client.sh` reuses an existing web build or rebuilds missing or outdated pages. Use `pnpm run client` (legacy alias `pnpm run electron`) to build and launch, or `pnpm run electron:dev` for Vite hot reload. |
| Windows | Commands such as `start.cmd scene` open development pages directly. Run `pnpm run dist:win` for Windows x64 unpacked and portable builds. |

`start-service.sh web` uses port 7006 and development uses 7005. Both can run alongside the other tools on 7001–7004 and 7007–7008. [Web launcher](https://github.com/raywang3543/VegetationStudio/blob/b744691f9bf6e263f1128af5f4e3c9c10f440d6d/start-service.sh) · [Desktop launcher](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/start-client.sh) · [Windows launcher](https://github.com/raywang3543/VegetationStudio/blob/b744691f9bf6e263f1128af5f4e3c9c10f440d6d/start.cmd)

## Usage

1. **Single assets.** Open a category preset in Tree Studio. Inspect the branch skeleton or large canopy view, adjust branches, foliage and color, then check the finished silhouette from multiple angles. For new textures, open the node editor, save the result and apply it to the relevant slot.
2. **Reusable assets.** Save a preset or export JSON for future edits. Optimize to the desired LOD and export GLB for import into the target engine. Use split exports where available to edit textures and models separately.
3. **Environment assembly.** Open Scene Studio and place library assets. Adjust position, rotation and scale. Import a reference and paint ground and grass layers. Optionally include Three.js lighting JSON on export. Desktop writes it beside the GLB. Web offers a ZIP containing both.
4. **Send to Blender.** The bundled `blender/vegetation_studio_bridge.py` lets the workbench send the active asset to an available local Blender bridge. Choose `lookdev` for rendering or `raw` for an unmodified import. [Scene export and lighting](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/README.md#%E5%9C%A8-threejs-%E4%B8%AD%E5%8A%A0%E8%BD%BD%E5%9C%BA%E6%99%AF%E5%92%8C%E5%85%89%E7%85%A7) · [Blender bridge](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/blender/vegetation_studio_bridge.py)

### Terrain height editing

In local Scene Studio choose a grass tile, press **H** and drag to raise, lower, smooth or flatten. Adjust strength and radius in the inspector. Hold Shift to reverse elevation changes. Press **T** for material painting and **B** for grass. Grass follows the mesh and unlocked objects retain their vertical offset at the pivot. Check the bases of large objects on steep slopes. Scene JSON preserves the editable grid. See the [heightmap workflow](../../ThirdParty/VegetationStudio/README.md#sculpt-terrain-in-scene-studio) for grayscale PNG import and export.

For example, call `scene_grass_and_terrain` with `{"heightAction":"flatten","x":-2,"z":1,"heightOptions":{"target":1.25,"radius":2,"strength":1}}`. Use `heightAction: "sample"` at the same point to read the resulting height in metres. The target applies at full brush weight and the edge fades toward the surrounding ground.

The GLB includes the shaped surface. To sample it in [engine3d](../packages/engine3d.md#sample-vegetationstudio-terrain), export terrain JSON from the height panel without changing the scene, or set `includeTerrain: true` on the same MCP export. Preserve the GLB transform and pair both files after every edit.

## MCP integration and usage

### Connect an MCP client

MCP controls the active Electron workbench. Launch the desktop app, then choose **Desktop and MCP → Copy MCP configuration (mcp_config.json)** for local settings. From the tool directory run `pnpm run mcp` or its equivalent `node mcp/server.mjs`. Source builds write connection details to `.vegetation_studio_mcp.json` in the project root by default. For custom data directories or packaged apps use the path copied from the menu.

For clients supporting `mcpServers`, replace placeholders with actual absolute paths.

```json
{
  "mcpServers": {
    "vegetation-studio": {
      "command": "node",
      "args": [
        "/path/to/SakuraGame/ThirdParty/VegetationStudio/mcp/server.mjs",
        "--token-file",
        "/path/to/SakuraGame/ThirdParty/VegetationStudio/.vegetation_studio_mcp.json",
        "--no-autolaunch"
      ]
    }
  }
}
```

The `--no-autolaunch` option above connects only to a running desktop. Without it, the first call requiring the bridge can start Electron or an installed app. The source launcher prepares the frontend on demand. To avoid a cold-start timeout, prebuild with `pnpm run build`. The server can return `tools/list` definitions directly. For Streamable HTTP, start Electron and point the client at `mcpHttpUrl` from the connection file. Use its `token` to set `Authorization: Bearer <token>`. Always use the current file's address and credentials. [stdio bridge](https://github.com/raywang3543/VegetationStudio/blob/be2de2d784adc25720503ac1090dbb0310883111/mcp/server.mjs) · [Desktop configuration generator](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/electron/main.mjs) · [HTTP MCP entry point](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/electron/app-server.mjs)

### Tools and parameters

The local server exposes **31 tools** via `tools/list`. Prefer server-accessible absolute paths for exports and screenshots.

| Workbench | Tool | Key parameters and behavior |
| --- | --- | --- |
| General | `studio_status` | Pass `{}` to get the workbench, URL, window dimensions, data directory and available live statistics. |
| General | `studio_switch` | Required `workbench` and optional `query`. Choose `broadleaf`, `scene`, `ai`, `rock`, `clay`, `sketch` or `legacy`. |
| General | `studio_screenshot` | Optional `target: "canvas"` or `"window"` and `outputPath`. Without a path, save under `mcp-screenshots/` in the data directory. |
| General | `studio_eval` | Required `code`. Execute JavaScript in the current workbench and return a serializable result. |
| Tree | `tree_list_presets` | List built-in and saved presets. |
| Tree | `tree_load_preset` | Load a built-in `presetId` with optional deterministic `seed`. |
| Tree | `tree_get_spec` | Return current `TreeSpec`, geometry statistics, lighting, wind and texture state. |
| Tree | `tree_set_params` | Required `params`. Update fields by dotted path, e.g. `{"trunk.height": 6.5}`. |
| Tree | `tree_set_camera_lighting` | Set `cameraPreset` or coordinates, `lighting`, `view` and `wind`. |
| Tree | `tree_optimize_lod` | Adjust mesh LOD using `level` or `targetTriangles`. |
| Tree | `tree_export_glb` | Export tree GLB with optional path, merge mode, decorations, bark baking and wind UVs. |
| Texture | `texture_list` | Query saved procedural textures and built-in node templates. |
| Texture | `texture_apply` | Pass `savedId` or `templateId` to apply a matching texture to the current plant. |
| Texture | `texture_editor_open` | Use `open` and `slot` to open a slot's graph or close the editor. |
| Texture | `texture_graph_patch` | Inspect the graph or batch changes with `ops`. Use `saveName` to save and apply. |
| Scene | `scene_load_case` | Required `caseId` such as `birch-meadow`. Use `clear` to empty the scene. |
| Scene | `scene_inspect` | Inspect object IDs, transforms, terrain, grass, reference image and face counts. |
| Scene | `scene_add_item` | Required `presetId`. Optionally specify position, rotation, scale and vine host `hostItemId`. |
| Scene | `scene_update_item` | Required object `id`. Change transform or host, remove the object or send it to Tree Studio. |
| Scene | `scene_set_reference` | Set `imagePath` to a local image or URL, optionally adjust comparison mode and opacity, or pass `clear`. |
| Scene | `scene_grass_and_terrain` | Use `grassAction` for grass, `terrainAction` for materials and `heightAction` for raise, lower, smooth, flatten, reset or sample. Set `x`, `z` and `heightOptions` with radius (0.2–8 m), strength (0.01–1) and target (−8 to 8 m). |
| Scene | `scene_export_glb` | Write scene GLB. With `includeLighting: true` also write adjacent lighting JSON and return `lightingPath`. Set `includeTerrain: true` for the matching `terrainPath`. |
| Rock | `rock_control` | Accept `presetId`, `style`, `lighting`, `camera` and `params`. Return rock specification and statistics. |
| Clay | `clay_list_presets` | List built-in and custom presets, blueprint templates, primitives and parameter definitions. Use `includeParamSchema: false` for shorter output. |
| Clay | `clay_load_preset` | Load by `presetId`, `templateId` or `savedId` with optional seed, lighting, camera and view. |
| Clay | `clay_get_spec` | Read `ClayAssetSpec`, dimensions, mesh statistics, branches, volumes and blueprint nodes. |
| Clay | `clay_set_params` | Update dotted paths in `params` or set camera, lighting, view and edit mode. |
| Clay | `clay_edit_structure` | Pass `ops` to edit volumes, branches and blueprint nodes or provide a complete `blueprint`. |
| Clay | `clay_optimize_lod` | Use `level` or `targetTriangles` with optional seam protection and faceting style. |
| Clay | `clay_export_glb` | Save the current asset as GLB with optional path, merge mode and decorations. |
| Blender | `blender_send_asset` | Send the active asset to Blender with `format`, `renderMode`, `assetName`, `collection` and other settings. |

[MCP tool parameters and implementation](https://github.com/raywang3543/VegetationStudio/blob/deb3dd63db8162a18c5cc9f36a476a9b9750144b/mcp/tools.mjs)

### Example call

After connecting, get parameters with `tools/list`. Use this call to check the desktop connection and active workbench.

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "studio_status",
    "arguments": {}
  }
}
```

Inspect the current scene with `scene_inspect({})`. Switch workbenches using `studio_switch({"workbench": "scene"})`. Once ready, set `name` to `scene_export_glb` and pass `{"outputPath": "/path/to/scene.glb", "includeLighting": true}`. Read both actual file paths from the result.

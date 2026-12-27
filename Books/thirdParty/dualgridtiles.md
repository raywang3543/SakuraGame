# DualGridTiles dual-grid map editor

`ThirdParty/DualGridTiles` paints auto-tiling terrain from 4 × 4 PNG atlases, edits individual pixels, places scenery in layers and exports maps directly loadable by SakuraGame's engine2d. Browser, Electron and MCP versions process projects and images locally. SakuraGame includes version 1.0.0 as a Git submodule. [Project guide](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/README.md) · [Package definition](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/package.json)

## Features

- **Paint dual-grid terrain.** A W × H map has W × H display cells and (W+1) × (H+1) data points. Each cell sums binary corners weighted 1, 2, 4 and 8 for top left, top right, bottom left and bottom right, yielding tile IDs 0–15. Editing one corner updates up to four cells. Atlas artwork defines what 0 and 1 mean. In Red Sand Canyon they represent sand and red rock mesas. [Grid calculations](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/grid.js)
- **Manage brushes and atlases.** Each brush has its own atlas and data grid. Add, replace, reorder, hide or remove brushes. The lowest visible brush fills the base with tile 0. Higher brushes skip 0 and composite other tiles using PNG alpha. Editing a tile updates every cell using its ID in that brush. [Map and tile editing](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/editor.js)
- **Place scenery.** Import PNGs, place individual objects, scatter groups or populate by terrain. Move, scale, flip horizontally, duplicate or delete objects. Reorder, hide or lock decoration layers. Terrain changes preserve placed objects' positions. [Layers and objects](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/world.js) · [Built-in assets and automatic placement](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/art.js)
- **Save projects and deliver assets.** Editable project JSON embeds atlases and decoration images. Game packs store the manifest separately from PNGs for engine2d. Export a composite map, atlas, decorations or grid data separately as needed. [Package generation](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/game-package.js) · [engine2d integration](../packages/engine2d.md#dualgrid-maps)

## Startup

Open [index.html](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/index.html) directly in a browser with the adjacent `src/` directory intact. Local web serving requires only Node.js 24.x. Desktop and MCP require **Node.js 24.x** and pnpm 10.30.1. Run the first installation commands from the SakuraGame root. Run commands in the table from `ThirdParty/DualGridTiles`.

```bash
cd ThirdParty/DualGridTiles
pnpm install --frozen-lockfile
```

The checked-in codecs work offline. Only `pnpm run build:codecs` needs the temporary encoder packages. Run `pnpm run setup:runtime` after tests or to clean up an older full installation.

| Entry point | Command and access |
| --- | --- |
| Local web | Run `bash start-service.sh`, Windows `start-service.bat` or `pnpm start` and open [http://127.0.0.1:7011/](http://127.0.0.1:7011/). No dependencies are required. The script accepts one port argument and reports an error if occupied. |
| Electron desktop | Run `pnpm run client`, use `bash start-client.sh` on macOS or Linux, or double-click `start-client.bat` on Windows. The script installs dependencies if Electron is missing. The app loads local pages without a port. Relaunching activates the existing window. |
| MCP server | `node mcp/server.mjs` starts a local stdio server and waits for requests. The default runtime includes all MCP packages. |
| Automated checks | Run `pnpm test` for editor and MCP checks or `pnpm run mcp:test` for MCP alone. On a graphical desktop run `pnpm run client:test` to check Electron. |

[Web launcher](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/start-service.sh) · [Windows web launcher](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/start-service.bat) · [macOS and Linux desktop launcher](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/start-client.sh) · [Windows desktop launcher](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/start-client.bat) · [Desktop entry point](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/electron/main.cjs)

## Usage

1. The editor starts empty. Choose **Open** and select [Red Sand Canyon](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.json) for one terrain layer and two decoration layers, or [Pinewind Islands](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.json) to see paths over grass.
2. Choose **New** to set name, width, height and logical cell size. Click **Select PNG atlas** and try the [desert atlas](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.png). Arrange IDs 0–15 left to right, top to bottom in a 4 × 4 grid of square tiles 8–512 pixels across without margins or spacing. Each brush detects its own pixel size. Logical cell sizes range from 8 to 128, dimensions from 1 to 128 cells per axis and each logical side is capped at 4096. Leave size blank to use the first atlas's tile size, reduced automatically to fit limits.
3. In **Map editor**, select a brush. Press G to paint 1 or W to erase to 0. Press I to pick a tile and toggle its corners in the inspector to see neighboring changes. Choose **Terrain brushes → Add** for a layer or **Tile atlas → Replace** to change images while retaining layout. Edit individual pixels in **Tile painting**. Choose nearest or linear filtering. At logical size 48, mix a 96 × 96 atlas at 0.5× with a 768 × 768 atlas at 4×. Zooming the canvas displays visible tile textures directly.
4. In **Scene decorations**, select an asset and click to place or press S to scatter. Press V to select and drag. Nudge with arrow keys. Each decoration PNG defines one asset, up to 512 pixels per side and 5 MiB per file. Terrain atlases allow 20 MiB each and 33,554,432 pixels combined.
5. Choose **Save** to keep editable project JSON. Browsers download the file. Desktop opens a system save dialog. For game use choose **Export → Game asset folder**. Exporting leaves the unsaved-project asterisk in place.

| Save or export | MCP `format` | Contents and purpose |
| --- | --- | --- |
| Project JSON | `project` | `DualGridTiles` v2 includes all brushes, grids, embedded PNGs, layers and objects. Read v1 projects and resave as v2. |
| Game asset folder | `folder` | Set `outputPath` to a new or empty directory. Write the manifest, atlases, decorations and two baked masks directly. |
| Game asset ZIP | `package` | Root `map.json` uses `DualGridMap` v1 and references atlases in `tilesets/` and images in `decorations/`. Preserve original resolution, filtering and hidden layers. Omit editing locks and brush diameter. Generate two masks in `lighting/`. |
| Ambient occlusion or static shadow PNG | `ao`, `shadow` | Export either mask with the same settings as the game pack. |
| Map PNG | `map` | Composite visible terrain and decorations at logical pixel dimensions without guides, selection boxes or view scaling. |
| Decoration JSON | `decor` | `DualGridDecorations` v1 includes decoration assets, layers, visibility and transforms. Excludes terrain. |
| Current atlas PNG | `atlas` | All 16 tiles of the active terrain brush with alpha. |
| Current tile IDs CSV | `tiles` | Active brush IDs 0–15 in W columns and H rows without headers. |
| Current data grid CSV | `data` | Active brush corner values 0 or 1 in W+1 columns and H+1 rows without headers. |

### Export a game asset folder

Choose Export → Game asset folder and create or select an empty directory. Use a browser with directory write access, such as Chrome or Edge on the local server. Alternatively use desktop or MCP `export_map` with `format` set to `folder` and `outputPath` set to the destination. Export preserves existing files and requests another location for a nonempty directory.

A map directory contains `map.json`, `tilesets/`, `lighting/` and optional `decorations/`. Read relative paths from `brushes[].atlas`, `assets[].png`, `lighting.ao` and `lighting.shadow` in the manifest. The field name `assets[].png` stays unchanged for both `.png` and `.webp` files. Register the manifest and each image subdirectory separately in Flutter. Replace the whole directory on reexport to avoid stale file extensions.

For folder and ZIP exports, compare each original PNG locally with optimized PNG and lossless WebP candidates. Use a smaller candidate only when decoded size and RGBA match exactly, including color in fully transparent pixels. Keep original PNGs for high bit depths, custom color profiles or orientation metadata. Store maps separately. Save project JSON separately for future editing. Embedded PNGs remain unchanged. Individual atlas and lighting exports still use PNG.

### Bake lighting

In Map editor → Bake lighting, set shadow direction, length multiplier, both strengths, output size and inset. Preview both masks separately. Folder and ZIP exports rebake two transparent black masks from the current project. Higher alpha means stronger occlusion. Packaging requires no preview, project save or separate PNG export.

- `lighting.ao` points to ambient occlusion (AO). The baker samples corner heights and estimates contact occlusion from prop alpha silhouettes to darken depressions and object bases.
- `lighting.shadow` points to directional terrain and prop shadows. Measure clockwise from 0° pointing right, with 90° down. Direction changes leave AO unchanged.
- Only visible `depth` and `foreground` layers contribute props when decorations are enabled. Use `ground` for paper grain, ripples and other surface marks. Legacy untyped layers default to ground. A flat map with only ground decorations produces two transparent masks.
- Project JSON saves only `lighting` parameters. Exported `map.json` also records relative paths in `lighting.ao` and `lighting.shadow`. Both `width` and `height` range from 1 to 4096 pixels and default to logical map dimensions. `inset` trims equal logical pixels from each side, default 0. Align masks to the trimmed surface before compositing dynamic lights. Runtime movement leaves baked masks unchanged.
- MCP `create_project` accepts `lighting`. Use `apply_operations` with the `lighting` operation to update settings, then `export_map` with `folder` or `package`. Ranges are 0–360 for `angle`, 0–4 for `length` and 0–1 for `aoStrength` and `shadowStrength`. The UI displays strength as percentages. The operation below fits Reed Marsh, which has an extra half of a 48-unit cell on every side.

```json
{"type":"lighting","width":2070,"height":2050,"inset":24,"angle":33,"length":0.83,"aoStrength":0.25,"shadowStrength":0.26}
```

### Load in game

For SakuraGame, copy [desert.zip](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip) into the Flutter app's `assets/maps/`. In `pubspec.yaml` add `assets/maps/desert.zip` under `flutter.assets`. Import `package:kinetic_engine_2d/dual_grid.dart` and load the map in `onLoad()`. Try [islands.zip](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.zip) for multiple terrain layers. [Asset loader](../../Templates/project/packages/engine2d/lib/src/dual_grid/asset.dart) · [Map component](../../Templates/project/packages/engine2d/lib/src/dual_grid/component.dart)

```dart
final asset = await DualGridAsset.load('assets/maps/desert.zip');
final map = DualGridComponent(asset: asset, priority: -100);
world.add(map);
camera.viewfinder
  ..position = map.size / 2
  ..visibleGameSize = map.size.clone();
```

Keep the `asset` reference and call `asset.dispose()` once after removing all sharing components. Use `map.setTerrain(5, 8, 1)` to change a corner at runtime and `map.getTileId(5, 8)` to inspect the tile ID. Edits affect only the current component.

### Elevation and dynamic occlusion

Choose Height brush in Map editor. Enter an integer from −128 to 128. Paint with the left button and reset to zero with the right. Positive values raise contact points and negative values lower them. Heights are stored separately from brushes. Zoom in to inspect corner values.

In Scene decorations, choose the current layer's drawing mode. Use ground for roads and fallen leaves and dynamic sorting for trees, walls and rocks. Dynamic layers share vertical sorting across the map. Foreground draws after characters. Press V to select dynamic or foreground objects and adjust the contact point, occluding opacity and occlusion bounds. Align the contact line with roots or wall bases and exclude transparent margins from the rectangle. The canvas and flat PNG show original coordinates and prop order. The game renders elevation, character traversal and outlines.

| Project, ZIP manifest and MCP field | Convention |
| --- | --- |
| `elevation` | Optional (H+1) × (W+1) corner heights in map pixels, default zero. The matching `apply_operations` operation takes `x, y, value` and optional `x2, y2` for an inclusive rectangle. |
| `plane` | `addLayer` and `layer` accept `ground`, `depth` and `foreground`. Legacy projects default to `ground`. |
| `foot` | `place` and `updateItem` specify a contact ratio down from the image top, default 1. Sort by image center Y plus `(foot - 0.5) × source height × scale`. |
| `occlusion` | Normalized left, top, right and bottom bounds in the original image, default `[0,0,1,1]`. Horizontal flips mirror the bounds. |
| `fade` | Minimum opacity when obscuring a character eligible for a reveal cue, default 0.45. The UI shows percentages. Files and APIs use 0–1. |


## MCP integration and usage

### Connect an MCP client

After installation have the client run `node mcp/server.mjs` over stdio. The editor can stay closed. For clients supporting `mcpServers`, substitute the script's absolute path below. If Node.js cannot be found, set `command` to its absolute executable path.

```json
{
  "mcpServers": {
    "dualgridtiles": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/DualGridTiles/mcp/server.mjs"]
    }
  }
}
```

[Client configuration template](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/mcp.json) · [stdio server](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/server.mjs)

### Tools and parameters

Choose one project source below, either local JSON `path`, JSON text `project` or a built-in `example`. For `example` choose `desert` or `islands`. Projects are limited to 96 MiB. Prefer absolute input and output paths accessible to the server process.

| Tool | Key parameters | Behavior |
| --- | --- | --- |
| `get_example` | Optional `id`. | Omit to list examples or specify `desert` or `islands` for complete project text and a summary. |
| `validate_project` | Required project source. | Check structure, corners, atlas dimensions, decoration images and object references. Return `valid: true` and a summary on success. |
| `project_info` | Required project source. Optional `grid`, `layer`, `offset` and `limit`. | Return dimensions, brushes, assets and layers. Use `grid` for brush corners and tile IDs or `layer` for paginated decoration objects, default 100 and maximum 500 per page. |
| `create_project` | Required `name`, `width`, `height` and `atlasPath`. Optional `size`, `filter`, `brushName`, `includeBuiltins`, `operations` and `outputPath`. | Create from a local PNG atlas with built-in decorations by default. Apply painting operations during creation if needed. |
| `list_operations` | `{}` | List editing operations, fields, required values, coordinate rules and output formats. |
| `apply_operations` | Required project source and `operations`. Optional `outputPath`. | Execute 1–4096 ordered edits to terrain, brushes, decoration assets, layers and objects. Return the updated project or path. |
| `preview_map` | Required project source. Optional `maxSide`. | Return a PNG preview of visible terrain and decorations with dimensions. Longest side defaults to 1024 pixels, adjustable from 32 to 2048. |
| `export_map` | Required project source and `format`. Optional `brush` and `outputPath`. | Generate the outputs listed above. `atlas`, `tiles` and `data` use the specified brush, default index 0. |
| `create_editor_link` | Required project source. Optional `target`. | Create a local editing link containing the entire project. Defaults to `desktop`. Choose `browser` for a local web link. |

- `size` sets logical cell size. `brushes[].tilePixels` records actual tile pixel size. `create_project`, `addBrush`, `replaceAtlas` and `brush` support `filter` with values `nearest` or `linear`. Replacing atlases preserves coordinates and data grids.
- Brushes and decoration layers have independent zero-based indices from bottom to top. `point`, `line`, `rectangle` and `fill` take corner coordinates including right boundary W and bottom boundary H. `tile` uses cell coordinates up to (W−1, H−1).
- Decoration `x` and `y` locate image centers in unscaled map pixels from the upper left. `scale` multiplies original size and `flip` flips horizontally. Unlock layers before editing their objects.
- **Each call runs independently.** With `outputPath`, create only new files and fail on name collisions. Without it, creation, editing and export tools return up to 1 MiB directly. Read project text from `project`, CSV and decoration JSON from `text` and PNG or ZIP from `base64`.

[MCP tool registration](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/index.mjs) · [Project processing and export](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/mcp/core.mjs) · [Editor link parser](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/src/editor.js)

### Example calls

After initialization inspect tools with `tools/list`. The example paints a red rock mesa in Red Sand Canyon and places a cactus on the desert scenery layer. Replace `/path/to/` in both examples with a local directory and ensure output files do not already exist.

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "apply_operations",
    "arguments": {
      "example": "desert",
      "operations": [
        {"type": "rectangle", "brush": 0, "x": 5, "y": 3, "x2": 9, "y2": 6, "value": 1},
        {"type": "place", "layer": 1, "assetId": "saguaro", "x": 140, "y": 90}
      ],
      "outputPath": "/path/to/canyon.json"
    }
  }
}
```

Pass the returned `path` to `validate_project` for validation and `preview_map` for a composite preview. For manual editing, supply the same `path` to `create_editor_link`, copy the entire link and choose **File → Open map link from clipboard** on desktop. Anyone with this link can read the entire project including images. For larger projects use **Open** to load JSON directly.

This example exports the edited project as an engine2d map directory. After manual changes save the project first and point `path` at the latest file.

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "export_map",
    "arguments": {
      "path": "/path/to/canyon.json",
      "format": "folder",
      "outputPath": "/path/to/canyon"
    }
  }
}
```

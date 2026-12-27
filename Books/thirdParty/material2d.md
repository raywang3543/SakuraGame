# Material2D texture generator

`ThirdParty/Material2D` generates height, normal and specular maps from a single image and exports packed textures for SakuraGame's engine2d lighting layer. Web, Electron, CLI and MCP share the generation algorithm. SakuraGame includes version 1.0.0 as a Git submodule. [Project guide](https://github.com/raywang3543/Material2D/blob/795267518c2f3133c347059116282ed98ac7d884/README.md) · [Package definition](https://github.com/raywang3543/Material2D/blob/795267518c2f3133c347059116282ed98ac7d884/package.json)

## Features

- **Generate material maps.** Estimate height from luminance, derive normals from neighboring height differences and threshold luminance for specular intensity. Adjust smoothing radius, bump strength, detail retention and reflectivity. Prefer evenly lit base images because painted highlights and shadows affect calculations. [Algorithm and presets](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/maps.js)
- **Inspect lighting live.** Drag the light or orbit automatically to check bump direction and highlight coverage. A Web Worker generates maps. Moving the light updates only lighting. Preview prefers WebGL 2 and also supports Canvas 2D. Large previews downscale and exports regenerate at original size. [Map computation and export](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/worker.js) · [Lighting calculations](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/light.js)
- **Reuse settings.** Save a PNG or export four maps and parameter JSON together as ZIP. Drop JSON into the editor or pass it to the CLI for another image. Light position, height and color affect only preview. [Editor controls](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/main.js) · [CLI implementation](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/cli.js)

## Startup

Running from source requires **Node.js 24.x** and pnpm 10.30.1. The web and desktop launchers reuse `dist/`. Builds and desktop packaging release temporary dependencies when finished. Run `pnpm run setup:runtime` after development or tests. Run these first-time commands from the SakuraGame root and the table commands in `ThirdParty/Material2D`.

```bash
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
```

| Entry point | Command and access |
| --- | --- |
| Local web | Run `bash start-service.sh`, Windows `start-service.bat` or `pnpm start` to install dependencies and build as needed. Default URL is [http://127.0.0.1:7010/](http://127.0.0.1:7010/). The script accepts a port and reports an error if occupied. |
| Electron desktop | Run `pnpm run client`, `bash start-client.sh` on macOS or Linux, or `start-client.bat` on Windows. The launcher builds pages as needed and loads them locally without a web server. |
| Desktop development and packaging | Run `pnpm run dev` on fixed address `127.0.0.1:7009`, then `pnpm run client:dev` in another terminal. Use `pnpm run client:pack` to generate a standalone editor under `release/` for the current platform. Run CLI and MCP from source. |
| CLI and MCP | `node cli.js --help` lists options. `node mcp/server.mjs` starts the stdio server and waits for client requests on standard input. |

[Web launcher](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/start-service.sh) · [Windows web launcher](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/start-service.bat) · [macOS and Linux desktop launcher](https://github.com/raywang3543/Material2D/blob/795267518c2f3133c347059116282ed98ac7d884/start-client.sh) · [Windows desktop launcher](https://github.com/raywang3543/Material2D/blob/795267518c2f3133c347059116282ed98ac7d884/start-client.bat) · [Desktop entry point](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/electron/main.cjs) · [Packaging script](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/electron/package.mjs)

## Usage

1. Use the built-in Firefly Courtyard [base image](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/public/court.webp), choose **Open image**, or drag or paste an image. Maximum dimensions are 8192 pixels per side and 16,777,216 pixels overall.
2. Under **Material parameters**, choose general, rough stone, polished metal or fine fabric. Inspect height and normals with the bottom thumbnails. Enable **Invert height** if bright areas should recede. For seamless textures enable **Tile edges** to sample across opposite edges.
3. Return to **Lighting preview** and drag the light or click **Auto orbit**. Under **Lighting settings**, adjust height, radius and highlight sharpness. Use **Compare** to check the original against the lit result. Raise the material luminance threshold if reflections cover too much.
4. Choose **Export maps → engine2d packed texture** for a single PNG. Select **All maps and parameters** for a ZIP with settings. All PNGs use original-size 8-bit RGBA with source alpha preserved.

| File suffix | Contents and purpose |
| --- | --- |
| `_height.png` | Grayscale height, black at the bottom and white at the top. |
| `_normal.png` | RGB stores normal XYZ. X points right, Y down and Z toward the viewer by default. Enable **Flip green channel** for Y up. |
| `_specular.png` | Grayscale specular mask. Brighter pixels reflect more. |
| `_engine2d.png` | RG stores normal XY and B stores specular intensity. The shader reconstructs positive Z. Always uses Y down. |
| `_material.json` | Generation parameters. Restore with **Load material parameters JSON**. |

For SakuraGame, register the original and `_engine2d.png` as Flutter assets. Draw the scene with the original. Decode the packed map as `ui.Image` and add `NormalSurface` directly to `LightingComponent`. Here `map` is the packed map and `worldRect` the base image's world rectangle. Set lights and ambient color separately in the scene. [NormalSurface API](../../Templates/project/packages/engine2d/lib/src/lighting/normal_surface.dart) · [Firefly Courtyard lighting example](../../Templates/style/catalog/briefs/apidemo/lib/lighting2D/court.dart)

```dart
lights.add(
  NormalSurface(
    image: map,
    bounds: worldRect,
    encoding: NormalEncoding.rgSpecular,
  ),
);
```

These CLI commands generate four maps and JSON with the stone preset, then regenerate them from those parameters. Without `--out`, files go in `<image-name>-maps/` beside the source. **The CLI overwrites existing output files with matching names.**

```bash
cd ThirdParty/Material2D
node cli.js public/court.webp --preset stone --out ./out
node cli.js public/court.webp --config ./out/court_material.json --out ./out-copy
```

## MCP integration and usage

### Connect an MCP client

After installation the client runs `node mcp/server.mjs` over stdio. Local Node.js handles generation, preview and export without web or desktop launch. For clients supporting `mcpServers`, substitute the absolute script path. If necessary set `command` to the Node.js executable's absolute path.

```json
{
  "mcpServers": {
    "material2d": {
      "command": "node",
      "args": ["/path/to/SakuraGame/ThirdParty/Material2D/mcp/server.mjs"]
    }
  }
}
```

[Client configuration template](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/mcp.json) · [stdio server](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/server.mjs)

### Tools and parameters

Choose one image source, either a local `path`, raw `base64` or the built-in `"example": "court"`. MCP supports PNG, JPEG, WebP and AVIF up to 32 MiB. Prefer server-accessible absolute input and output paths.

| Tool | Key parameters | Behavior |
| --- | --- | --- |
| `list_material_options` | `{}` | Return material presets, map types, channel conventions and ranges and defaults for material and lighting parameters. |
| `image_info` | Required image source. | Return format, byte count, alpha and orientation-corrected dimensions. |
| `preview_material` | Required image source. Optional `preset`, `params`, `light`, `view` and `maxEdge`. | Return PNG preview and parameters. Defaults to `lit` or specify an individual map. Longest side defaults to 640 pixels, adjustable from 32 to 1024. |
| `generate_maps` | Required image source. Optional `preset`, `params` and `maps`. | Return full-size PNGs and parameter JSON in Base64, up to 4 MiB combined before encoding. Use `export_maps` for larger results. |
| `export_maps` | Same as `generate_maps` plus required `outputDir`. | Write selected PNGs and parameter JSON locally and return absolute paths. Refuse to overwrite existing outputs. |
| `create_editor_link` | Optional image source, `preset`, `params`, `light` and `baseUrl`. | Return an editable local web or desktop link. Omit the source to keep the current image or choose `court` for the built-in example. |

- `preset` accepts `general`, `stone`, `metal` and `fabric`, defaulting to `general`. Supply only overrides in `params`.
- `maps` is an array of map types. Omit for `height`, `normal`, `specular` and `engine2d`. Every selection includes parameter JSON.
- `light.x` and `light.y` range from 0 to 1 from the upper left. `light.height` and `light.radius` are percentages of the longer image dimension.

[MCP tool registration](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/index.js) · [Image processing and export](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/mcp/core.js) · [Material link parser](https://github.com/raywang3543/Material2D/blob/9a7b57d4b8d0ad72f5a4df1e545558e4e394f724/src/share.js)

### Example call

After initializing, inspect definitions with `tools/list`. Preview Firefly Courtyard using rough stone with bump strength 5.5 and light height 27% of the longer side.

```json
{
  "jsonrpc": "2.0",
  "id": 2,
  "method": "tools/call",
  "params": {
    "name": "preview_material",
    "arguments": {
      "example": "court",
      "preset": "stone",
      "params": {"strength": 5.5},
      "light": {"x": 0.34, "y": 0.58, "height": 27, "color": "#ffda9c"}
    }
  }
}
```

To continue editing, change the tool name to `create_editor_link` and keep the arguments. Links default to `http://127.0.0.1:7010/`. For another port set `baseUrl` to the actual address. On desktop, in `arguments` add `"baseUrl": "material2d://app/"`, copy the full link and choose **File → Open material link from clipboard**. Images supplied via `path` or `base64` are embedded and readable by anyone with the link. For images over 1 MiB open the original in the editor first and generate a parameters-only link.

For game use call `export_maps` and replace the output directory below with a local path. Each call runs independently. After manual changes pass the exported `_material.json` contents as `params`. Omit `light` on export since lighting affects only preview.

```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "method": "tools/call",
  "params": {
    "name": "export_maps",
    "arguments": {
      "example": "court",
      "preset": "stone",
      "params": {"strength": 5.5},
      "maps": ["engine2d"],
      "outputDir": "/path/to/court-maps"
    }
  }
}
```

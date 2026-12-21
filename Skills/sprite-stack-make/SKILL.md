---
name: sprite-stack-make
description: Convert aligned top-down PNGs and grayscale heightmaps into Flame-ready sprite stacks. Supports batch export, normals, shadows, and offline 360° rotation previews. Use for slicing sprites, rebaking existing assets, or integrating with kinetic_engine_2d.
---

# Create sprite stacks

## Inputs

- Inspect the source and heightmap for viewpoint, orientation, size, and alpha. Each coordinate represents one vertical pixel column. The source supplies the entire column's base color and opacity. Transparent areas are empty. Prefer a top-down view with clean transparency boundaries.
- Use a static grayscale PNG matching the source dimensions. Black maps to layer 0 and retains a base pixel. White maps to the highest layer. Supported formats include 8-bit grayscale, 16-bit grayscale, and RGB with equal channels. Only source alpha is used.
- An optional bottom heightmap sets the start layer for each column, useful for undercarriages, bridge openings, or eaves. The bottom must never exceed the top in occupied areas. Each coordinate can represent only one continuous interval. For multiple intervals, make separate parts with a shared canvas and pivot.
- With only a color image, obtain or create an aligned heightmap first. Disclose inferred details. Never equate brightness directly with height.

## Export

Conversion and preview require only Python. Run from the repository root with Python 3.12 and the [listed dependencies](requirements.txt). The example isolates dependencies with uv. You can also use an interpreter with the dependencies installed. Substitute the actual paths. Place game intermediates in `Tools/Agent/` and final files in the requested location or follow the [asset conventions](../implement-game/references/assets.md#asset-directories).

```sh
S=Skills/sprite-stack-make
uv run --no-project --with-requirements "$S/requirements.txt" python "$S/scripts/sprite_stack.py" \
  --source source.png --heightmap heightmap.png --normal --shadow --preview \
  --output Tools/Agent/sprite-stack/output
```

The minimum arguments are `--source`, `--heightmap`, and `--output`. Add `--bottom bottom.png` for a bottom heightmap. For batches, replace individual input options with `--batch <input-root>`. Put `source.png`, `heightmap.png`, and optionally `bottom.png` in each subdirectory. Output is grouped by subdirectory name. Keep inputs and outputs separate. Use `--force` only to rebuild an export directory confirmed safe to replace. It also removes optional outputs disabled on this run.

| Options | Usage |
| --- | --- |
| `--layers`, `--columns` | Default to 32 layers and the ceiling of the square root of the layer count for columns. Both accept 1–256. |
| `--layer-spacing`, `--pivot X Y` | Layer spacing defaults to 1. Measure the pivot from the source's top left. It defaults to the canvas center. |
| `--trim`, `--padding` | Crop uniformly by source alpha and adjust the pivot. Default to one transparent pixel on every edge of each frame. |
| `--shading`, `--ao`, `--outline` | Bake side shading, contact shadows from taller neighbors, and a dark inner outline respectively. Disable static shading for fully dynamic lighting. |
| `--normal`, `--shadow`, `--preview` | Export a matching RGB normal atlas, ground silhouette shadow, and looping WebP. |
| `--config` | Supply a JSON file such as `{"layers":24,"columns":4,"preview":true}`. Keys match long options, with `layerSpacing` and `pivot: [x, y]`. CLI flags override configuration. Use switches like `--no-preview` to disable features. |

## Verify and deliver

1. Check `stack.json`, `stack.png`, and optional PNGs referenced by the manifest. Slices run left to right, then top to bottom, lowest first. Atlas width and height equal column and row counts times the corresponding frame dimensions including padding on both sides. Limit each side to 8192 pixels and the total to 33554432 pixels.
2. Inspect front, side, and rear views in the rotation preview. Check pivot, underside clearance, gaps between layers, and color. The offline WebP uses a fixed elevation without the real-time normal shader.
3. For Flame integration or verification, see the [engine2d guide](../../Books/packages/engine2d.md#sprite-stacking) and [apidemo pixel car](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/main.dart). For user assets, test the actual export directory and sync Flutter asset declarations. Check rotation, pitch, zoom, normal toggling, layer separation, and console output. Preserve existing example assets.
4. Runtime delivery requires only the manifest and referenced images. The exporter also retains input copies for rebuilding. Include previews, configuration, and commands as needed. Report actual coverage and structures the heightmap cannot represent.

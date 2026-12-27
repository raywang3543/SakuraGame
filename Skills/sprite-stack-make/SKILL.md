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

## First use

Set `S` to the absolute directory containing this `SKILL.md`. Run `python3.12 -B "$S/scripts/setup_env.py"` on first use or after [requirements.txt](requirements.txt) changes. [Setup](scripts/setup_env.py) creates or reuses this skill's `scripts/.venv` and installs dependencies there.

For normal commands set `P="$S/scripts/.venv/bin/python"` and run `"$P"` directly. Skip activation, environment checks and installation. In PowerShell use `py -3.12 -B "$S\scripts\setup_env.py"` for setup and `& "$S\scripts\.venv\Scripts\python.exe"` for normal commands.

If the interpreter is missing or a dependency fails to import, report the error and suggest rerunning setup. If the environment is broken, move it aside first. When copying the skill, omit `scripts/.venv` and run setup at the destination.

## Export

Set `W` to this task's temporary directory under the host repository's shared rules. Run from the repository root. Substitute the actual paths. Keep game intermediates in `W` and final files in the requested location or follow the [asset conventions](../implement-game/references/assets.md#asset-directories).

```sh
P="$S/scripts/.venv/bin/python"
"$P" -B "$S/scripts/sprite_stack.py" \
  --source source.png --heightmap heightmap.png --normal --shadow --preview \
  --output "$W/output"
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
3. For Flame integration or verification, resolve repository guides and examples from the selected project root. See the [engine2d guide](../../Books/packages/engine2d.md#sprite-stacking) and [apidemo pixel car](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/main.dart). For user assets, test the actual export directory and sync Flutter asset declarations. Check rotation, pitch, zoom, normal toggling, layer separation, and console output. Preserve existing example assets.
4. Runtime delivery requires only the manifest and referenced images. The exporter also retains input copies for rebuilding. Include previews, configuration, and commands as needed. Report actual coverage and structures the heightmap cannot represent.

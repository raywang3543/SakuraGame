---
name: svg-make
description: Plan illustration style and composition, create or refine editable SVG illustrations and icons, or faithfully convert bitmaps, logos, and line art. Use for art direction, scene.json planning, reference-based creation, vectorization, render checks, and visual fixes. Check scripts/.venv automatically on invocation and create it and install missing dependencies as needed.
---

# Create SVG illustrations

## Initialize the environment on invocation

Each time, set `SKILL_DIR` to the absolute directory containing this file and run the command below. The script uses Python 3.10+ to create or reuse `scripts/.venv` under the skill directory. It installs [requirements.txt](requirements.txt) with that environment's pip. No manual activation is needed.

```bash
PYTHON="$(sh "$SKILL_DIR/scripts/ensure_env.sh")" || exit 1
```

On Windows PowerShell, use the batch entry point in the same directory. Invoke the interpreter with `& $PYTHON` afterward.

```powershell
$PYTHON = & "$SKILL_DIR\scripts\ensure_env.bat"
if ($LASTEXITCODE -ne 0) { throw "SVG environment initialization failed" }
```

Use the returned interpreter path for subsequent commands. Repeat initialization after switching terminal sessions. If it fails, explain why and continue work independent of the scripts. See [tooling](references/tooling.md) for system dependencies such as native Cairo.

## Choose a workflow by deliverable

Resolve project paths from the selected project root. Follow the host repository’s temporary workspace rules for SVG sources, scene mappings, scripts and previews. For SakuraGame assets, use the registered `svg-make/<asset-name>/` subdirectory there. Follow the [asset directory conventions](../implement-game/references/assets.md#asset-directories). Copy only final exports approved for game use to `project/arts/`.

| User goal | Starting point | When to stop |
| --- | --- | --- |
| Explore style, plan composition, or break down parts | See Planning below | For options alone, give options. For a proposal, deliver the direction or validated plan and stop before drawing. |
| Create from text or take inspiration from an image | Inspect references and reuse an approved plan, or plan first if missing | Finish drawing and review. |
| Convert, trace, or vectorize an image | Read [source conversion](references/conversion.md), open the source, and let it guide the work | Compare with the source and disclose fidelity limits. |
| Edit, repair, or simplify an SVG | Read the source, validate and render a baseline where possible, and identify affected IDs | Change only targeted parts and verify the rest. |

Determine whether a reference is stylistic inspiration or a fidelity target. Ask only when context cannot resolve a difference that affects delivery. Edit SVG input directly at source level. Preserve originals and approved versions. Save candidate SVGs, scenes, and previews separately. For inspection-only requests, report findings.

## Planning

Establish the subject, purpose, display size, proportions, background, required text, and brand features. For style exploration or feasibility, read [art direction](references/art-direction.md) and consider mood, technique, and material separately. Follow the existing icon system and target renderer. State assumptions affecting the result. Built-in tools support gradients and opacity but lack filters such as blur. Explain tradeoffs before approximating important effects.

For a new composition or handoff, write a concise `scene.json` following the [scene model](references/scene-model.md). Start new v2 scenes with `phase: "plan"`. Record intent, canvas, `art_direction.description`, stable part IDs, and roles. Describe overlaps and connections in words. Defer `tag`, `parent`, and path coordinates. Validate the plan with the command below. Simple conversions and local edits may omit the scene file. Existing v1 mappings remain usable.

## Draw and edit

Follow the [authoring guide](references/svg-authoring.md) to create a standalone SVG with the SVG namespace and a finite `viewBox` of positive width and height. Organize semantic groups in paint order. Prefer basic shapes and concise Bézier paths. Preserve negative space, holes, and intentional asymmetry. Use explicit presentation attributes, local resource references, a meaningful `title`, and a `desc` where useful. Never pass off embedded or linked bitmaps or per-pixel rectangles as vector art.

For a v2 scene, fill in each tag and direct parent from the finished SVG, sort in paint order, and set `phase: "bound"`. Keep the scene, IDs, and references synchronized during edits. Never revert a bound scene to planning.

## Validate and review visually

Run applicable commands in the artwork directory. Add `--scene scene.json` to SVG validation for a bound scene.

```bash
# Check scene structure only
"$PYTHON" "$SKILL_DIR/scripts/validate_scene.py" scene.json
"$PYTHON" "$SKILL_DIR/scripts/validate_svg.py" art.svg
"$PYTHON" "$SKILL_DIR/scripts/render_svg.py" art.svg --output preview.png --width 1024
```

Fix validation errors first. Preserve unsupported features in user files, disclose limitations, and use a suitable existing renderer when safe. Open the preview and follow the [visual review guide](references/visual-review.md) at full and actual display sizes. Render small icons separately at target width and check transparency on light and dark backgrounds. Resolve missing parts, silhouette, proportions, and occlusion before details. Compare against the original or best version, noting affected IDs and visible differences. Validate, render, and inspect after every targeted revision.

There is no fixed iteration cap. When improvements stall, preserve the best version, reassess shape, layering, and rendering, then change approach or redraw affected parts. Compare again at the same size. Deliver when the target is met. For genuine blockers, report attempts, remaining differences, and prerequisites. Never mark substandard work as passed.

- For simplification or optimization, read [advanced refinement](references/advanced-refinement.md). Measure complexity before cleanup. XML normalization leaves geometry unchanged. Render again after cleanup. Pixel comparisons at identical sizes with the same backend only help diagnose regressions.
- Consult [image guidance](references/image-guidance.md) only when a specific silhouette or material problem needs extra references. For partial reconstruction from a selected image, preserve a baseline under the [candidate handoff rules](references/vector-handoff.md). Edit directly by default. Do not automatically generate images, upload assets, or install extra imaging tools.

Deliver the final SVG and available preview. Include the scene file for multipart works. Summarize checks, approximations, and unverified items. If you did not open the render, say so and leave visual review incomplete.

---
name: create-game
description: Create or rebuild project/game from the Templates/project/game template in the workspace.
---

# Create a game project

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

First check `project/` under the [workspace protection rules](../../AGENTS.md#scope-and-workspace-protection). If anything needs preserving, explain what replacement affects and wait for the user to decide how to handle it. Once replacement is safe, run this command from the repository root.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/create_game.py" --workspace "$PROJECT_ROOT"
```

The script deletes the existing `project/`, creates a new one, and copies the entire `Templates/project/game/` directory to `project/game/`.

On success, [consult the effect demos](../plan-game/references/art-references.md#consult-effect-demos) and pass the references to [plan-game](../plan-game/SKILL.md) for planning. End the shared questionnaire with [question 10, total development time](../plan-game/references/intake.md#total-development-time). Use its answer for planning, implementation, fixes and independent review.

If the script fails, report the specific error.

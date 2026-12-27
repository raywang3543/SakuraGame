---
name: create-game
description: Create or rebuild project/game from the Templates/project/game template in the workspace.
---

# Create a game project

First check `project/` under the [workspace protection rules](../../AGENTS.md#scope-and-workspace-protection). If anything needs preserving, explain what replacement affects and wait for the user to decide how to handle it. Once replacement is safe, run this command from the repository root.

```sh
python3 Skills/create-game/scripts/create_game.py
```

The script deletes the existing `project/`, creates a new one, and copies the entire `Templates/project/game/` directory to `project/game/`.

On success, [consult the effect demos](../plan-game/references/art-references.md#consult-effect-demos) and pass the references to [plan-game](../plan-game/SKILL.md) for planning. End the shared questionnaire with [question 10, total development time](../plan-game/references/intake.md#total-development-time). Use its answer for planning, implementation, fixes and independent review.

If the script fails, report the specific error.

# Plugin integration

## Check the list

Check the [mandatory plugins](../../plan-game/references/plugins.md#mandatory-plugins) first. The copy script handles only parseable directories and cannot verify mandatory coverage. Return omissions to planning. Once complete, run the copy command from the workspace root. It reads template directories including transitive local dependencies from `project/plans/plugin-plan.md`. See the [plugin plan contract](../../plan-game/references/plugins.md) for formatting.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/copy_packages.py" --workspace "$PROJECT_ROOT"
```

The script copies only listed packages with missing destinations, retaining the template hierarchy. It skips existing targets, protecting local edits and generated files, and leaves unlisted local packages alone. Preview copies and skips with `--dry-run`.

Copying a missing parent brings along nested packages. When a parent exists, the script still copies missing nested packages listed separately to their own destinations. Select active packages and workspace members according to the plan. After integration, produce or connect required files according to `project/plans/`.

## Game and framework changes

- Keep game rules, UI, text, simulation and snapshots, device policies, and networking strategies in `project/game/`. Prefer public plugin parameters, callbacks, and adapters. For example, use the app's `allowNewGuest` to decide when rooms stop admitting guests. For planned WebSocket fallback, configure server and session under the [GameNet guide](../../../Books/packages/GameNet.md#optional-websocket-relay).
- `project/packages/` contains this project's copies. Update assets, configuration, behavior trees, generated code, dependencies, and bundling declarations as planned. Keep project-specific outputs, identifiers, service addresses, and tuning values local.
- Reproduce general plugin issues with a minimal case and record affected packages. When framework maintenance is in scope, fix `Templates/project/packages/` while preserving defaults. Add package regression checks and update `Books/packages/`. Merge relevant differences into the working copy without losing project changes. The copy script skips existing packages, so inspect upgrade differences separately.
- Check dependency resolution, static analysis, and relevant tests in both a freshly copied workspace and the current game. For transport changes, test default and optional routes, reconnection, and leaving rooms. Report framework and project changes separately.

## Dependencies and asset manifests

1. In `project/game/pubspec.yaml` add direct plugins under `dependencies` using `../packages/<template-directory>`. Verify transitive dependencies against each package manifest.
2. Check `project/pubspec.yaml` and each member's `resolution: workspace`. Retain the existing Dart workspace. If a selected template requires `resolution: workspace` but no workspace exists, declare the Dart environment in `project/pubspec.yaml` and include the actual app and required packages under `workspace`. Apply `resolution: workspace` consistently, including the app and templates without the field. Reuse current constraints and confirm local paths and versions resolve together. GameConfig tooling requires `project/pubspec.yaml` and `project/packages/GameConfig/pubspec.yaml`. Standalone projects may stay independent if all selected packages support it.
3. Run `flutter pub get` in `project/game/`. Check resolved package paths against the plan, platform support, and input support. Confirm direct dependencies on all three mandatory plugins resolve to local project copies. Update the corresponding `pubspec.yaml` after adding or removing assets and rebuild to verify packaging.

## GameLLM

Only for a planned `game_llm` dependency, use the normal copy step and the [GameLLM guide](../../../Books/packages/GameLLM.md). Include `packages/GameLLM` in the workspace, set the app's direct path to `../packages/GameLLM` and enable Material icons.

- For player-managed profiles, expose `show(context)` or `showSimple(context)` in settings. Use a stable per-game `LocalLlmConfigStorage` key on shared origins. Storage defaults to plaintext. Never embed developer credentials in the client or record keys in logs or evidence.
- Use `current()` and `profile.createClient()` for the selected profile. For a supplied service, follow its approved client interface. Show progress, support cancellation, discard stale responses after scene changes, and close owned clients. On missing configuration, browser access failure or timeout, offer the planned local path or a recoverable setup screen.
- Keep game rules in the host. Enforce usage limits, validate model actions against registered schemas and current game state, and prevent duplicate effects across tool calls. Run the [applicable Web checks](../../review-game/references/checklist.md#gamellm) before handoff.

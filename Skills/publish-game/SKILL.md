---
name: publish-game
description: Build and deploy a GameHub release, archive its source, and verify the published files and identifiers.
---

# Publish a game

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

Start when the user authorizes publication. The calling workflow handles acceptance before handoff. Do not request or evaluate review reports, start or resume `review-game`, or run game tests during publication. This includes playthroughs, input checks, visual scoring, audio playback, performance checks, networking tests and device tests. These boundaries apply to new games and remakes.

Check release inputs during preparation and verify the published result once in step 5. If a publishing step fails, address that failure and retry only the affected steps. A publication result describes deployment and archiving only.

## 1. Prepare release metadata and verify icons

Read `project/plans/manifest.json` first and check the current game's metadata.

- **Name** comes from `title`.
- **Description** comes from `originalDescription`.
- **Type** comes from `dimension`, either `2d` or `3d`. Keep XR games in `3d`.
- **Library background music** comes from `mainBgm`. Use a path relative to GameAsset's `assets/shared/audio/`, such as `music/theme.mp3`. Omit for games without music. The build script validates the path and checks that the packaged file exists and is nonempty.

Report any missing manifest or invalid release fields as metadata errors. Honor the user's release-specific slug, game ID, and icon. Otherwise apply these rules.

- **Slug.** Choose a unique URL segment starting with a lowercase letter and containing only lowercase letters, digits, and hyphens. Avoid the reserved path `icons`. If taken, choose another. Preserve the original `projectSlug` in `manifest.json` until just before archiving in step 4.
- **Game ID.** Generate a UUID for this release, for example with `"$P" -B -c 'from uuid import uuid4; print(uuid4())'`. Keep it for later steps.
- **Icon.** Use built-in ImageGen to create a square transparent icon matching the game's theme. Export the same image as `512 × 512` files `icon.png` and `icon.webp` in a dedicated staging directory under `Tools/Agent/`. Check both files for the required dimensions and transparency. Keep the verified directory for installation in step 3. Do not create `GameHub/apps/<slug>/` early.

Once the slug and game ID are known, run this from the repository root. The script reads the manifest and creates `project/.build-deployment.json`.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/prepare_release.py" --workspace "$PROJECT_ROOT" "$slug" --game-id "$game_id"
```

On macOS, set `source_icon` to the square source image and `staging_dir` to the existing staging directory, then run these commands.

```sh
sips -s format png -z 512 512 "$source_icon" --out "$staging_dir/icon.png"
cwebp -lossless -exact "$staging_dir/icon.png" -o "$staging_dir/icon.webp"
sips -g pixelWidth -g pixelHeight -g hasAlpha "$staging_dir/icon.png" "$staging_dir/icon.webp"
```

## 2. Build and publish

For games using [GameLLM](../../Books/packages/GameLLM.md), check release inputs and archived source inputs for embedded credentials or saved model profiles before deployment. Confirm the intended GameHub origin supports the planned HTTPS and browser access requirements against [review evidence](../review-game/references/checklist.md#gamellm). Report any unverified provider access separately.

Build and deploy with the slug from step 1.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/publish_game.py" --workspace "$PROJECT_ROOT" "$slug"
```

The script reads `.build-deployment.json` from step 1, updates the web entry title and description, builds the Flutter web release, and deploys it to `GameHub/apps/<slug>/`. It checks the entry file and its base URL before deployment.

## 3. Install icons

Install both verified icons using the slug and staging directory from step 1.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/install_icon.py" --workspace "$PROJECT_ROOT" "$slug" "$staging_dir"
```

The script installs both files in `GameHub/apps/<slug>/icons/` and preserves Flutter's existing `Icon-*.png`. It stops on filename conflicts. Inspect those files first. The archive script checks both files.

## 4. Clean up and archive

Follow the [asset directory conventions](../implement-game/references/assets.md#asset-directories) to confirm that `project/audios/` and `project/arts/` contain only final exports and accompanying licenses. Keep intermediates in `Tools/Agent/`. Confirm the app, plugins, or plans retain build dependencies, licenses, and credits. Remove links to temporary files and `project/review/` from plans and delivery notes.

Inspect test scripts and temporary outputs in nonstandard directories. Remove only files confirmed unnecessary for rebuilding, running, or remaking the game. Keep runtime source, assets, configuration, dependency manifests and lockfiles, platform projects, and plans required for remakes.

**Synchronize project identifiers.** Use a new slug and UUID for every new game or remake. Check `name` and `gameId` in `project/.build-deployment.json` and record the original `projectSlug` in `project/plans/manifest.json`. Before archiving, the publisher must update `projectSlug` to the release slug, reread the file, and verify that only that field changed. The publishing script does not write back to the manifest. Leave the original archive and game content untouched.

Archive with the same slug and game ID from step 1.

```sh
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/archive_game.py" --workspace "$PROJECT_ROOT" "$slug" --game-id "$game_id"
```

The script identifies final exports by GameAsset keys and file contents in this web build. Audio matches paths relative to `shared/audio/`. Art supports full category paths and older layouts without prefixes. Build-transformed files can be compared with plugin copies sharing the same key. Unmatched files move to `Tools/Agent/<slug>-exports-<unique-id>/`, preserving relative paths. The script prints the actual path. Inspect each unmatched file for missing deliverables before step 5.

Before moving the project to `Products/`, the script automatically removes the following items.

- Project-root `review/`, including reports, recordings, screenshots, logs, and test snapshots. Keep temporary publication records in `Tools/Agent/`. Never write them back into the archived source.
- Build output, dependency caches, coverage, and test directories at the project root, in the app, and in each Dart package, including `build/`, `.dart_tool/`, `coverage/`, `test/`, `tests/`, `integration_test/`, and `test_driver/`.
- Android tests and build caches, Apple platform Pods, Flutter platform temporary files, and local IDE output.

The script stages cleanup targets, moves the project to `Products/<slug>/`, and registers the game ID in `Products/index.json`. It fills `publishedAt` in step 1's `.build-deployment.json` with the current UTC time and moves the record to `GameHub/apps/<slug>/`. Success deletes staged review materials and caches. On failure, the script restores moved files and directories. Once the publisher confirms the project is still in `project/`, restore and verify the original `projectSlug`. Synchronize it again before retrying.

## 5. Verify publication and clear temporary files

After archiving, verify the release once using files and HTTP requests without executing the game. Use the running GameHub address, normally `http://localhost:9000`. If necessary, start it with `./GameHub/start.sh --no-openbrowser`.

For GameLLM releases, check the deployed files and source archive for bundled credentials and saved player profiles without printing sensitive values. Keep model calls in the review workflow.

- Fetch the library HTML and confirm the card for the release UUID links to `/<slug>/` and references `/<slug>/icons/icon.webp`. If `mainBgm` is set, confirm its URL matches the packaged path.
- Fetch `/<slug>/` and confirm the response is the release HTML with the expected base URL. Check that the deployed web entry scripts and both icon URLs return successful HTTP responses. Use file metadata or HTTP HEAD for optional music. Do not play it.
- Confirm `GameHub/apps/<slug>/.build-deployment.json` contains the release UUID, `name` and `publishedAt`. Verify that `Products/index.json` maps the UUID to that name and that `Products/<slug>/` contains the source and a matching `projectSlug` in `plans/manifest.json`.

Keep diagnostic materials until publication or verification failures are resolved.

**After every successful publication check, clear all of `Tools/Agent/` again, even if it was cleared after acceptance.** Stop this task's temporary verification processes and keep the main GameHub running. [Release the workspace and clean up](../../AGENTS.md#temporary-workspace-and-cleanup). Keep subsequent files from this check out of the cleared directory.

Report whether publication verification succeeded. On success, deliver the game URL, ID, icon, and source archive path. Report cleanup separately. If cleanup failed, explain the cause and remaining work. Retry cleanup alone without republishing.

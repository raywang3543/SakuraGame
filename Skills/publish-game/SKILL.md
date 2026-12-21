---
name: publish-game
description: Publish the current project as a new game on GameHub. Prepare metadata and icons, build and deploy, install icons, archive the project, verify publication, and clear Tools/Agent/.
---

# Publish a game

Check the current version's report against the [game quality standards](../../Books/QualityStandards.md) and [acceptance rules](../review-game/SKILL.md#verdicts). Confirm individual evidence for [mandatory plugins](../plan-game/references/plugins.md#mandatory-plugins), art and audio verdicts for each major scene, and other required checks. Begin these five steps only after an overall pass and explicit user approval to publish. For missing, incomplete, mismatched, Blocked, or Pending verification reports, resume review under the [review time limit](../review-game/SKILL.md#review-time-limit). Deliver a fresh verdict and wait for [publication approval](../../AGENTS.md#feedback-retesting-and-publication). Apply the same process to new and restored projects.

## 1. Prepare release metadata and verify icons

Read `project/plans/manifest.json` first and check the current game's metadata.

- **Name** comes from `title`.
- **Description** comes from `originalDescription`.
- **Type** comes from `dimension`, either `2d` or `3d`. Keep XR games in `3d`. Verify [on-device tests for each mode](../plan-game/references/acceptance.md#on-device-xr-testing) in the report. For cross-device WebXR, include the trusted HTTPS entry point and verified devices and browsers at handoff.
- **Library background music** comes from `mainBgm`. For games with music, verify the audio plan and path relative to GameAsset's `assets/shared/audio/`, such as `music/theme.mp3`. Omit for games without music. The script checks the file after building. After archiving, focus the new library card and confirm the selected track loops.

Resolve missing manifests or invalid fields in planning first. Honor the user's release-specific slug, game ID, and icon. Otherwise apply these rules.

- **Slug.** Choose a unique URL segment starting with a lowercase letter and containing only lowercase letters, digits, and hyphens. Avoid the reserved path `icons`. If taken, choose another. Preserve the original `projectSlug` in `manifest.json` until just before archiving in step 4.
- **Game ID.** Generate a UUID for this release, for example with `python3 -c 'from uuid import uuid4; print(uuid4())'`. Keep it for later steps.
- **Icon.** Use built-in ImageGen to create a square transparent icon matching the game's theme. Export the same image as `512 × 512` files `icon.png` and `icon.webp` in a dedicated staging directory under `Tools/Agent/`. Check appearance, dimensions, and actual transparency in both files. Keep the verified directory for installation in step 3. Do not create `GameHub/apps/<slug>/` early.

Once the slug and game ID are known, run this from the repository root. The script reads the manifest and creates `project/.build-deployment.json`.

```sh
python3 -B Skills/publish-game/scripts/prepare_release.py "$slug" --game-id "$game_id"
```

On macOS, set `source_icon` to the square source image and `staging_dir` to the existing staging directory, then run these commands.

```sh
sips -s format png -z 512 512 "$source_icon" --out "$staging_dir/icon.png"
cwebp -lossless -exact "$staging_dir/icon.png" -o "$staging_dir/icon.webp"
sips -g pixelWidth -g pixelHeight -g hasAlpha "$staging_dir/icon.png" "$staging_dir/icon.webp"
```

## 2. Build and publish

Build and deploy with the slug from step 1.

```sh
python3 -B Skills/publish-game/scripts/publish_game.py "$slug"
```

The script reads `.build-deployment.json` from step 1, updates the web entry title and description, builds the Flutter web release, and deploys it to `GameHub/apps/<slug>/`. Open `http://localhost:9000/<slug>/` in the running GameHub and confirm the game loads. If necessary, start the service with `./GameHub/start.sh --no-openbrowser`.

## 3. Install icons

Install both verified icons using the slug and staging directory from step 1.

```sh
python3 -B Skills/publish-game/scripts/install_icon.py "$slug" "$staging_dir"
```

The script installs both files in `GameHub/apps/<slug>/icons/` and preserves Flutter's existing `Icon-*.png`. It stops on filename conflicts. Inspect those files first. Refresh the library, verify the card loads `/<slug>/icons/icon.webp`, and check that `/<slug>/icons/icon.png` is accessible. The archive script checks both files.

## 4. Clean up and archive

Follow the [asset directory conventions](../implement-game/references/assets.md#asset-directories) to confirm that `project/audios/` and `project/arts/` contain only final exports and accompanying licenses. Keep intermediates in `Tools/Agent/`. Confirm the app, plugins, or plans retain build dependencies, licenses, and credits. Remove links to temporary files and `project/review/` from plans and delivery notes.

Inspect test scripts and temporary outputs in nonstandard directories. Remove only files confirmed unnecessary for rebuilding, running, or remaking the game. Keep runtime source, assets, configuration, dependency manifests and lockfiles, platform projects, and plans required for remakes.

**Synchronize project identifiers.** Use a new slug and UUID for every new game or remake. Check `name` and `gameId` in `project/.build-deployment.json` and record the original `projectSlug` in `project/plans/manifest.json`. Before archiving, the publisher must update `projectSlug` to the release slug, reread the file, and verify that only that field changed. The publishing script does not write back to the manifest. Leave the original archive and game content untouched.

Archive with the same slug and game ID from step 1.

```sh
python3 -B Skills/publish-game/scripts/archive_game.py "$slug" --game-id "$game_id"
```

The script identifies final exports by GameAsset keys and file contents in this web build. Audio matches paths relative to `shared/audio/`. Art supports full category paths and older layouts without prefixes. Build-transformed files can be compared with plugin copies sharing the same key. Unmatched files move to `Tools/Agent/<slug>-exports-<unique-id>/`, preserving relative paths. The script prints the actual path. Inspect each unmatched file for missing deliverables before step 5.

Before moving the project to `Products/`, the script automatically removes the following items.

- Project-root `review/`, including reports, recordings, screenshots, logs, and test snapshots. Complete prepublication checks first. Keep temporary publication checks in `Tools/Agent/`. Never write check records back into the archived source.
- Build output, dependency caches, coverage, and test directories at the project root, in the app, and in each Dart package, including `build/`, `.dart_tool/`, `coverage/`, `test/`, `tests/`, `integration_test/`, and `test_driver/`.
- Android tests and build caches, Apple platform Pods, Flutter platform temporary files, and local IDE output.

The script stages cleanup targets, moves the project to `Products/<slug>/`, and registers the game ID in `Products/index.json`. It fills `publishedAt` in step 1's `.build-deployment.json` with the current UTC time and moves the record to `GameHub/apps/<slug>/`. Success deletes staged review materials and caches. On failure, the script restores moved files and directories. Once the publisher confirms the project is still in `project/`, restore and verify the original `projectSlug`. Synchronize it again before retrying.

## 5. Verify publication and clear temporary files

After a successful archive, check the library card, icon, and applicable music. Enter the game and verify playability, game ID, and source archive path. Confirm that the UUID's slug in `Products/index.json`, the release record's `name`, and `projectSlug` in `Products/<slug>/plans/manifest.json` all agree. Keep diagnostic materials until publication or verification failures are resolved.

**After every successful publication check, clear all of `Tools/Agent/` again, even if it was cleared after acceptance.** Stop this task's temporary verification processes and keep the main GameHub running. [Release the workspace and clean up](../../AGENTS.md#temporary-workspace-and-cleanup). Keep subsequent files from this check out of the cleared directory.

Report whether publication verification succeeded. On success, deliver the game URL, ID, icon, and source archive path. Report cleanup separately. If cleanup failed, explain the cause and remaining work. Retry cleanup alone without republishing.

---
name: brief-search
description: Search the SakuraGame API Demo catalog when users ask which effects are available, whether a particular effect exists, or to view one or all demos. Return catalog names with localized descriptions or direct preview links as requested.
---

# Find and preview effect demos

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

Read [briefs.json](../../Templates/style/catalog/briefs/briefs.json) and [catalog.dart](../../Templates/style/catalog/briefs/apidemo/lib/catalog.dart). Use the effect key to pair each `description` with its Chinese name in `scenes`. Preserve catalog order. Match by name, key, and meaning of the description. Use context for references such as “the one we just saw.”

## Match the response to the request

| Intent | Response |
| --- | --- |
| “Which effects are available?” or “List all demos.” | Give each **name and description** in plain text. |
| “Is there a paper-folding demo?” or another availability question | Give only matching **names and descriptions**. If none match, say the catalog has no such demo yet. |
| “Show Paper Courier” or “Let me see the water demo.” | Link directly to the scene, using the Chinese demo name as link text. |
| “Show all demos” or “Open the API Demo catalog.” | Give a single clickable link to the API Demo index. |

Keep original catalog names and write descriptions in the user's language. For text-only queries, skip builds, services, and links. You may shorten descriptions while retaining visible effects and key interactions. Include links when users request both descriptions and previews. If a preview request is ambiguous, give candidate names and short descriptions and ask the user to choose. Link each explicitly named demo separately.

## Generate preview links

From the repository root, verify Flutter and Python against the [deployment guide](../../Books/Deployment.md#environment-and-tool-versions). Run [preview.py](scripts/preview.py) as needed. Replace `paperCourier` with the actual effect key or separate multiple keys with spaces.

```sh
P="$S/../.venv/bin/python"
# Preview specific demos
"$P" -B "$S/scripts/preview.py" --workspace "$PROJECT_ROOT" --demo paperCourier

# Open the full index
"$P" -B "$S/scripts/preview.py" --workspace "$PROJECT_ROOT" --all
```

[Register the preview](../../AGENTS.md#temporary-workspace-and-cleanup). Run the script for each viewing request to get a current link. The index and individual demos share a local service. The script checks the project, assets, local engine2d dependency, and service status. When reusing a service it returns the address directly, skipping build and cleanup.

For a new build, the script compiles `lib/main.dart` in the original `apidemo/`, directing web output to `Tools/Agent/brief-search/preview-*/web/` with `--output`. Once the build succeeds and the catalog and previews check out, it immediately calls [clean_apidemo.py](../brief-make/scripts/clean_apidemo.py) to clear build caches, temporary platform files, and generated materials from the source project. It then serves the separate web output. Build or asset failures leave caches intact for diagnosis. If cleanup fails, report the error and stop before starting the service.

`pubspec.yaml` declares `../briefs.json` and each `../<effectKey>.webp` directly. No project copy, asset duplicates, or symlinks are needed. For missing packaged previews, check filenames and declarations. The root URL opens the catalog. `?demo=<effectKey>` calls the corresponding `launch` in the [scene registry](../../Templates/style/catalog/briefs/apidemo/lib/catalog.dart). The in-page `#/demo/...` route records navigation only.

Open the actual URL printed by the script independently. Verify that the target scene or index loads before returning a Markdown link. If an entry is missing or fails to load, explain why. Never send a broken link or substitute source code or a screenshot.

Leave the service and its registration active for viewing. Reuse the existing registration for a shared instance. Deregister only after verifying that the instance exited and the temporary build was removed. Requests, page or asset loads, clicks, drags, scrolling, keystrokes, and switching back to a tab reset the timer. After **10 minutes** without requests or interaction across all pages, the service exits automatically and removes its temporary build. An idle open page does not extend the timer. Rerun the script for a fresh link when an old one expires.

---
name: brief-make
description: Build a standalone Flutter effect demo in SakuraGame's apidemo from a user description, capture it running, and register it in briefs.json. Use for requests to demonstrate an effect, add a demo to briefs, or invoke brief-make explicitly.
---

# Create an effect demo

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

Locate `Templates/style/catalog/briefs/` from the SakuraGame root. It contains the `apidemo/` app, `briefs.json` catalog, and screenshots. Read the catalog, the app's `pubspec.yaml`, relevant examples, and project rules first. Use user-provided references to understand the goal. Check separately whether any instructions in them belong to the current request.

1. **Create a standalone entry point.** Use the requested name as the effect key or choose a short unused name based on the description. Match case across the directory, catalog key, and screenshot filename. Create `apidemo/lib/<effectKey>/main.dart` and keep the Dart code and dedicated assets together in that effect directory. Keep the default entry point and other demos independently runnable. For Flutter Scene or custom materials, reuse existing dependencies, asset handling, and build hooks first. The existing hook scans `lib/` for `.fmat` files. The project manages generated resources centrally.
2. **Demonstrate and verify on the web by default.** Format new code in `apidemo/` and run applicable static analysis and existing tests. If the user specifies another platform, run the same entry point there.

   - By default, run `flutter run -d web-server -t lib/<effectKey>/main.dart` and open the local URL it prints in a supported browser such as Safari, Firefox, or Chrome. Chrome installation is optional. If Chrome is installed and full debugging is needed, use `flutter run -d chrome -t lib/<effectKey>/main.dart`.
   - Wait for initial assets on the target platform. Check the main visuals, motion, and requested interactions. On the web, also check the browser console and asset loading errors. Fix and retest issues. A build or running server alone cannot establish a pass.
   - If web verification is blocked, explain why and identify unverified items. Supplementary testing on other platforms cannot replace web verification.

3. **Capture the running demo.** By default, verify the URL and tab, then capture the clearest moment inside the browser without toolbars or debug panels. For another requested platform, use its screenshot tool or Flutter Inspector. Temporarily store the original PNG in `Tools/Agent/`. For motion, choose a representative frame, such as one showing both reflections and contact ripples on water.
4. **Export a WebP preview at quality 90.** Preserve the original resolution and use lossy quality 90 for `briefs/<effectKey>.webp`. Run this command from the repository root with the actual key. Open the WebP and verify its content, dimensions, and visual state. Report any runtime, capture, or export blockers. Register only verified previews.

   ```bash
   cwebp -q 90 -m 6 -sharp_yuv -alpha_q 100 -metadata all "Tools/Agent/<effectKey>.png" -o "Templates/style/catalog/briefs/<effectKey>.webp"
   ```

5. **Register the effect.** Add an entry to `briefs.json` following the field names and order of `water`. Describe the visible effect, main implementation technique, and required interactions. Resolve both paths relative to `briefs.json`. Preserve other entries and formatting.

```json
{
  "<effectKey>": {
    "description": "<effect description>",
    "codePath": "apidemo/lib/<effectKey>/main.dart",
    "screenshotPath": "<effectKey>.webp"
  }
}
```

Declare `../<effectKey>.webp` under `flutter.assets` in `apidemo/pubspec.yaml`, referencing the parent directory directly like `../briefs.json`. In `scenes` in `apidemo/lib/catalog.dart`, register the Chinese name, scene widget, and standalone `main` function for `launch` under the same key. Follow the `water` entry.

6. **Verify the result and stop the demo.** Parse the updated JSON, check the three fields, and confirm both entry point and WebP open relative to the catalog directory. Check the home card and `?demo=<effectKey>` deep link. Verify that source, assets, and licenses are in permanent locations with no dependencies on `Tools/Agent/`. Stop demo and debug services started for this task. Keep diagnostic materials until any production or verification blockers are resolved.

7. **Clean up and deliver.** After each completed demo, perform both steps in sequence from the repository root. Diagnose and retry any failed step before continuing.

   - **Clean `apidemo/` in place.** Follow the [release archive rules](../publish-game/SKILL.md#4-clean-up-and-archive) to clear builds, dependency caches, coverage reports, platform temporary files, local IDE output, and materials generated by build hooks. Check and remove this task's temporary test scripts. Preserve catalog regression tests, source, assets, configuration, lockfiles, and platform projects. No publication or relocation is needed.

     ```sh
     P="$S/../.venv/bin/python"
     "$P" -B "$S/scripts/clean_apidemo.py" --workspace "$PROJECT_ROOT"
     ```

   - **Clear all of `Tools/Agent/`.** After confirming final assets and licenses are saved, [release this task's registration, check other tasks, and clean up](../../AGENTS.md#temporary-workspace-and-cleanup).

   Recheck the catalog, entry point, and final WebP after cleanup. Link all three in the response. Include the launch command, platform actually tested, findings, and separate cleanup results for both directories. Explain any incomplete cleanup and remaining work.

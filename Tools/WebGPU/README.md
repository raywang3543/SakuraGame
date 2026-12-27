# Flutter WebGPU patches

[简体中文](README.zh-CN.md)

This directory holds local patches for Flutter **3.50.3**. Flutter Web and Flutter Scene each try WebGPU first at startup and fall back if initialization fails. Rebuild and redeploy published games to use the patches. Serving GameHub or playing prebuilt games requires no installation.

**[`restore.py`](flutter-webgpu-3.50.3/restore.py) reinstalls the WebGPU customization.** It changes the local Flutter SDK, web compilation cache and Pub cache, affecting other projects that share them. To undo the customization, see [Return to the official environment](#return-to-the-official-environment).

## How the two patches work

| Layer | Code entry points | Startup behavior |
| --- | --- | --- |
| Flutter Web UI and 2D drawing | [loader.js](flutter-webgpu-3.50.3/renderer/loader/loader.js), [graphite_loader.js](flutter-webgpu-3.50.3/renderer/loader/graphite_loader.js) | Try Skia Graphite with a compatible CanvasKit build. Unsupported environments, probe failures or an 8-second timeout resume Flutter's normal renderer selection. |
| Flutter Scene 3D | [platform_backend.dart](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/web/platform_backend.dart), [backend.dart](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/api/backend.dart) | Create the WebGPU backend by default. Switch to WebGL 2 on failure or after 6 seconds. |

The layers select backends independently. The 3D scene can fall back even when the UI uses WebGPU. Timeouts apply only during startup.

## Quick installation

Run these commands from the SakuraGame root. Install **Python 3.12.x** with `venv`, **Node.js 24.x**, npm, Bash and `patch`. See the [deployment guide](../../Books/Deployment.md#environment-and-tool-versions). Installation was verified on macOS. Linux requires the same tools and Flutter SDK layout. The Bash scripts do not support native Windows.

Run [setup](setup.sh) before the first installation. It creates a dedicated Python environment in `Tools/WebGPU/.venv`, checks Node.js on `PATH` and prints both versions. You can rerun setup without activating the environment. Git ignores the environment. Recreate it after moving the repository or changing machines. If you use nvm, run `nvm use 24` first.

```bash
bash Tools/WebGPU/setup.sh
```

Back up local changes first or use an isolated SDK and Pub cache. Check that `flutter --version` shows **3.50.3** and `dart` comes from the same SDK. Skip both `dart pub cache add` commands if the [3D template](../../Templates/project/packages/engine3d/pubspec.yaml) has already fetched both Scene packages.

```bash
flutter --version
flutter precache --web
dart pub cache add scene_core --version 0.25.0
dart pub cache add scene3d --version 0.25.0
Tools/WebGPU/.venv/bin/python -B Tools/WebGPU/flutter-webgpu-3.50.3/restore.py
```

For Flutter Web UI and 2D rendering alone, run the two Flutter commands above followed by this command. This installer prepares the same virtual environment automatically and leaves Scene packages untouched.

```bash
bash Tools/WebGPU/flutter-webgpu-3.50.3/renderer/install.sh
```

## Installation paths

Scripts locate patch assets relative to their own directories, so the repository can move without script edits. Installation prints the actual paths.

| Target | Resolution |
| --- | --- |
| Flutter SDK | Prefer `FLUTTER_ROOT`. Otherwise find the executable on `PATH` using the name `flutter`, resolve symlinks and infer the SDK root from `bin/flutter`. An invalid explicit directory stops installation. |
| Flutter Web cache | Use `bin/cache/flutter_web_sdk` in the same SDK and rebuild compilation caches with its Dart tools. |
| Pub dependencies | Default to `~/.pub-cache/hosted/pub.dev`. When `PUB_CACHE` is set use `hosted/pub.dev` beneath it. |
| esbuild | Prefer the bundled version. If missing or incompatible, run `npm ci` from the lockfile in a temporary directory. Network access may be needed. |
| Tint 3D shader tool | Full installation on macOS verifies bundled `tint` and copies it to `scene3d-0.25.0/tool/`. During builds [tint_binary.dart](flutter-webgpu-3.50.3/scene/scene3d-0.25.0/lib/src/generated_assets/tint_binary.dart) looks for the platform binary, then uses a cached copy or download. Override in order of priority with the project's `flutter_scene_tint` setting or `FLUTTER_SCENE_TINT` environment variable. |

**For multiple SDKs or version managers**, set these variables in the same terminal before quick installation. Substitute an SDK root containing `bin/flutter`. Omit the last line for the default Pub cache.

```bash
export FLUTTER_ROOT="$HOME/development/flutter"
export PATH="$FLUTTER_ROOT/bin:$PATH"
export PUB_CACHE="$HOME/.pub-cache-sakuragame"
```

Use the same SDK and Pub cache for subsequent builds and the IDE. If Tint was manually pointed at an old location, run `unset FLUTTER_SCENE_TINT` first and check shell startup settings.

## Reinstallation and upgrades

Full installation checks 9 Scene source files, builds the loader, applies the [offscreen rendering patch](flutter-webgpu-3.50.3/renderer/offscreen.patch), rebuilds web compilation caches and writes Scene patches last. Older hardcoded Tint paths upgrade directly. Compare and preserve unfamiliar local source changes first. Interrupted installations leave completed steps in place.

## Verify installation

Use the bundled [offscreen test](flutter-webgpu-3.50.3/renderer/check/lib/main.dart) to check image compositing, pixel reads and PNG export.

```bash
(
  set -e
  python="$PWD/Tools/WebGPU/.venv/bin/python"
  cd Tools/WebGPU/flutter-webgpu-3.50.3/renderer/check
  flutter pub get
  flutter build web --release --no-web-resources-cdn
  "$python" -m http.server 8080 --bind 127.0.0.1 --directory build/web
)
```

Open the [local test page](http://127.0.0.1:8080/) and read the browser tab title. Press `Ctrl+C` to stop the server when finished.

- **`PASS`** means the offscreen test passed. Fallbacks can also pass, so run `typeof window.flutterCanvasKit?.renderGraphite === 'function'` in the browser console. A result of `true` confirms the custom Graphite backend loaded.
- **`ERROR …` or stuck at `START`** indicates a problem. Check console errors, network requests and access to `canvaskit/graphite.js` and `graphite.wasm`. Also inspect `window.isSecureContext` and `navigator.gpu`.
- **3D scenes** require a separate real 3D project. After scene initialization inspect [useWebGpuBackend](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/api/backend.dart) in the Dart debugger. The bundled test covers only Flutter Web.

## Maintenance and troubleshooting

Routine installs use prebuilt files. Rebuilding the native renderer requires network access, `shasum`, `tar` and `unzip`. The rebuild script prepares the dedicated environment and uses the bundled emsdk to install only the Emscripten 4.0.7 compiler component (`releases-4.0.7`). It uses the same Python 3.12.x and Node.js 24.x as the installer.

| Issue | Action |
| --- | --- |
| Python or Node.js version mismatch | Check `python3.12 --version` and `node --version`, then run `bash Tools/WebGPU/setup.sh`. If the existing environment is damaged or has the wrong version, move `Tools/WebGPU/.venv` aside before rerunning setup. |
| `Invalid Flutter SDK` or `Expected Flutter 3.50.3` | Check the printed SDK path and version. For version manager wrappers set `FLUTTER_ROOT` to the actual SDK. |
| `Missing Web SDK` | Run `flutter precache --web` with the target SDK. |
| Missing Scene files | Check the reported path, `PUB_CACHE` and both Scene versions. For 2D only use `renderer/install.sh`. |
| `Local edits at …`, `Unexpected SDK sources …` or `Patch mismatch …` | Preserve local edits, check SDK and dependency versions and compare originals. Never bypass validation to overwrite files. |
| Flutter update or rebuilt Pub cache | Recheck versions and patches. These patches target 3.50.3 and need adaptation for other versions. |
| Changes to [native.cpp](flutter-webgpu-3.50.3/renderer/native.cpp) | Run `bash Tools/WebGPU/flutter-webgpu-3.50.3/renderer/rebuild.sh` to regenerate `renderer/out/graphite.js` and `graphite.wasm`, then reinstall. |

## Return to the official environment

There is no one-step uninstaller. [originals/](flutter-webgpu-3.50.3/originals/) contains the original loaders and Scene packages but covers only part of the SDK and compilation caches. Copying it alone cannot fully undo the patches.

To keep your current installation, point the terminal and IDE at a fresh official Flutter SDK. Update or unset `FLUTTER_ROOT`, choose a separate empty `PUB_CACHE` and unset any `FLUTTER_SCENE_TINT` set for this installation. In the game project run `flutter pub get` and rebuild. Alternatively restore a complete preinstallation backup of the SDK and Pub cache.

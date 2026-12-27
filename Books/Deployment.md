# SakuraGame deployment guide

Use this guide to start GameHub on macOS, Linux or Windows, add prebuilt web games to the library and play in a browser or GameClient. Run commands from the SakuraGame repository root unless otherwise indicated. Windows batch examples use Command Prompt (cmd.exe).

## 1. Prepare the target environment

Confirm the target machine, deployment directory, Git commit or tag and where players will connect from. For an empty library, stop after step 3. For playable games, also locate the published artifacts and game slug. Remote deployment requires login access to the target machine and write access to the deployment directory.

Prepare the tools below. Install Git to fetch the GameHub project. Choose an installer for your OS and architecture from the [Node.js download page](https://nodejs.org/en/download).

### Environment and tool versions

The Flutter toolchain was checked on 2026-12-19. Other versions come from the 2026-12-10 record.

#### Web game development and library

- Use **Flutter SDK stable 3.50.3** (bundled Dart 3.14.3) where possible. The template requires Dart `>=3.13.4 <4.0.0`. Also satisfy each game's Flutter constraints. Packages using Material components must declare a direct dependency on `material_ui` and import `package:material_ui/material_ui.dart`.
- **Python 3.12.x** is recommended. The local version was 3.12.16. Run creation, remake and publication scripts with `python3`.
  - [audio-analyze](../Skills/audio-analyze/requirements.txt), [audio-make](../Skills/audio-make/requirements.txt), [pv-make](../Skills/pv-make/requirements.txt), [sprite-stack-make](../Skills/sprite-stack-make/requirements.txt) and [svg-make](../Skills/svg-make/requirements.txt) each keep an independent `scripts/.venv`. Set `S` to the absolute directory of the selected skill. On first use or after its `requirements.txt` changes, run `python3.12 -B "$S/scripts/setup_env.py"` (PowerShell `py -3.12 -B "$S\scripts\setup_env.py"`). Each setup uses Python's `venv` and the environment's pip.
  - Run scripts directly with `"$S/scripts/.venv/bin/python"` (PowerShell `& "$S\scripts\.venv\Scripts\python.exe"`). Skip routine checks and installation. If the interpreter or a dependency is missing, rerun setup. Omit the environment when copying a skill and initialize it at the new location.
  - Both audio skills install `imageio-ffmpeg` for local FFmpeg access. [audio-make](../Skills/audio-make/SKILL.md#first-use) requires Python 3.12 or later. [svg-make](../Skills/svg-make/SKILL.md#first-use) supports Python 3.10 or later. See the [rendering prerequisites](../Skills/svg-make/references/tooling.md#runtime-selection) for native Cairo.
- **Node.js 24.x** is recommended. Locally verified versions were Node.js 24.22.1, npm 11.19.1 and pnpm 10.30.1. `GameHub` continues to use npm.
- The tools under `ThirdParty/` specify `pnpm@10.30.1`. Install pnpm with `npm install --global pnpm@10.30.1` if needed. Run `pnpm install --frozen-lockfile` in each required tool's root and check the shared store with `pnpm store path`. [BehaviorTrees](thirdParty/behaviortrees.md) installs only MCP dependencies by default. Run `pnpm run mcp:test` for a self-test. Web and desktop launchers install additional dependencies automatically. The classic editor has its own npm and gulp 3 toolchain.
- [Piskel](../ThirdParty/piskel/README.md#dependency-profiles) installs runtime dependencies by default and builds on demand. Run `pnpm run setup:runtime` after testing to drop local development dependencies.

To serve prebuilt web games, the server needs only Node.js and the npm dependencies for `GameHub`. Have a browser available for development and playtesting.

#### Android client builds

- Install **Android SDK Platform API 36** (`android-36`), Build-Tools 36.0.0 and NDK 28.2.13676358. `GameClient` reads Android API and NDK versions from the Flutter SDK. Flutter 3.50.3 uses `compileSdk=36`, `targetSdk=36` and `minSdk=24`.
- **JDK 17 is the minimum**. JDK 21 is recommended. The local version was OpenJDK 21.0.10. The project uses AGP 9.1.0 and Gradle Wrapper 9.3.1. Both Java and Kotlin target 17. See the Gradle configuration under `GameClient/project/android/` and the [AGP 9.1 compatibility table](https://developer.android.com/build/releases/agp-9-1-0-release-notes).

#### iOS and macOS client builds

- Xcode 27.2 requires an Apple silicon Mac running **macOS Tahoe 26.6 or later**. The local machine ran macOS 27.3. See [Xcode system requirements](https://developer.apple.com/xcode/system-requirements) and the [Xcode 27 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes).
- **Xcode 27.2** is recommended. The local installation was 27.2 (27B52) with iOS and macOS 27.2 SDKs. The repository sets no minimum Xcode version. `GameClient` targets iOS 15.0 and macOS 12.0. See the Xcode project settings in `GameClient/project/ios/` and `GameClient/project/macos/` and the [Xcode 27.2 release notes](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes).

#### Windows client builds

Use the Flutter SDK, Visual Studio 2022 with the Desktop development with C++ workload and the Windows SDK. If necessary, enable Developer Mode in Windows Settings to allow plugin symlinks. Add `nuget.exe` to PATH if possible. The packaging script uses Windows PowerShell to zip the complete application directory.

Users need Windows 10 1809 or later and the [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/). The Windows client uses [webview_flutter_windows](https://pub.dev/packages/webview_flutter_windows/versions/1.3.2) to open the library and games in the same window.

#### Verification scope

Versions come from repository settings, local tool output and official compatibility tables. The Android toolchain passed `flutter doctor -v`. Xcode 27.2 was detected and `xcrun simctl list runtimes` returned an empty list. To use an iOS simulator, install the runtime under Components in Xcode settings. This check did not include a client build.

## 2. Get the project and install dependencies

On the target machine, run these commands from the parent of the deployment directory. For an existing checkout, go directly to the repository root. Check out the requested commit or tag before installing dependencies.

```sh
git clone https://github.com/raywang3543/SakuraGame.git
cd SakuraGame
git rev-parse HEAD
npm --prefix GameHub install --omit=dev
mkdir -p GameHub/apps
```

Record the output of `git rev-parse HEAD` for updates and rollbacks. Git ignores all of `GameHub/apps/`, including game icons. After a fresh checkout, restore complete game directories as described in step 4. For the full development project and tools, initialize submodules using the [README cloning instructions](../README.md#clone-the-full-project).

## 3. Start GameHub

```sh
./GameHub/start.sh --no-openbrowser
```

On Windows, install local dependencies before the first launch. The startup script creates `apps` if missing.

```bat
npm --prefix GameHub install --omit=dev
GameHub\start.bat --no-openbrowser
```

Both `GameHub\instal.bat` and `instal.sh` install `yumu-static-server` globally. This library uses the server code and local dependencies in the repository.

The server runs in the foreground and prints access logs and errors to the terminal. Press `Ctrl+C` to stop it. It defaults to port `9000` and tries the next port if occupied. Check the listening address printed at startup and use the actual port in browser URLs, client settings and proxy configuration.

- **On the server**, open `http://127.0.0.1:9000/`.
- **On the same LAN**, use `http://<server-lan-ip>:9000/`. Substitute the target machine's IP and port and confirm the device can reach that port.
- **For continuous operation**, run the same script through the system service manager using its absolute path in the repository. Ensure the service account can find `node` and read game artifacts. Retain standard output and error logs. Enable startup at boot in the service manager if needed.
- **For public access**, configure a domain and HTTPS. Reverse proxy the site root to GameHub and preserve `/<slug>/`, `/icons/` and `/_portal/`. Expose only the `GET` and `HEAD` requests required to browse and play. Keep the LAN game deletion endpoint on the management network. Record the domain, upstream port and log locations.

### LAN HTTPS for WebGPU

For browsers on other devices, use a trusted HTTPS origin. A plain HTTP LAN IP does not enable WebGPU. On the server, install OpenSSL 3 or later and follow the [GameHub LAN HTTPS instructions](../GameHub/README.md#lan-https-and-webgpu) for certificate handling and renewal. Run `npm --prefix GameHub run https:setup -- 192.168.1.10` with the server's private IPv4, then restart the launcher. It adds HTTPS on 9443 alongside HTTP on 9000. With HTTP already running, use `./GameHub/start.sh --https -p 9443 --no-openbrowser` for a separate HTTPS process.

Transfer only the public `GameHub-CA.crt` over a trusted channel to devices you manage. After installing and trusting it, open `https://192.168.1.10:9443/_portal/webgpu.html` to check browser support. Check the listening port and firewall if unreachable. Game builds select graphics backends independently. Multiplayer HTTPS clients also need [secure signaling and WebSocket relay](packages/GameNet.md#websocket-relay-fallback).

## 4. Sync existing games or publish a new game

Copy each complete game directory by slug from the original server or release package. Include `index.html`, icons, assets and the hidden `.build-deployment.json` file. The library reads the genre, game ID and publication time from this file.

| Contents | Destination |
| --- | --- |
| Flutter web build, including the original `.build-deployment.json` | `GameHub/apps/<slug>/` |
| Game card icons `icon.webp` and `icon.png` inside the game directory | `GameHub/apps/<slug>/icons/` |
| Source archive and index for remake support | `Products/<slug>/` and `Products/index.json` |

For a first deployment, assume the release is unpacked at `/path/to/release` and its `apps/` directory contains games organized by slug. Replace the sample path and slug and run the copy commands from the repository root.

```sh
release_dir=/path/to/release
game_slug=example-game
mkdir -p "GameHub/apps/$game_slug"
cp -R "$release_dir/apps/$game_slug/." "GameHub/apps/$game_slug/"
```

For older releases, merge separately stored card icons by slug into each game's `icons/` subdirectory. Preserve Flutter's own `Icon-*.png` files. Site icons remain in `GameHub/icons/site/`.

Refresh the library after copying. The game route `/<slug>/` must match the web build's base href. Keep the original slug when migrating. To build a new game from `project/`, follow the repository's review and publication procedures for building, installing icons and archiving. [Contributor guide](../AGENTS.md) · [Game publication workflow](../Skills/publish-game/SKILL.md)

For multiplayer games, deploy signaling according to the game's configuration and verify room creation and joining from two player devices. See [GameNet](../Templates/project/packages/GameNet/README.md) for the bundled signaling service.

## 5. Connect GameClient

Open Settings at the bottom right of the Android, iOS, macOS or Windows client. Enter the server IP or hostname and port. For a physical Android device on the same LAN as a server at `192.168.1.10:9000`, enter `192.168.1.10` as the host and `9000` as the port. The project's default host address for the Android emulator is `10.0.2.2`.

The client first uses valid server settings saved on the device. Otherwise the shell and batch build scripts in `GameClient/Build/` supply defaults in this order.

1. If the build environment sets `GAME_SERVICE_URL`, use that full URL and skip detection. Set it manually when GameHub runs on another machine, uses HTTPS or listens on a port other than 9000.
2. Otherwise the scripts use Node.js to detect the build machine's LAN IPv4 address. A single candidate automatically yields `http://<IP>:9000/`. For multiple candidates, select a number by interface name and IP or press Enter to skip. Noninteractive builds list multiple candidates and skip selection.
3. If selection is skipped, Node.js is unavailable or detection fails, the platform defaults apply. Android uses `http://10.0.2.2:9000/`. macOS and Windows use `http://127.0.0.1:9000/`.

Run `node GameClient/Build/get-lan-ip.js` at the repository root on macOS or Windows to inspect or select addresses separately. Detection runs only at build time. Update changed IPs in client settings. For direct Flutter builds, pass `--dart-define=GAME_SERVICE_URL=<full-service-homepage-URL>` to set the default.

```bash
# Detect the build machine's LAN address automatically
./GameClient/Build/build-android.sh
./GameClient/Build/build-macos.sh

# Set the service homepage manually
GAME_SERVICE_URL=http://192.168.1.10:9000/ ./GameClient/Build/build-android.sh
```

To sign an Android APK with an existing key, put signing settings in `GameClient/Build/key.properties`. Relative `storeFile` paths resolve from that directory. The Android build script copies the output to `GameClient/Build/app-release.apk`. See [Android client builds](#android-client-builds) for tool versions.

### Package from Windows

Run one command from the repository root for the desired target. Both call `build-common.bat`. Build the macOS client on a Mac with `build-macos.sh`.

```bat
GameClient\Build\build-windows.bat
GameClient\Build\build-android.bat
```

Windows packages are written to `GameClient\Build\Release\SakuraGame-windows-x64.zip` or `SakuraGame-windows-arm64.zip`. Extract the entire directory and run `SakuraGame.exe` with the adjacent DLLs and `data` directory intact. To specify another server, run the following commands in the same Command Prompt window.

```bat
set "GAME_SERVICE_URL=http://192.168.1.10:9000/"
GameClient\Build\build-windows.bat
set "GAME_SERVICE_URL="
```

### Windows tool launchers

Initialize submodules and prepare Node.js 24 and pnpm 10.30.1 as described above. Desktop tools use the [shared Electron runtime](../README.md#share-the-electron-runtime). First launch requires a network connection or cached archive. Paths below are relative to the repository root. See the [tool guides](thirdParty/) for more options.

| Project directory | Batch entry point | Purpose |
| --- | --- | --- |
| `ThirdParty\BehaviorTrees` | `start-service.bat [port]`, `start-client.bat` | Web defaults to 7007. Desktop uses Electron. |
| `ThirdParty\BehaviorTrees` | `build-deploy.bat` | Merge the classic editor and content site into `deploy`. Use Node.js 24 and pnpm. Set `CLASSIC_NODE_DIR` to a Node.js 16–22 directory containing `node.exe` and npm for gulp. |
| `ThirdParty\BehaviorTrees\apps\editor\scripts\btcpp-check` | `run.bat` | Check BT.CPP export using curl, Vitest and Docker Linux containers. Run `pnpm run setup:web` in the submodule root first. |
| `ThirdParty\MidiConverter` | `start-service.bat [port]`, `start-client.bat` | Web defaults to 7002. Desktop accepts Electron arguments. |
| `ThirdParty\Material2D` | `start-service.bat [port]`, `start-client.bat` | Web defaults to 7010. Development uses 7009. [Material tool guide](thirdParty/material2d.md) |
| `ThirdParty\DualGridTiles` | `start-service.bat [port]`, `start-client.bat` | Web defaults to 7011. Static serving requires only Node.js 24. [Dual-grid editor guide](thirdParty/dualgridtiles.md) |
| `ThirdParty\piskel` | `start-service.bat [port]`, `start-client.bat` | Web defaults to 7012. The desktop client loads assets locally. For MCP run `node mcp/server.mjs` from the tool directory. [Piskel MCP setup and workflow](thirdParty/piskel.md) |
| `ThirdParty\PlinkFX` | `start-service.bat [port]`, `start-client.bat [link]` | Web defaults to 7003. Desktop accepts quoted sound links. |
| `ThirdParty\VegetationStudio` | `start-service.bat web`, `start-service.bat mcp [arguments]`, `start-client.bat` | Web defaults to 7006. MCP and desktop launchers are also available. |

## 6. Check before handoff

1. Open the library from the network players will use. Verify the empty state or the expected cards, icons and categories.
2. Launch a game from its card, then open `/<slug>/` directly. Verify page and asset loading and play through one core loop.
3. If delivering GameClient, open the same library and game on the target device. If automatic startup is required, reboot the target machine and verify access again.
4. Record the actual service URL, deployed commit, deployed slugs and results of checks within scope.

## 7. Updates, rollbacks and troubleshooting

- **Before updating**, record the current commit, startup method and address. Outside the deployment directory, save matching copies of `GameHub/apps/` and `GameHub/icons/` including hidden release records. Keep the Git-ignored `GameHub/package-lock.json` generated by that installation. For remake support, also back up `Products/` and its index.
- **When updating**, prepare the new code, dependencies and complete game directories before switching services or replacing a slug's directory. Replace reused slug directories in full to avoid mixing versions. Repeat step 6.
- **To roll back**, stop the service and restore the previous code, game artifacts, icons and required archives. Return the saved lockfile to `GameHub/`, run `npm --prefix GameHub ci --omit=dev` to restore dependencies and restart with the original configuration. Retest from the players' network.

| Symptom | What to check |
| --- | --- |
| Server fails to start | Check that `node` is on the service account's `PATH`, dependencies are installed and `GameHub/apps/` exists. Read the startup log. |
| `9000` is unreachable or serves another application | Find the actual GameHub port in the startup log and check proxy and client addresses. |
| Expected games are missing | Confirm `GameHub/apps/<slug>/index.html` exists and the slug names a regular directory. For missing genres, check `.build-deployment.json`. |
| Card shows a default icon | Check filenames in `GameHub/apps/<slug>/icons/` and open `/<slug>/icons/icon.webp` or `/<slug>/icons/icon.png`. |
| Game opens but assets fail to load | Check that the base href in `index.html` is `/<slug>/`, assets were fully synced and the proxy preserved request paths. |
| Local access works but a device cannot connect | Open the service URL in the device browser. Check LAN IP, actual port, saved client settings and network access rules on the target machine. |

See the [GameHub README](../GameHub/README.md) for library directories and asset paths.

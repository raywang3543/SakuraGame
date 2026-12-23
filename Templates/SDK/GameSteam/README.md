# GameSteam release integration

[简体中文](README.zh-CN.md)

GameSteam uses [flutter_steamworks 0.0.4](https://pub.dev/packages/flutter_steamworks) on Windows x64 and macOS. It initializes one Steam AppID per process, reads the actual AppID, user ID and online state, pumps callbacks and provides achievement queries and updates.

## Package with release-game

[release-game](../../../Skills/release-game/SKILL.md) loads the [packaging script](steam_release.py) only for Steam targets. It stages this SDK's `pubspec.yaml`, `lib/` and [launcher](tool/steam_main.dart.in) in the temporary project and passes the AppID via `STEAM_APP_ID`. The launcher calls the original `main()` or `main(List<String>)`. If the game has not already requested the same AppID, the launcher starts an asynchronous connection. Games that connect during startup own their diagnostic output. The source project, shared templates and regular desktop builds stay unchanged.

Run from the repository root. The default game is `project/game/`. The script derives the package name from `projectSlug` in `project/plans/manifest.json`. To package an archive, copy the complete game, local dependencies and plans into a separate workspace as `project/` and append `--workspace <workspace-root> --output-dir Releases`. Use a block-style `dependencies:` section and leave `lib/game_steam_main.dart` available for the launcher. Existing integrations should share the same AppID and singleton. Check startup order if the game creates custom bindings or zones.

### Windows x64

Install Visual Studio 2022 with the Desktop development with C++ workload and the Windows SDK. Put SignTool on PATH. Import a code-signing certificate and private key into the current user's Personal store. In PowerShell set the DLL path and enter the certificate fingerprint and your decimal Steamworks AppID.

```powershell
$env:STEAM_API_DLL = 'C:\Steamworks\sdk\redistributable_bin\win64\steam_api64.dll'
$env:SAKURA_WINDOWS_CERT_SHA1 = Read-Host 'Certificate SHA-1 fingerprint'
$appId = Read-Host 'Steam AppID'
py -3 -B Skills/release-game/scripts/release_game.py --platform steam-windows --steam-app-id $appId
```

The script checks the DLL architecture and interface markers, signs and verifies the EXE and packages it with the Steam runtime, Flutter plugin and game data. Extract the entire ZIP from `Releases/<projectSlug>/steam-windows/<timestamp>/<package>.zip` before launch.

### macOS

Install Xcode and CocoaPods. Import a Developer ID Application identity with its private key into Keychain. Set `SAKURA_APPLE_CERT_SHA1` to select a fingerprint if more than one identity matches.

```sh
printf 'Steam AppID > '
read -r app_id
python3 -B Skills/release-game/scripts/release_game.py --platform steam-macos --steam-app-id "$app_id"
```

The output is `Releases/<projectSlug>/steam-macos/<timestamp>/<package>.app`. The Steam copy drops App Sandbox, uses hardened runtime and sets the `disable-library-validation` and `allow-dyld-environment-variables` entitlements per [Valve's macOS requirements](https://partner.steamgames.com/doc/store/application/platforms). The script checks the embedded runtime, signature and entitlements. Complete Apple notarization separately before distribution. Packaging runs locally and does not upload to SteamPipe.

### Verification and test isolation

- Both targets require an explicit AppID. Reserve `--steam-app-id 480` for Spacewar tests. The same signing checks apply. Test packages go to `steam-windows-test` and `steam-macos-test`. Never distribute them.
- Sign in to Steam and launch the game from a terminal. In the `GAME_STEAM` output, verify that `requested` and `actual` match the selected ID and that `connected` and `online` are true. Check the menu, game start and exit. If initialization fails, check the account, runtime, AppID and permissions. Following the [Steamworks API guide](https://partner.steamgames.com/doc/sdk/api), the script rejects builds containing `steam_appid.txt`.
- The launcher only connects and reads status. Achievement writes require explicit game code. Use the standalone tester below for local checks without distribution credentials.

## Run the standalone tester

Start Steam and sign in first. The [example](example) defaults to [Spacewar](https://partner.steamgames.com/doc/sdk/api/example) (480). It never writes achievements. Friends may see you playing Spacewar. Run each example from this package directory on the corresponding host. Choose a new output path.

### Local macOS test

```sh
cd example
flutter build macos --release --dart-define=STEAM_APP_ID=480
python3 -B ../tool/prepare_test_build.py build/macos/Build/Products/Release/GameSteam.app build/check/GameSteam.app
build/check/GameSteam.app/Contents/MacOS/GameSteam
```

The script ad hoc signs only the new local copy without App Sandbox and verifies its nested signatures. Keep that copy local.

### Local Windows test

Get `redistributable_bin/win64/steam_api64.dll` from the [Valve SDK](https://partner.steamgames.com/doc/sdk). Use a version exposing SteamUser v023, SteamUtils v010 and SteamUserStats v013. The DLL is supplied separately. The example and MoZhan use CMake to install it from the environment variable.

```powershell
Set-Location example
$env:STEAM_API_DLL = 'C:\Steamworks\sdk\redistributable_bin\win64\steam_api64.dll'
flutter build windows --release --dart-define=STEAM_APP_ID=480
python -B ..\tool\prepare_test_build.py build\windows\x64\runner\Release build\check
.\build\check\game_steam_tester.exe
```

Keep the entire Release directory. For manual integration put the DLL next to the executable and add MSVC's `/utf-8` option to `flutter_steamworks_plugin` after including `flutter/generated_plugins.cmake`.

## Access Steam from game code

Add a local path dependency on this package only when game code needs direct access. Call `WidgetsFlutterBinding.ensureInitialized()` before using the API. The game has no default AppID.

```dart
import 'package:game_steam/game_steam.dart';

Future<void> startSteam() async {
  const id = int.fromEnvironment('STEAM_APP_ID');
  if (id == 0) return;
  final client = GameSteam.instance;
  final state = await client.connect(id);
  if (!state.connected || !state.stats) return;
  if (id == 480) {
    final unlocked = client.isUnlocked('ACH_WIN_ONE_GAME');
    // null means a failed query. false means the achievement is locked.
    if (unlocked == null) return;
  }
}
```

- Call from the main desktop isolate. Concurrent calls to `connect` share initialization. Retry with the same ID to refresh state. Restart the process to switch IDs.
- `status.identity` contains the user ID. `status.toJson()` omits it. Online status indicates client connectivity and cannot authenticate a user to your server.
- A native method channel handles initialization and writes. The flat API reads identity, pumps callbacks and distinguishes locked achievements from failed queries. Call `stopCallbacks()` on exit. The underlying plugin shuts Steam down when the engine is destroyed.
- For your own AppID use `await client.submitAchievement('PUBLISHED_API_NAME')`. Pass `clear: true` to clear it. A true result means StoreStats accepted the request. Verify persistence separately after signing back in.
- Check `state.error` for missing runtimes, login or AppID errors. Run Steam and the game as the same OS user at the same privilege level.
- Leaderboards, Steam Cloud APIs, lobbies, payments and server verification are outside this integration. Keep Steam calls off the web path.

## Tests

Run `python3 -B -m unittest discover -s Templates/SDK/GameSteam/tests` from the repository root. Packaging tests simulate native tools and signing. Verify actual builds on each host separately.

From this package run `flutter pub get`, `dart analyze` and `flutter test -r expanded`. The Dart tests use mock interfaces and leave account data untouched.

---
name: release-game
description: Package the current SakuraGame Flutter game locally as an Android APK, iOS IPA, macOS app, Windows client, Bilibili Toy web project and ZIP, or Steam build for Windows x64 or macOS. Measure and optimize Bilibili Toy packages against a ZIP size budget. Save per-game outputs under Releases and report missing signing materials. Integrate Toy leaderboards, monthly support, follow and video interaction checks, profile and video navigation or unlocks on return only on explicit request.
---

# Package a game release

Set `S` to the absolute directory containing this `SKILL.md` and `PROJECT_ROOT` to the selected repository root. Run project commands from `PROJECT_ROOT`. Resolve bundled files within their owning skill. Resolve repository links to `AGENTS.md`, `Books/`, templates and project data from `PROJECT_ROOT` even if the skills are installed elsewhere. Do not search parent directories. Follow the repository's shared temporary workspace rules.

Before running Python, [prepare the shared environment](../README.md#shared-python-environment) if needed. Set `P="$S/../.venv/bin/python"` and run `"$P"`. In PowerShell set `$P = "$S\..\.venv\Scripts\python.exe"` and run `& $P`.

## 1. Select a platform

Respect a specified platform. Otherwise first ask “Which platform should I package this game for?” in the user's language as a single-choice question. Offer **Android, iOS, macOS, Windows, Bilibili Toy, Steam Windows, Steam macOS** in that order. If only Steam is specified, offer just its two desktop targets. Wait for the answer before inspecting the environment, reading the project, or running scripts. Never pick a default. Run each explicitly requested target separately on its matching host.

| Choice | `--platform` | Local output |
| --- | --- | --- |
| Android | `android` | Release-signed APK |
| iOS | `ios` | IPA exported with a distribution provisioning profile |
| macOS | `macos` | Developer ID signed .app without notarization |
| Windows | `windows` | ZIP with signed EXE, DLLs, data, and other runtime files |
| Bilibili Toy | `toy` | Compiled `web/` and identical ZIP with root `index.html` and relative asset paths |
| Steam Windows | `steam-windows` | Windows x64 ZIP with signed EXE, Steamworks DLL, Flutter plugin and game data |
| Steam macOS | `steam-macos` | Developer ID signed .app with Steam runtime and entitlements, without notarization |

### Ask about network multiplayer

Immediately after selecting the platform, use the questionnaire tool in the user's language for **every platform**, including updates. If unavailable, ask in chat. Wait at each stage before preparing the release. Use explicit answers from this request and ask only for missing choices. Never infer answers from the platform, previous packages, source defaults or examples.

1. Ask a single-choice question, “Enable network multiplayer for this release?” Offer **Enable** and **Disable (remove network multiplayer)**. Require an explicit choice. If disabled, skip the address questions entirely.
2. Only if enabled, ask for two text fields in one follow-up questionnaire. Ask for the public GameNet signaling base URL (`GAMENET_SIGNAL`, e.g. `https://signal.example.com/`) and the public STUN URI (`GAMENET_STUN`, e.g. `stun:stun.example.com:3478`, port optional). Require both. Ask again for any missing or invalid value. No WebSocket URL is needed.

Use the selection for all requested targets of this game and their rebuilds unless the user specifies different settings per target.

## 2. Identify the project and signing materials

Check [environment and tool versions](../../Books/Deployment.md#environment-and-tool-versions) for Python, Flutter, and the selected toolchain. Target `project/game/`, with support for legacy `project/apps/game/`. [Register the packaging task](../../AGENTS.md#temporary-workspace-and-cleanup). The script creates a temporary copy under `Tools/Agent/`, preserves the Dart workspace and local package dependencies, and removes the copy on exit.

Check the selected project's plugin list and integration against [mandatory plugin requirements](../plan-game/references/plugins.md#mandatory-plugins). Report omissions and return them to planning or implementation. Never bypass them in the packaging copy.

For games using [GameLLM](../../Books/packages/GameLLM.md), preserve model access independently of the multiplayer choice. With `--network off` the script leaves permissions unchanged. Check outbound access in the release copy, including Android `INTERNET` and the sandboxed macOS network client entitlement where applicable. Supply missing permissions in the release copy without enabling multiplayer. Verify the packaged model feature and its fallback or setup path on the target, exclude credentials and saved profiles, and report any unverified calls.

Read the [planning manifest](../plan-game/references/plan-contract.md#manifestjson) at `project/plans/manifest.json`. Form the package name `com.sakuragame.xxx` by concatenating `g`, the first 28 characters of `projectSlug` after removing hyphens, and the first 12 hex digits of the original slug's SHA-256 as the suffix. Default to the current manifest. Unpublished remakes keep the original value. Projects restored from an [archive with synchronized identifiers](../publish-game/SKILL.md#4-clean-up-and-archive) use the new one. Keep it consistent across platforms for one release. Never infer it from a directory or generate a new one in advance. If missing, ask for the game's unique slug and supply it with `--project-slug`. Allow only lowercase letters, digits, and hyphens. Avoid the shared template name `game`.

Android uses the package name as applicationId, Apple as the Runner Release Bundle ID, Windows as the executable name and internal product ID, and Toy as the web manifest's relative ID and ZIP name. The script prints the full name before building.

Prepare only the selected platform's materials. If signing is missing, expired, or ambiguous, specify platform, package name, missing materials, and choices needed. Wait for the user to resolve them. Never fall back to debug signing or deliver unsigned native packages. Ask only for paths or public identifiers. Keep passwords and private keys on the user's machine.

- **Android** requires Android SDK and JDK. Use `project/game/android/key.properties` or specify an external file with `--android-key-properties`. Require `storeFile`, `storePassword`, `keyAlias`, and `keyPassword`. Resolve relative keystore paths from that file's directory. Never automatically borrow the library client's key.
- **iOS** requires a Mac, Xcode, an Apple Distribution certificate and private key in Keychain, and an installed distribution profile (`.mobileprovision`) matching both package and certificate. For multiple matches, set `SAKURA_IOS_PROFILE_UUID` and `SAKURA_APPLE_CERT_SHA1` to the profile UUID and certificate fingerprint. Export for App Store Connect, Ad Hoc, or Enterprise as the profile dictates.
- **macOS** requires a Mac, Xcode, and a Developer ID Application certificate and private key in Keychain. Set `SAKURA_APPLE_CERT_SHA1` for multiple certificates.
- **Windows** requires a Windows host, Visual Studio desktop C++ tools, and Windows SDK SignTool on PATH. Import the code-signing certificate and private key into the current user's Personal store. Set `SAKURA_WINDOWS_CERT_SHA1` to the SHA-1 fingerprint. Use SHA-256 as the signing digest.
- **Bilibili Toy** requires no native signing or platform login. Export the web project and ZIP locally only. Skip uploading, previewing on the platform, and submitting for review.
- **Steam Windows and Steam macOS** use the signing requirements of their respective native platforms. Also follow the [Steam steps](#adapt-steam-releases) below.

### Prepare network multiplayer

Apply the choice before the first build. For offline edits, Toy adaptations or archived sources, prepare a separate workspace under `Tools/Agent/` with the complete `project/` layout, local dependencies and manifest. Use a clean copy per target. For Toy, follow section 3 step 1 before applying the choice. Never edit the original project or shared templates.

**Enabled** — Keep the game's network menus, rooms, invitations, dependencies and gameplay. Verify that the app uses [GameNet](../../Books/packages/GameNet.md) with the supplied build settings. On every platform, use GameNet's built-in WebSocket fallback when WebRTC fails or is still connecting after two seconds. Report missing multiplayer implementation or hardcoded overrides before building. Verify two-client play, relay fallback and host departure. Report any untested runtime checks.

With `--network on`, the script adds network permissions in the temporary build copy before signing. Android declares `android.permission.INTERNET` and `android.permission.ACCESS_NETWORK_STATE` in the main manifest. macOS and Steam macOS set `com.apple.security.network.client` and `com.apple.security.network.server` in the Release entitlements for [bidirectional UDP](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.network.client). Preserve the platform's sandbox settings and other entitlements. Check the merged Android manifest or signed macOS entitlements when verifying a build. With `--network off`, leave existing permissions untouched.

**Disabled** — Apply these edits in the release copy only. Games without network multiplayer need no source changes. The script omits the addresses but cannot rewrite game-specific Dart code or menus.

1. Identify the existing offline path. Default to solo play and skip the solo versus network selector. Keep other offline choices, including same-device play. If the game requires peers or a server to run, report the dependency and resolve the offline gameplay design before claiming a playable build.
2. Remove LAN and online co-op or competitive entry points, matchmaking, rooms, invites, join codes, connection dialogs and related help. Reflow controls and repair keyboard and gamepad focus. Ensure old links and saved mode preferences cannot reopen network play.
3. Remove game-specific connection, signaling, synchronization, reconnect and server startup code from the copy. Drop multiplayer-only assets, configuration and unused dependencies such as `game_net` and `game_net_flutter` after checking shared uses. Preserve mandatory plugins, shared SDK files and unrelated platform services such as Steam integration, Toy leaderboards, follow and video checks, and creator support.
4. Verify the packaged game without a room or signaling server. Exercise start, play, completion, restart and return to menu. Check for hidden entry points, blocked waiting states, multiplayer HTTP requests, WebSocket connections and WebRTC attempts. Confirm multiplayer-only resources are absent from the delivered package. For Toy, retain the offline edits in `toy-source.patch`.

## 3. Adapt Bilibili Toy releases (toy only)

Only for `--platform toy`, read the [Toy SDK guide](../../Templates/SDK/bilibiliToy/README.md) and [Bilibili Toy package optimization rules](references/bilibili-toy-optimization.md) before preparing the copy. Inspect the [safe area widget](../../Templates/SDK/bilibiliToy/lib/toy/safe_area.dart), [entry example](../../Templates/SDK/bilibiliToy/example/main.dart), and [build script](../../Templates/SDK/bilibiliToy/toy_web.py) first. Standard templates, the game library, and native apps need no integration.

1. **Prepare a separate release copy.** Use the workspace described in [Prepare network multiplayer](#prepare-network-multiplayer). For an existing Toy, verify the original slug, package name, release record, and source patch. Reapply compatible changes from `toy-source.patch` to the corresponding archive copy. Preserve custom menus and assets, skipping earlier multiplayer removals when enabled. Leave prior releases untouched.
2. **Adapt gameplay and foreground.** Apply the [selected multiplayer mode](#prepare-network-multiplayer) in this copy, even when the ZIP already fits. Follow the [SDK guide](../../Templates/SDK/bilibiliToy/README.md#integrate-the-game-foreground) to adjust layout and hit testing in the copy. Wrap menus, HUD, and touch controls in `ToySafeArea`. Keep background and camera full screen. The script provides the component. Identify foreground controls and integrate them without relying on automatic entry point replacement.
3. **Check the leaderboard request.** Perform [leaderboard integration](#leaderboard-integration) only when explicitly requested for this Toy. Packaging, scores, or SDK examples alone never trigger it. Otherwise skip questions, new entry points, reporting, and queries. Preserve existing functionality on updates unless explicitly changed.
4. **Check the monthly support request.** Perform [monthly support integration](#monthly-support-integration) only when the user explicitly requests Bilibili charging for this Toy. Packaging, leaderboards, paid content, battery mechanics, and example buttons never imply consent. Otherwise skip questions and new entry points, queries, subscriptions, checkout calls, and entitlement restrictions. Preserve existing integration unless explicitly asked to change or remove it.
5. **Check the interaction request.** Apply [interaction checks, navigation or unlocks on return](#follow-and-video-checks) only when explicitly requested for this Toy. Otherwise preserve existing behavior and skip new queries, prompts, entry points and unlock requirements.
6. **Build.** Follow section 4 with `--platform toy --project-root "$PROJECT_ROOT" --workspace <separate-workspace-root> --output-dir "$PROJECT_ROOT/Releases"`. The SDK comes from the selected project root. Before every Toy build it [stages UV buffers as .bin](references/bilibili-toy-optimization.md#serve-uv-buffers-as-bin) in the temporary copy, regardless of ZIP size. Check custom loaders against the staged paths. The script copies `lib/toy/`, enables `BILIBILI_TOY=true`, embeds the [web bridge](../../Templates/SDK/bilibiliToy/assets/toy-safe-area.js), checks compiled output, and processes shaders. For older patched SDKs, check and merge customizations before removing replaceable old SDK files from the separate copy. Fix missing foreground integration there and rebuild.
7. **Check the ZIP budget.** Measure every Toy build. If over budget or optimization was requested, follow the [optimization workflow](references/bilibili-toy-optimization.md) in the separate copy, rebuild and verify the final ZIP against `web/`. Record the size, remaining budget, quality trade-offs and reproducible steps. Never label an oversized build as meeting the target.
8. **Verify and deliver.** Compare zero and asymmetric insets (for example at 844 × 390, left 54, top 48, right 18, bottom 26), live changes, rotation recovery, and SDK absence. Test menus, instructions, game start, pause, and touch targets. Verify background coverage, clipping, and crosshair alignment with projections. Restrict SDK doubles to browser tests and exclude them from packages. Save screenshots distinguishing simulated and physical-device coverage. Verify ZIP and web files individually. Save only replayable game changes from the separate copy as `toy-source.patch`, excluding shared SDK files. Keep it with the release record outside the ZIP in this release directory. For requested uploads, separately use the `toy` skill for preflight, preview, and submission.

### Required input safety and optional AI chat

For every Toy release, follow [required input safety](../../Templates/SDK/bilibiliToy/README.md#required-input-safety) before building. Keep the automatic `checkInputSafety` bridge and its startup support probe. Identify every free-text submission, including custom controls and paste. Check the exact submitted text once before saving, displaying to others or forwarding to AI. Only a positive result permits submission. Test rejection, SDK absence, login failure and rate limiting. If there is no free text, document that finding and verify startup sends no text. Never submit dummy content. The packaging check verifies bridge presence only.

Use [AI chat](../../Templates/SDK/bilibiliToy/README.md#optional-ai-chat) only for requested gameplay. Keep credentials in the publishing dashboard. Use SDK doubles in tests to verify that failed checks prevent chat and that quota errors never trigger automatic retries.

### Leaderboard integration

Use [ToyLeaderboard](../../Templates/SDK/bilibiliToy/lib/toy/leaderboard.dart) in the separate copy only, following the [leaderboard guide](../../Templates/SDK/bilibiliToy/README.md#integrate-leaderboards). The script supplies the SDK. Integrate real results events and UI in the game.

- **Metric.** Prefer user rules. Otherwise check `project/plans/game-design.md` and actual victory, defeat, and results code. Choose a fair measure of the core objective, such as arcade score, survival time, or completed race time. Ask if no comparable metric can be inferred.
- **Scoring.** Toy ranks integers descending. For lower-is-better times or move counts, submit negatives and restore positive values and original units on both leaderboard and personal rank displays. Choose appropriate precision and check SDK bounds. Separate incomparable modes or difficulties, or use the main mode only. Preserve existing slots, units, and conversions on updates to keep historical scores comparable.
- **Results and UI.** Call `submitScore` once per applicable slot per valid result. Prevent duplicate submissions on restart, revisiting results, or widget rebuild. Add a styled safe-area entry in menus or results. On opening or manual refresh use `getRankList` or `getRankInfo`. Call `getMyRank` separately for the same slot and period. Check `ranked`. Allow guest viewing. Preserve local results and replay when logged out, rate-limited, or missing the SDK. Never reset scores automatically.
- **After building.** Use a browser SDK mock to play through results, rankings, and replay. Verify call counts, ordering and display of two distinct scores, personal rank, empty states, and error recovery. Never write or clear real player data for tests. Record slots, metrics, units, conversion, and submission timing with the release. Describe access, scoring, and coverage at handoff.

### Follow and video checks

Use [ToyInteraction](../../Templates/SDK/bilibiliToy/lib/toy/interaction.dart) only in the separate Toy copy. Follow the [SDK guide](../../Templates/SDK/bilibiliToy/README.md#check-follows-and-video-interactions).

- **Scope.** Distinguish status display, navigation and rewards. Use confirmed release metadata and ask only for missing targets, conditions or rewards. Never copy demo IDs or infer extra requirements. Keep meaningful content playable without interaction.
- **Status only.** On deliberate checks, use `getAuthorRelation()` for the current creator's `data?.isFollowing` and `getVideoUserActions` for `liked`, `coinCount` and `favorited` on their own or co-authored videos. Batch 1–50 videos by BV ID or numeric aid. Match by ID after deduplication and inspect individual status on `partial`.
- **Navigation only.** Bind `ToyInteraction.openSpace(mid: mid)` or `ToyInteraction.openVideo(bvid: bvid)` directly to a player tap before any `await`. Use a decimal UID string or a case-sensitive BV ID. Handle rejected navigation and an unavailable SDK. Never treat opening a page as proof of engagement.
- **Unlock on return.** Keep one [ToyInteractionUnlock](../../Templates/SDK/bilibiliToy/README.md#open-profiles-and-videos-and-unlock-on-return) per player and reward across rebuilds. Use `requireFollow` (default true) and/or `likeBvid` as requested. Bind its `openSpace(mid: mid)` with the current Toy creator's UID and its `openVideo()` for the configured creator video directly to the relevant taps. The controller rechecks on return. Grant only in `onUnlock` when all required checks succeeded together. Save once per player and reward, restore via `initiallyUnlocked` and dispose on teardown or player or rule changes.
- **UI.** Show progress and errors in the safe area. Disable busy controls. Offer a manual `check()` for missing return events, page reloads and delayed updates. Distinguish unmet conditions from login issues, unsupported hosts, inaccessible videos and transient errors. Preserve progress. Never poll, retry automatically or perform interactions on behalf of players.
- **Verification.** Use browser SDK doubles to test applicable paths. Cover correct targets and tap activation, rejected navigation, hidden then visible, cached page restoration, missing return events, manual refresh, teardown, restored rewards, each condition alone and together, partial or mismatched results, logged out, unavailable SDK and rate limits. Verify no unsolicited calls or duplicate grants. Record targets, rule, entry points, unlock behavior, mock coverage and remaining device checks. Never change real player engagement during testing.

### Monthly support integration

Use [ToyCharge](../../Templates/SDK/bilibiliToy/lib/toy/charge.dart) in the separate copy only under the [SDK charging guide](../../Templates/SDK/bilibiliToy/README.md#integrate-creator-support). The script supplies APIs. Connect UI and state changes in the game.

- **Price and purpose.** Use the requested monthly tier or confirmed Toy release record. If unclear, ask only for the tier. Convert yuan exactly to integer fen and use the same `minPrice` for queries and checkout. Never copy example prices. For creator support alone, offer voluntary support and thanks without changing gameplay. For queries alone, omit checkout. Change entitlements only as explicitly requested. Never invent a paywall.
- **Integration.** Show the monthly amount and purpose within the safe area on menus or results. Query `getChargeUnlock` when the player opens the relevant screen and reuse the result. Offer support only when `unlocked == false`. Call `openChargePanel` directly on a deliberate support click. Guard against repeated taps. Never await asynchronous work first, open automatically, retry automatically, or construct payment links.
- **Confirmation.** Subscribe to `onChargeUnlockChange` after the first query and unsubscribe on exit. Notifications cover only the latest queried tier. Confirm eligibility only when `unlocked == true`. Opening or closing checkout grants nothing. Preserve progress and basic gameplay on cancellation, logout, denied authorization, rate limits, preview environments, or missing SDK. Allow manual refresh without polling or full-page reloads.
- **After building.** Mock the SDK in a browser. Verify amounts, click counts, unchanged state on cancellation, eligibility on return, error recovery, and unsubscribe on exit. Never test with real charges. Record entry point, tier in fen, entitlements, simulated coverage, and unverified device behavior.

## Adapt Steam releases

Only for `steam-windows` or `steam-macos`, read the [GameSteam guide](../../Templates/SDK/GameSteam/README.md), [staging script](../../Templates/SDK/GameSteam/steam_release.py) and [entry point](../../Templates/SDK/GameSteam/tool/steam_main.dart.in). Leave ordinary desktop, web and mobile releases on their original paths.

1. **Identify the AppID.** Use the game's confirmed decimal Steam AppID on both systems. Ask if missing. Use Spacewar 480 only for explicitly requested tests. Never infer it from the project slug, package ID or example. Packaging alone does not authorize achievement writes, payments, publication or Steam account changes.
2. **Check the host.** On Windows x64 set `STEAM_API_DLL` to the official win64 `steam_api64.dll` and check SignTool and the signing identity. On macOS check Xcode, CocoaPods and the Developer ID Application identity. Confirm the game has a desktop runner and a compatible `lib/main.dart`. For an archived game, use a separate workspace with its directory copied to `project/` and preserve local dependencies and the manifest.
3. **Build from the repository root.** Run section 4 with `--platform steam-windows --steam-app-id <id>` or `--platform steam-macos --steam-app-id <id>`. For a separate workspace add `--project-root "$PROJECT_ROOT" --workspace <root> --output-dir "$PROJECT_ROOT/Releases"`. The script stages GameSteam and its launcher only in the temporary copy. Keep any game-specific work in a separate release copy. Check existing startup code for conflicting AppIDs, custom bindings, zones or duplicate initialization. Reuse the same session. Never overwrite game code or shared templates to force integration.
4. **Verify.** Confirm the signed EXE, plugin, DLL and data in the Windows ZIP or the signed macOS bundle, embedded dylib and Steam entitlements. Exclude `steam_appid.txt`. Report the selected AppID, output, signature and remaining verification. For runtime verification with a logged-in Steam client, check the `GAME_STEAM` diagnostic against the requested ID, connection and online state, then confirm game startup and exit. Report untested hosts and client checks separately. Apple notarization and SteamPipe upload are outside this skill.

## 4. Build and deliver

Run from the repository root. Choose **one** command for the selected mode, substituting the requested platform, confirmed addresses and workspace. Append the platform-specific options above (including Steam AppID). For any separate copy use `--project-root "$PROJECT_ROOT" --workspace <root> --output-dir "$PROJECT_ROOT/Releases"`.

```sh
P="$S/../.venv/bin/python"
# Enabled, using example addresses
"$P" -B "$S/scripts/release_game.py" --project-root "$PROJECT_ROOT" --platform android --network on \
  --gamenet-signal 'https://signal.example.com/' --gamenet-stun 'stun:stun.example.com:3478'

# Disabled, after preparing the offline copy
"$P" -B "$S/scripts/release_game.py" --project-root "$PROJECT_ROOT" --platform android --network off \
  --workspace "$PROJECT_ROOT/Tools/Agent/release-android" --output-dir "$PROJECT_ROOT/Releases"
```

Direct terminal use prompts for omitted platform, network mode and applicable addresses. The workspace root contains `project/`. With `--network on`, pass only `GAMENET_SIGNAL` and `GAMENET_STUN` as network Dart defines. GameNet handles fallback without a separate build option. With `--network off`, omit both addresses. Record the selected mode, applicable endpoints, source adaptations and verification results with each delivery.

AppID 480 uses the dedicated platform directory `steam-windows-test` or `steam-macos-test`. Label these packages as test-only. Save each successful build separately in `Releases/<projectSlug>/<platform>/<timestamp>/` at the repository root. Use the manifest's `projectSlug` or the supplied `--project-slug`. The script defaults to `Releases/` in the workspace. For a separate release copy, pass `--output-dir Releases` from the repository root to retain outputs in the repository. Honor a requested alternative location with the same nested structure.

Check this run's outputs before delivery. Native targets require an APK, IPA, .app, or Windows ZIP named with the full package ID. Toy requires `web/index.html`, matching assets, and `<package-name>.zip`. Report the platform, full package name, signing status, and absolute output paths, including both web directory and ZIP for Toy. On failure, identify the failed step and missing items. Never cite old packages. This skill builds locally only. It does not install, publish to GameHub, archive, or replace the working project.

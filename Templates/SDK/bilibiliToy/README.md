# Bilibili Toy release integration

[简体中文](README.zh-CN.md)

[release-game](../../../Skills/release-game/SKILL.md) reads this directory only when packaging Toy builds. It contains SakuraGame integration code. The [web bridge](assets/toy-safe-area.js) loads the official SDK asynchronously at runtime. See the [Toy SDK safe area guide](https://www.bilibili.com/toy/publish/sdk#safe-area) for platform interfaces.

## Integrate the game foreground

1. Use [example/main.dart](example/main.dart) as a reference in a separate release copy. The example is a demonstration designed for a Flutter app's `lib/main.dart`. To run it standalone, under the app's `dependencies` declare `material_ui: ^1.13.0`. For game integration keep the real entry point and import [toy/safe_area.dart](lib/toy/safe_area.dart) by relative path in files using foreground widgets.
2. Keep fullscreen backgrounds, 3D cameras, fullscreen overlays and world effects outside. Wrap menus, guides, dialogs, HUD, virtual buttons and joysticks with `ToySafeArea(builder: (context, insets) => ...)`. It already removes all four insets. Use actual `LayoutBuilder` constraints inside without adding margins again. Scale logical canvases uniformly to fit the available width and height.
3. Use local touch coordinates for Flutter controls. For raw DOM coordinates subtract the top-left offset, then divide by UI scale. Apply the same transform for drawing and hit testing. Compute fullscreen camera projections, crosshairs and world markers in the full viewport before converting to local coordinates. Recalculate on orientation or inset changes.

The [packaging script](toy_web.py) copies [lib/toy/](lib/toy/) into the same directory in the temporary Flutter app. For analysis or debugging before building, copy the directory to a separate release copy. Debug web builds with `--dart-define=BILIBILI_TOY=true` and verify the bridge in the script-generated web package. Exclude shared files from game patches.

## Required input safety

Every Toy build must include [checkInputSafety](https://www.bilibili.com/toy/publish/sdk#api-checkinputsafety). Packaging stages [ToyText](lib/toy/text.dart) and verifies the web bridge. After loading the SDK, the bridge probes `toy.isSupport('checkInputSafety')`. No extra initialization is needed. Games without free text stop here. Never add placeholder submissions or input fields to satisfy this requirement. A capability probe cannot approve content or change the platform watermark.

For games accepting free text, review every submission path including chat, comments, paste and custom input controls. Call `ToyText.checkInputSafety` before saving, sharing or forwarding player text. Disable duplicate submissions while waiting and use exactly the checked value. Check edited text again. See [_TextDemo](example/main.dart).

```dart
import 'toy/text.dart';

Future<String> submitNote(String value, Future<void> Function(String) save) async {
  final text = value.trim();
  if (text.isEmpty) return 'Enter a note';
  try {
    final result = await ToyText.checkInputSafety(text: text, scene: 'note.send');
    if (result == ToyInputSafety.rejected) return 'Please edit your note';
    if (!result.passed) return 'Unable to check. Try again later';
  } on ArgumentError {
    return 'Please shorten your note';
  } on ToyTextException catch (e) {
    return e.type == 'not_logged_in' ? 'Sign in first' : 'Unable to check. Try again later';
  }
  await save(text);
  return 'Saved';
}
```

- Send 1–16384 UTF-8 bytes in `text`. The optional `scene` accepts 1–64 characters from `A-Za-z0-9_.:-`. Combine fields from one submission where possible. Avoid per-keystroke checks, polling and automatic retries.
- Only `status == 'ok'` with `passed == true` grants approval. Request edits on rejection. Keep drafts and block submission on unavailable or malformed results, missing SDK, login errors or rate limits (`307044`). Keep other gameplay available. Query support via `ToyText.supportsInputSafety()`.

## Optional AI chat

For [llmChat](https://www.bilibili.com/toy/publish/sdk#api-llmchat), the creator configures credentials, enables the Toy and sets quotas under AI 接口 in the publishing dashboard. The creator pays for requests. Keep credentials out of the game. Players must sign in. Author previews cannot use chat. `ToyText.supportsChat()` checks API availability only.

- After an explicit chat action and approval of new player text, call `ToyText.llmChat(messages: [(role: ToyChatRole.user, content: text)], maxTokens: 128)`. The method accepts the whole conversation and does not repeat the input check. Supply 1–50 nonblank messages from `system`, `user` or `assistant`, including at least one user message. Combined content must fit 20000 UTF-16 code units. Optional limits are 1–2048 for `maxTokens` and 0–2 for `temperature`.
- The non-streaming `ToyChatReply` contains `content`, `finishReason`, `usage.inputTokens` and `usage.outputTokens`. The platform checks incoming messages. Constrain and review generated output in the game.
- Invalid parameters throw `ArgumentError`. Platform failures use `ToyTextException` with `type`, `code`, `message` and `llmCode`. Handle `no_credential`, `not_login`, `rate_limited`, `up_quota_exceeded` and `content_rejected`. Avoid automatic paid retries and logging player text.

## Check follows and video interactions

Import [toy/interaction.dart](lib/toy/interaction.dart) in the separate Toy release copy when requested. The bridge shares the existing SDK load. Both methods are read-only and run only on demand. They require login and do not open a user data consent dialog. Use the Bilibili app or desktop web. External mobile browsers return `unsupported`.

- [`ToyInteraction.getAuthorRelation()`](https://www.bilibili.com/toy/publish/sdk#api-getauthorrelation) returns `ToyAuthorRelation` for the **current Toy creator**. Only `status == 'ok'` provides `data` with `isFollowing`, `isAuthor`, `isOldFan`, `hasFanMedal` and `isCharging`. Optional fields are `followTime`, `fanMedalName`, `fanMedalLevel` and `isFanMedalActive`. For a monthly price threshold use [ToyCharge](#integrate-creator-support).
- [`ToyInteraction.getVideoUserActions`](https://www.bilibili.com/toy/publish/sdk#api-getvideouseractions) checks the creator's videos, including collaborations. Pass exactly one list of 1–50 entries, either `aids: [aid]` or `videos: [ToyVideoRef.bvid(bvid), ToyVideoRef.aid(aid)]`. Use positive JS-safe integers and case-sensitive BV IDs. Invalid arguments throw `ArgumentError` before any call.
- `ToyVideoUserActions` contains the overall `status` and immutable `items`. For `ok` or `partial`, match each item by `aid` or `bvid` since the SDK can merge duplicates. The optional `ref` echoes a requested video reference. Only an item's own `ok` supplies `liked`, `coinCount` and `favorited`. Failed items retain their status, such as `author_mismatch`, `video_not_found` or `video_invisible`, with null actions. Other overall statuses yield an empty list.

Treat `false` as unmet and `null` as unknown. Handle `unauthorized`, `denied`, `unsupported` and unavailable hosts separately. `ToyInteractionException` preserves `type`, `code` and `message` for SDK failures, including rate limit code `307044`. Missing bridges and non-Toy builds throw `unavailable`. Malformed query responses throw `invalid_response`.

### Open profiles and videos and unlock on return

For navigation alone, use `ToyInteraction.openSpace(mid: mid)` or `ToyInteraction.openVideo(bvid: bvid)`. Both call [toy.navigate](https://www.bilibili.com/toy/publish/sdk#api-navigate). Pass a decimal UID string or a case-sensitive BV ID. Full URLs and other invalid arguments throw `ArgumentError`. Call directly from the tap handler before any `await`. If the SDK is still loading, invite a new tap later. A successful request only confirms navigation was accepted. Players choose whether to follow or like.

Use [ToyInteractionUnlock](lib/toy/interaction_unlock.dart) to recheck on return. The default requires following the current Toy creator. This example also requires liking a video the creator published or co-authored. For likes alone, set both `requireFollow: false` and `likeBvid`.

```dart
import 'toy/interaction.dart';

ToyInteractionUnlock createBonus({
  required String bvid,
  required bool saved,
  required void Function() grantOnce,
  required void Function() redraw,
}) => ToyInteractionUnlock(
  likeBvid: bvid,
  initiallyUnlocked: saved,
  onUnlock: grantOnce,
  onChanged: redraw,
);
```

1. Create `bonus` once in `initState`. Bind the follow button to `() => bonus.openSpace(mid: mid)` with the current Toy creator's UID. Bind the like button to `bonus.openVideo`, which uses the same BV ID as the check. Use `onChanged` to display `busy`, `following`, `liked` and `error`.
2. When the page becomes visible after being hidden or returns from the browser cache after navigation, the controller checks the required conditions once. Only successful checks with all required values explicitly `true` in that round trigger `onUnlock`. Keep a manual button bound to `bonus.check` for missing return events, page recreation or delayed updates. Avoid polling and automatic retries.
3. Each instance unlocks at most once. Persist the grant once per player and reward ID and restore it via `initiallyUnlocked`. Call `bonus.dispose()` on teardown or when changing players or rules to stop listening and ignore late responses. Preserve progress and keep basic content playable without interaction per the [Toy FAQ](https://www.bilibili.com/opus/1241171666570051585). Client checks are suitable for optional extras only.

The [Flutter example](example/main.dart) checks following alone by default and keeps its reward in memory. Build it with `--dart-define=TOY_DEMO_MID=<creator-UID>` to enable the profile button and `--dart-define=TOY_DEMO_BVID=<creator-BV-ID>` to add the video button and like condition.

## Integrate leaderboards

In the separate release copy's `lib/main.dart` import `toy/leaderboard.dart`. Leaderboards and safe areas share one SDK. The packaging script copies the [Dart interface](lib/toy/leaderboard.dart) and embeds the bridge. The game defines scoring and UI and must submit scores explicitly. Run the [example](example/main.dart) for the top ten and personal rank.

| ToyLeaderboard method | Result and purpose |
| --- | --- |
| `submitScore(score: finalScore)` | Return the all-time best after the platform merges this round's score. Login is required. On first submission the platform confirms user data. |
| `getRankList(limit: 10)` | Return `List<ToyRankItem>` with `rank`, `score`, `nickname` and `avatar` per item. Guests can read it. |
| `getRankInfo(limit: 10)` | Return `list` and the unique participant count `total` for the period. Guests can read it. Older hosts fall back to a regular list with `total` set to `null`. |
| `getMyRank()` | Return `ranked`, `rank` and `score`. Requires login. Check `ranked` for inclusion. Zero and negative scores are valid. |
| `clearScore(boards: [1, 3])` | **Clear your scores for every period on the selected boards.** Requires login and an explicit nonempty list of boards. |

- `board` defaults to 1 and accepts 1–5. All three queries accept `period`, defaulting to `ToyRankPeriod.all` with alternatives `month`, `week` and `day`. Set `limit` to 1–100 or let the platform choose.
- Submit one absolute integer score from -16777216 to 16777215 at round end. Higher scores rank first and earlier submissions win ties. Fetch only on opening or manual refresh. Reuse results and avoid polling, automatic retries and calls in `build()`.
- Invalid arguments throw `ArgumentError` (including `RangeError`). Catch `ToyRankException` for platform failures and read `type`, `code` and `message`. Code `307044` indicates rate limiting. Suggest trying again later. For non-Toy builds, missing bridges or SDK load failures, `type` is `unavailable`. Keep local results available.

```dart
import 'toy/leaderboard.dart';

// Call from the results event so network failures cannot disrupt local results.
Future<int?> uploadResult(int finalScore) async {
  try {
    return await ToyLeaderboard.submitScore(board: 1, score: finalScore);
  } on ToyRankException {
    return null;
  }
}

// Call when opening weekly rankings. Fetch personal rank separately so guests can browse.
Future<List<ToyRankItem>> weeklyTopTen() => ToyLeaderboard.getRankList(
  board: 1,
  period: ToyRankPeriod.week,
  limit: 10,
);
```

[Official leaderboard documentation](https://www.bilibili.com/toy/publish/sdk#api-submitscore) · [Request frequency recommendations](https://github.com/bilibili/toy/blob/main/skills/toy/references/content-checklist.md)

## Integrate creator support

Only on explicit user request, import [`toy/charge.dart`](lib/toy/charge.dart) in the separate Toy release copy. Packaging shares one SDK load with safe areas and leaderboards. Queries, subscriptions and checkout require explicit calls. See the [Flutter example](example/main.dart) and its `_ChargeDemo`. The sample 600 fen is for demonstration. Use the user-specified tier.

| ToyCharge method | Purpose |
| --- | --- |
| [`getChargeUnlock(minPrice: price)`](https://www.bilibili.com/toy/publish/sdk#api-getchargeunlock) | Query the player's monthly support tier for this Toy creator and return `ToyChargeUnlock`. |
| [`onChargeUnlockChange(listener)`](https://www.bilibili.com/toy/publish/sdk#api-onchargeunlockchange) | Subscribe after the first query. Callbacks use the query result type. Save the returned cancellation function and call it on exit. Offer manual refresh if it returns `null`. |
| [`openChargePanel(minPrice: price)`](https://www.bilibili.com/toy/publish/sdk#api-openchargepanel) | Open platform checkout directly in a player click handler. Completion indicates checkout opened and supplies no payment receipt. |

- `minPrice` is an integer amount in fen from 1 to 1,000,000. Out-of-range values throw `RangeError`. For example, pass 1200 for 12 yuan. Keep displayed price, query threshold and preselected checkout tier consistent.
- Only when `status == 'ok'` does `unlocked` have a Boolean value. `true` means the threshold is met and `false` means it is unmet. Otherwise the value is `null`. In that case neither grant benefits nor prompt another payment. Distinguish `unauthorized` (signed out), `denied` (permission denied), `unsupported` (including preview environments) and service failures.
- Prevent double clicks and call checkout directly without awaiting a query. On page visibility restoration the SDK rechecks the **most recently queried tier** and calls back only on state changes. Use separate benefit callbacks per tier. Unsubscribe before switching, serialize queries and resubscribe for the current tier. Update UI locally without polling or full-page reloads.
- Catch `ToyChargeException` and retain `type`, `code` and `message`. Non-Toy builds or missing bridges report `unavailable`. Rate limiting uses `307044`. Keep basic gameplay available and suggest retrying later as appropriate. Client state supports display and in-game decisions only. Never rely on it as a trusted transaction record.

## Runtime and build checks

- At startup the bridge reads `getContainerState()` and subscribes via `onContainerChange`. It unsubscribes on `pagehide` and reconnects after `pageshow`. All four insets use CSS pixels and zero is valid. No further capsule height subtraction or DPR division is needed. If the SDK is unavailable, fall back to Flutter's `MediaQuery.padding`.
- Packaging checks for duplicate SDK imports and missing bridge references in compiled output. It handles subdirectory asset paths, entry size and Flutter Scene shader extensions and indexes.
- Run these regression tests from the repository root.

```sh
python3 -B -m unittest discover -s Templates/SDK/bilibiliToy/tests
dart --enable-asserts Templates/SDK/bilibiliToy/tests/text_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/interaction_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/leaderboard_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/charge_test.dart
node --test Templates/SDK/bilibiliToy/tests/*.test.mjs
```

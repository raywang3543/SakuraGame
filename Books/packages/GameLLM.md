# GameLLM model integration

GameLLM provides model settings, text generation and function calls for Flutter games. The Dart package is `game_llm`. [Package guide](../../Templates/project/packages/GameLLM/README.md) · [Public entry point](../../Templates/project/packages/GameLLM/lib/game_llm.dart)

Include one optional row in the plugin plan alongside the game's other packages.

| Package | Purpose | Dependencies |
| --- | --- | --- |
| game_llm (directory GameLLM) | Player-managed model profiles and inference | No local dependencies |

Add `packages/GameLLM` to the Dart workspace and declare a path dependency from the game to `../packages/GameLLM`. Import `package:game_llm/game_llm.dart`. The internal `lib/src/client/` folder is part of the same package. Enable Material icons in the host. The plugin uses `material_ui` directly and relies on default text fonts.

## Public interfaces

| Entry | Behavior |
| --- | --- |
| `GameLLM(id:, storage:, encryptionKey:, migratePlaintext:, modelLoader:)` | Own one instance per profile. All parameters are optional. `LlmApiConfig` remains an alias. |
| `GameLLMOverview(config: llm)` | Embeddable Model Connect page with a masked summary, editor buttons, reload, providers and sample code. |
| `show(context)`, `showSimple(context)` | Edit all settings or just provider and credential. Both share one pending result. |
| `current()`, `getConfiguration(id: ...)` | Read the instance profile or a named snapshot. Omitted getter IDs select `common`. |
| `profile.createClient()` | Configure authentication, model, HTTP endpoint, tools, reasoning and search. |
| `profile.applyRequestParameters(body)` | Merge settings into a copy for hosts that send their own HTTP requests. |
| `LlmClient.start`, `continueWith`, `close` | Send one turn, resume after tools, and release resources. Injected HTTP clients remain caller-owned. |

## Game integration

```dart
import 'package:game_llm/game_llm.dart';

Future<String?> generateLine(GameLLM llm, String prompt) async {
  final profile = await llm.current();
  if (profile == null) return null;
  final client = profile.createClient();
  try {
    final answer = await client.start(
      LlmRequest(messages: [LlmMessage.user(prompt)], maxOutputTokens: 1024),
    );
    if (answer.stopReason != LlmStopReason.completed) return null;
    return answer.text;
  } finally {
    client.close();
  }
}
```

Handle read and network failures in the host. Use a local fallback when the player has no profile. Model discovery requires an explicit action and supports manual entry when browser access fails. Supported combinations may enable metered search by default. Browser requests depend on the provider's CORS policy. [Provider routes](../../Templates/project/packages/GameLLM/lib/src/provider.dart) · [Search support](../../Templates/project/packages/GameLLM/lib/src/web_search.dart)

Only execute registered functions when the stop reason is `toolCalls`. Validate non-null arguments with the tool schema and game rules before acting. Return one result per call ID in the same client. Set a turn budget and guard side effects against duplicate execution. Each continuation is single-use, including after a failed submission. The client defaults to 90 seconds and 2 MiB per response. Use `LlmCancellationToken` to cancel a pending request.

Use separate storage keys for games sharing a browser origin. The default stores plaintext v5 records. Optional AES-256-GCM protects the API key with a host-supplied key. The game must retain that key externally. Use HTTPS or localhost. Never ship developer credentials in Flutter assets or client code.

## Verification

In the host game, open both configuration dialogs. Check that saving updates the selected profile and cancelling leaves the saved settings unchanged.

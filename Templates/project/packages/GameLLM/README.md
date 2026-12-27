# GameLLM

[简体中文](README.zh-CN.md) · [Integration guide](../../../../Books/packages/GameLLM.md)

A single Flutter workspace package for Model Connect profiles, configuration dialogs, model discovery, non-streaming text generation and function calls. The public entry point is `package:game_llm/game_llm.dart`. No additional local package is required.

Copy this directory to `project/packages/GameLLM`. Include `packages/GameLLM` in the workspace and set `resolution: workspace` in the game. Merge these entries into `project/game/pubspec.yaml`.

```yaml
dependencies:
  game_llm:
    path: ../packages/GameLLM
flutter:
  uses-material-design: true
```

Run `flutter pub get` in the game directory. Keep the instance across rebuilds. Use a unique storage key per game on shared origins.

```dart
import 'package:game_llm/game_llm.dart';

final llm = GameLLM(
  id: 'npc',
  storage: const LocalLlmConfigStorage(storageKey: 'my-game.llm.v5'),
);
```

- Use `GameLLMOverview(config: llm)` for the demo page or call `llm.show(context)` and `llm.showSimple(context)` below a MaterialApp. Both return the saved configuration or null on cancellation.
- Read the selected profile with `await llm.current()`. The original Model Connect getters default to `common`. Pass an explicit ID to select another record.
- Call `profile.createClient()` and close the client after use. The host validates and runs tools.
- Storage is plaintext by default. Supply a host-managed Base64-encoded 32-byte encryption key to protect the API key at rest. Never embed developer credentials in a web build. A namespace separates records but offers no isolation against other scripts on the origin.
- The interface uses default text fonts.

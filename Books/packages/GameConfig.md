# GameConfig configuration plugin

GameConfig loads handwritten JSON from Flutter assets into a reusable read-only snapshot for 2D and 3D games. The package name is `game_config`. Use it for general settings and level or character tables. The game validates field types, ranges and cross-table references. [Package guide](../../Templates/project/packages/GameConfig/README.md) · [Configuration tool guide](../../Skills/implement-game/references/config.md)

## Features

- **Discover bundled configuration.** By default, enumerate Flutter `AssetManifest` entries under `packages/game_config/assets/configs/` ending in `.json`. Use extensionless relative paths as names, so `levels/first.json` becomes `levels/first`. Each segment allows only English letters, digits, underscores and hyphens. Duplicate checks ignore case.
- **Load atomically.** Validate all names, then read files concurrently. Each root must be an object or array. The snapshot and all nested objects and arrays are read-only. Replace the snapshot only after every file loads, parses and validates. A failed reload leaves the previous snapshot readable.
- **Use custom sources.** The default is `rootBundle`. Pass another `AssetBundle` or inject file enumeration and JSON loading functions. Custom loaders return decoded objects or arrays with JSON-compatible nested values and finite numbers.
- **Generate asset declarations.** Store configuration in `packages/GameConfig/assets/configs/` in the generated project. Run `Skills/.venv/bin/python -B Skills/implement-game/scripts/prepare_config.py --project <flutter-project-path>` to validate JSON, check duplicate keys and update the `CONFIG ASSETS` section of the package manifest. Rebuild or rerun the app to bundle new files. `reload()` rereads the current bundle. [Loader source](../../Templates/project/packages/GameConfig/lib/src/game_config.dart) · [Packaging script](../../Skills/implement-game/scripts/prepare_config.py)

## Public API

Import `package:game_config/game_config.dart`.

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `ConfigFileLister` | `Future<List<String>> Function()` | List all configuration names as extensionless relative paths. |
| `ConfigJsonLoader` | `Future<Object?> Function(String name)` | Return the decoded JSON root by name. |
| `GameConfig` | `GameConfig({ConfigJsonLoader? loader, ConfigFileLister? files, AssetBundle? bundle})` | Create a configuration container. Default readers and enumerators use `bundle`, falling back to `rootBundle`. |
| `GameConfig` | `Future<void> load()`, `Future<void> reload()` | `load()` completes immediately if a snapshot exists. Initial loads and concurrent reloads share pending reads. Call `reload()` explicitly to refresh. |
| `GameConfig` | `bool isLoaded`, `Map<String, Object?> data` | Check for a successful load or get the full snapshot. Reading `data` before the first success throws `StateError`. |
| `GameConfig` | `Object? operator [](String name)` | Get a named root object or array. Missing names throw `StateError`. |
| `GameConfig` | `Map<String, Object?> object(String name)` | Read an object configuration. A mismatched root throws `FormatException`. |
| `GameConfig` | `List<Map<String, Object?>> records(String name)` | Read an array of objects. The root must be an array and each item an object. Mismatches throw `FormatException`. |

## Integration example

Read the bundled `game.json` and `levels/index.json` after Flutter app initialization.

```dart
import 'package:flutter/widgets.dart';
import 'package:game_config/game_config.dart';

Future<void> readGameConfig() async {
  WidgetsFlutterBinding.ensureInitialized();
  final config = GameConfig();
  await config.load();

  final game = config.object('game');
  final levels = config.records('levels/index');
  debugPrint('${game['title']} · ${levels.length} levels');
}
```

## Directory structure

```text
Templates/project/packages/GameConfig/
├── README.md
├── analysis_options.yaml
├── assets/
│   └── configs/
│       └── .gitkeep
├── lib/
│   ├── game_config.dart
│   └── src/
│       └── game_config.dart
└── pubspec.yaml
```

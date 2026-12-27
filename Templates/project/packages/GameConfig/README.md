# GameConfig

[简体中文](README.zh-CN.md)

The standalone Flutter package `game_config` loads handwritten game JSON. Add it to `project/game/` through the workspace. The engine has no dependency on this package.

- `assets/configs/` holds editable JSON files and subdirectories. The template contains no game-specific settings.
- `lib/src/game_config.dart` discovers JSON in the Flutter asset manifest, loads files concurrently, provides read-only snapshots and recovers from failures.

```dart
import 'package:game_config/game_config.dart';

WidgetsFlutterBinding.ensureInitialized();
final config = GameConfig();
await config.load();
// If game.json contains an object
// final game = config.object('game');
// final speed = (game['speed'] as num).toDouble();
// If levels.json contains an array of objects
// final levels = config.records('levels');
```

Each file must contain an object or array. Its name is the relative path without `.json`. Use `config.data` for the entire snapshot and `config[name]` for an individual entry. Validate fields, ranges, IDs and relationships in game-specific Dart code. No domain types are generated.

After editing project JSON, run `Skills/.venv/bin/python -B Skills/implement-game/scripts/prepare_config.py --project project` from the repository root to validate it and update the CONFIG ASSETS section of the pubspec. Run `flutter pub get` and restart the game. The tool leaves JSON intact. Template changes apply only to future projects.

`reload()` replaces the immutable snapshot only on complete success. Failure preserves the previous snapshot. Reloading reads bundled JSON without watching disk or updating published assets. Use `GameConfig(loader: ..., files: ...)` for custom sources or `bundle:` for another asset bundle.

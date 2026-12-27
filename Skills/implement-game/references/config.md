# JSON game configuration and asset registration

Both 2D and 3D use the `GameConfig` Flutter package. Create or edit JSON in `project/configs/` and mirror relative subdirectories into `project/packages/GameConfig/assets/configs/`. The game reads and ships the plugin copies. Run the tool with the [shared Python interpreter](../../README.md#shared-python-environment).

## Configuration conventions

- Each file must have an object or array root. Use standard JSON. Reject comments, duplicate keys, NaN, and Infinity.
- Use only English letters, digits, underscores, and hyphens in names. Require the `.json` extension and case-insensitive path uniqueness.
- Subdirectories are supported. For example, `levels/first.json` loads under the name `levels/first`.
- Validate required fields, ranges, record IDs, and cross-table references in the game. The generic loader performs no implicit conversions or reference resolution.

For example, create `project/configs/game.json` and copy it to `project/packages/GameConfig/assets/configs/game.json`.

```json
{
  "title": "My Game",
  "player": {"speed": 4.5, "lives": 3}
}
```

## Validation and asset declarations

Run from the repository root.

```bash
P="$S/../.venv/bin/python"
"$P" -B "$S/scripts/prepare_config.py" --project "$PROJECT_ROOT/project"
"$P" -B "$S/scripts/prepare_config.py" --project /path/to/flutter-workspace
```

The script validates all JSON before atomically updating the CONFIG ASSETS section in `packages/GameConfig/pubspec.yaml` so Flutter bundles subdirectories. It leaves JSON untouched and generates neither a configuration index nor typed code. Validation failures preserve existing declarations. Rerun after deletions to remove obsolete subdirectory declarations.

After adding, removing, or editing JSON, sync changes to the plugin before running the script. Run `flutter pub get` at the project root and restart the app. Even content changes require a rerun or rebuild. `reload()` rereads assets from the running bundle only. It never watches disk or updates a deployed site automatically.

```dart
import 'package:game_config/game_config.dart';

WidgetsFlutterBinding.ensureInitialized();
final config = GameConfig();
await config.load();
final game = config.object('game');
final title = game['title'] as String;
// Array of objects: config.records('levels')
// Any object or array: config['game']
// All configuration: config.data
```

Flutter's asset manifest provides names without a manual index. Snapshots and nested collections are read-only. Concurrent load/reload requests coalesce. Replace the snapshot only after complete success and retain the previous one on failure. Missing files and root types incompatible with object/records raise errors. Use `GameConfig(loader: ..., files: ...)` for custom sources or `bundle:` for a Flutter AssetBundle.

## Verification

Verify valid and invalid JSON, nested paths, and declaration updates in an isolated workspace. Confirm failures leave existing declarations intact.

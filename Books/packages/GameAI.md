# GameAI behavior tree plugin

GameAI runs behavior trees for NPCs, enemies and other autonomous characters. The pure Dart package `game_ai` depends on `behavior_tree`. Flame and Flutter Scene can share a tree definition. Each host advances its tree in its update callback. Game-registered nodes implement movement, perception and combat. [Public entry point](../../Templates/project/packages/GameAI/lib/game_ai.dart)

## Features

- **Import editor JSON.** Load a single Behavior3 tree or a project. Projects default to their sole tree or, for multiple trees, the exported `selectedTree`. Supply `treeId` to choose another. Parsing walks from the root, checking missing references, cycles, repeated references and child counts for known categories. Tree templates override same-name project templates. Node properties override template properties.
- **Run each character independently.** Reuse a definition to create fresh nodes and, by default, a new blackboard per instance. Register factories by exported `name`. They receive read-only properties, the blackboard and children in export order. A matching factory can override a built-in node. Instantiation throws `FormatException` for unknown nodes without a factory.
- **Advance per frame.** Call `tick()` for one root update. The default clock is a monotonic stopwatch. Supply elapsed game time to pause timed nodes with the game. If a reactive parent skips a running branch, its execution state resets on reentry. Explicit `reset()` resets nodes and counters while preserving blackboard contents. [Import and instantiation](../../Templates/project/packages/GameAI/lib/src/behavior3_tree.dart) · [Execution](../../Templates/project/packages/GameAI/lib/src/game_behavior_tree.dart)

### Built-in Behavior3 nodes

| Category | Exported names | Execution |
| --- | --- | --- |
| Composite | `Sequence`, `Priority` | Run in sequence or select by descending priority. Priority maps to Dart's `Selector`. |
| Memory composite | `MemSequence`, `MemPriority` | Resume the running child next frame. Start over after the composite reaches a final result. |
| Decorator | `Inverter`, `Limiter` | Inverter swaps success and failure. Limiter counts completions and fails once it reaches `maxLoop` (default 1). |
| Decorator | `MaxTime` | Reset the child and fail when it runs longer than `maxTime` milliseconds (default 0). |
| Repeat | `Repeater`, `RepeatUntilFailure`, `RepeatUntilSuccess` | Advance at most one attempt per tick. Stop on the specified outcome or at `maxLoop`. The default `-1` means unlimited. |
| Leaf | `Succeeder`, `Failer`, `Runner`, `Wait`, `Error` | The first three return success, failure and running respectively. Wait delays for `milliseconds` milliseconds (default 0). Error throws a `StateError` with the node ID. |

[Built-in node source](../../Templates/project/packages/GameAI/lib/src/behavior3_nodes.dart)

## Public API

Import `package:game_ai/game_ai.dart`.

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `Behavior3TreeDefinition` | `parse(String json, {String? treeId})` | Create an immutable definition from a JSON string. |
| `Behavior3TreeDefinition` | `load(String path, {required Future<String> Function(String path) readText, String? treeId})` | Load and parse text with a caller-supplied reader for Flutter assets or other sources. |
| `Behavior3TreeDefinition` | `instantiate({Map<String, Behavior3NodeFactory> customNodes = const {}, Blackboard? blackboard, Duration Function()? elapsed})` → `GameBehaviorTree` | Create one character's instance using the supplied blackboard if present. Use a monotonic clock. |
| `Behavior3NodeFactory` | `BaseNode Function(Behavior3NodeContext node)` | Create a fresh runtime node on each call. Composite and decorator nodes can use `node.children`. |
| `Behavior3NodeContext` | `id`, `name`, `properties`, `children`, `blackboard` | Supply the factory with node identity, merged properties, instantiated children and the character's blackboard. |
| `GameBehaviorTree` | `GameBehaviorTree({required BaseNode root, Blackboard? blackboard})` | Wrap a handwritten Dart root so its subtree can access the tree's blackboard. |
| `GameBehaviorTree` | `tick()`, `status`, `blackboard`, `reset()` | Advance and return root status, read status or the blackboard, or reset execution. Wait for unfinished `AsyncTask` work before a manual reset. |

The entry point also re-exports these `behavior_tree` types.

| Type | Purpose |
| --- | --- |
| `BaseNode`, `NodeInterface` | Build custom nodes, read or update `status` and implement `tick()` and `reset()`. |
| `NodeStatus` | `notStarted`, `running`, `success`, `failure`. |
| `Blackboard`, `BlackboardProvider` | Shared tree state and provider contract. The blackboard supports `get<T>()`, `set<T>()`, `has()`, `remove()`, `clear()`, `copy()` and key and count queries. |
| `Task`, `TaskCallback` | Run synchronous actions and return `NodeStatus` directly. |
| `Condition`, `ConditionCallback` | Map a Boolean to success or failure. |
| `AsyncTask`, `AsyncTaskCallback` | Run tasks returning `Future<NodeStatus>` and report `running` while waiting. |
| `Sequence`, `Selector`, `Inverter`, `Limiter` | Define sequences, selectors, inversion and tick limits in Dart. Dart's `Limiter` counts ticks. Its imported counterpart counts completions. |

## Integration example

Place exported Behavior3 JSON in [GameAI's `assets/AI/` directory](../../Templates/project/packages/GameAI/assets/AI/). For `patrol.json`, edit the Flutter app's `pubspec.yaml` to include `packages/game_ai/assets/AI/patrol.json` under `flutter.assets`, then read with `rootBundle.loadString`.

```dart
import 'package:flutter/services.dart';
import 'package:game_ai/game_ai.dart';

Future<Behavior3TreeDefinition> loadPatrolDefinition() =>
    Behavior3TreeDefinition.load(
      'packages/game_ai/assets/AI/patrol.json',
      readText: rootBundle.loadString,
    );

GameBehaviorTree makePatrolTree(
  Behavior3TreeDefinition definition,
  NodeStatus Function() updatePatrol,
  Duration Function() gameTime,
) =>
    definition.instantiate(
      customNodes: {'Patrol': (_) => Task(updatePatrol)},
      elapsed: gameTime,
    );
```

Create one tree per character and call `tick()` from Flame's `update(dt)` or `SceneHost.onTick`.

## Directory structure

```text
Templates/project/packages/GameAI/
├── analysis_options.yaml
├── assets/
│   └── AI/
├── lib/
│   ├── game_ai.dart
│   └── src/
│       ├── behavior3_nodes.dart
│       ├── behavior3_tree.dart
│       └── game_behavior_tree.dart
└── pubspec.yaml
```

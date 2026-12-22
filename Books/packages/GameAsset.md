# GameAsset resource plugin

GameAsset provides Flutter games with common asset paths, package loading, image caching, shader management and shared UI themes. The package name is `game_asset`. Flame and Flutter Scene can share directories and references. Each engine interprets sprites, atlases, models, textures and materials. [Public entry point](../../Templates/project/packages/GameAsset/lib/game_asset.dart)

## Features

### Organize and bundle assets

Place assets in `packages/GameAsset/assets/` in the generated project. In the package's `pubspec.yaml`, list regular files under `flutter.assets`, individual Flutter fragment shaders under `flutter.shaders` and font families and weights under `flutter.fonts`. The template supplies placeholder directories. Declarations determine what ships. [Package guide](../../Templates/project/packages/GameAsset/README.md)

| Scope | Categories and directories |
| --- | --- |
| Shared | `sharedImage` → `shared/images`, `audio` → `shared/audio`, `font` → `shared/fonts` |
| 2D | `sprite` → `2d/sprites`, `atlas` → `2d/atlases`, `animation2d` → `2d/animations`, `shader2d` → `2d/shaders` |
| 3D | `model3d` → `3d/models`, `texture3d` → `3d/textures`, `material3d` → `3d/materials` |

`AssetRef` accepts category-relative paths including subdirectories. For example, `AssetRef(AssetCategory.model3d, 'levels/start.glb')` maps to `assets/3d/models/levels/start.glb` in the package and the full Flutter asset key `packages/game_asset/assets/3d/models/levels/start.glb`. Empty segments, `.`, `..`, absolute paths, URIs, backslashes, control characters and `.gitkeep` cause an `ArgumentError`. [Path implementation](../../Templates/project/packages/GameAsset/lib/src/asset_paths.dart)

<a id="2d-materials-and-map-assets"></a>

### 2D animation, materials and map assets

Organize finished SakuraGame assets as shown below. Preserve relative paths when copying from `project/arts/` to `project/packages/GameAsset/assets/`. Reuse existing base image keys.

| Tool | Example output paths | Loading |
| --- | --- | --- |
| [Piskel](../thirdParty/piskel.md) | `2d/atlases/spark/pulse/sheet.png`, `2d/atlases/spark/pulse/sheet.json` | Use `AssetCategory.atlas` for both. Read the PNG with `GameImageCache.load` and JSON with `GameAssets.loadText` as in the [Flame example](engine2d.md#piskel-frame-animation). Keep the ZIP outside the package. |
| [Material2D](../thirdParty/material2d.md) | `2d/sprites/materials/courtyard.png`, `2d/sprites/materials/courtyard_engine2d.png` | Use `AssetCategory.sprite` and load both images with `GameImageCache`. Draw the base as in the [engine2d lighting example](engine2d.md#normal-maps-specular-highlights-and-light-height) and pass the packed texture to `NormalSurface`. |
| [DualGridTiles](../thirdParty/dualgridtiles.md) | `2d/atlases/maps/forest/map.json` | Build the path with `AssetCategory.atlas` and pass the full `bundleKey` to [DualGridAsset.load](engine2d.md#dualgrid-maps). The loader reads individual PNG or lossless WebP files relative to the manifest. |

Merge the files or subdirectories in use into GameAsset's `pubspec.yaml`. Keep existing declarations. The example map key is `packages/game_asset/assets/2d/atlases/maps/forest/map.json`. In directory mode, register each image subdirectory. Omit `decorations/` if there are no decorations. For DualGridTiles ZIP exports, register only the ZIP and pass its asset key.

```yaml
flutter:
  assets:
    - assets/2d/atlases/spark/pulse/
    - assets/2d/sprites/materials/
    - assets/2d/atlases/maps/forest/map.json
    - assets/2d/atlases/maps/forest/tilesets/
    - assets/2d/atlases/maps/forest/decorations/
    - assets/2d/atlases/maps/forest/lighting/
```

### Loading, caching and ownership

- **Read assets.** Load binary data or UTF-8 text from `AssetBundle` or create an `AssetImage` with Flutter resolution variants. Standard read errors include the key and original exception for diagnostics and retries.
- **Decode images.** The cache coalesces concurrent requests by full key and decodes and stores the first frame as a `ui.Image`. Consumers borrow images until cleanup. The cache disposes of late results during cleanup and allows failed loads to retry. Flutter widgets can use `imageProvider()` for Flutter-managed images.
- **Compile and instantiate shaders.** Share programs by key and evict failed loads. Each creation yields a separate shader with independent uniforms, disposed of by its designated `ResourceScope`.
- **Manage scene resources.** `ResourceScope` deduplicates by identity and cleans up synchronously in reverse order. On scene exit, remove node and component references before clearing the scope. Callers manage Flutter Scene model and texture decoding and GameAudio players and sources separately.
- **Unify UI styling.** `GameTheme` provides a dark theme seeded with `0xFF168374` and spacing of 8.0. Supply a registered family name to use package fonts. Flutter handles missing glyphs.

## Public API

Import `package:game_asset/game_asset.dart`.

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `AssetCategory` | Asset categories, `directory`, `isImage` | Query relative directories and image support. Shared images, sprites, atlases and 3D textures set `isImage` to true. |
| `AssetRef` | `AssetRef(category, relativePath)`, `category`, `relativePath`, `packageName`, `packagePath`, `bundleKey` | Validate paths and generate Flutter package asset keys. |
| `GameAssets` | `GameAssets({AssetBundle? bundle})` | Bind a bundle, defaulting to `rootBundle`. |
| `GameAssets` | `Future<ByteData> loadBytes(AssetRef ref)`, `Future<String> loadText(AssetRef ref)` | Read bytes or text by full key. Text reads disable bundle string caching. |
| `GameAssets` | `AssetImage imageProvider(AssetRef ref)` | Create an image provider. The category must support `isImage`. |
| `AssetLoadException` | `const AssetLoadException(String key, Object cause)`, `key`, `cause` | Expose the failed key and underlying cause. |
| `GameImageCache` | `GameImageCache({AssetBundle? bundle})`, `Future<ui.Image> load(AssetRef ref)`, `length` | Decode and cache images using an optional bundle. `length` counts decoded entries. |
| `GameImageCache` | `clear()`, `dispose()` | Dispose of decoded images and invalidate pending results. Reload after `clear()`. Loads after `dispose()` return errors. |
| `ProgramLoader` | `Future<ui.FragmentProgram> Function(String asset)` | Inject a fragment program loader into `ShaderLibrary`. The default is `ui.FragmentProgram.fromAsset`. |
| `ShaderLibrary` | `ShaderLibrary({ProgramLoader? loader})`, `cachedProgramCount`, `clear()` | Manage the program cache. Counts include pending loads. Clearing invalidates pending creation requests. Scopes retain responsibility for shaders already assigned to them. |
| `ShaderLibrary` | `load(String asset)`, `loadAsset(AssetRef ref)` | Get a shared `ui.FragmentProgram` asynchronously. The first method takes a full key, the second a `shader2d` reference. |
| `ShaderLibrary` | `create(String asset, ResourceScope owner)`, `createAsset(AssetRef ref, ResourceScope owner)` | Create an independent `ui.FragmentShader` asynchronously. Verify the cache entry and owner are still valid when loading finishes. |
| `ResourceScope` | `ResourceScope()`, `T own<T extends Object>(T value, void Function(T) release)`, `isDisposed` | Register and return an object. Keep the first registration per instance. After disposal, immediately clean up new objects and throw `StateError`. |
| `ResourceScope` | `dispose()` | Dispose idempotently in reverse order. Continue after exceptions, then rethrow the first with its stack trace. |
| `GameTheme` | `static ThemeData build({String? fontFamily})`, `spacing` | Create a Flutter theme. Supplying a font sets the GameAsset package family. |

## Integration example

```dart
import 'package:flutter/widgets.dart';
import 'package:game_asset/game_asset.dart';

Widget buildPanel(GameAssets assets) {
  final panel = AssetRef(AssetCategory.sharedImage, 'ui/panel.png');
  return Image(image: assets.imageProvider(panel));
}

final gameTheme = GameTheme.build();
```

First add the image above to GameAsset's `flutter.assets`. For Material components, declare `material_ui: ^1.13.0` under the app's `dependencies`. Import `MaterialApp` from `package:material_ui/material_ui.dart` and pass `gameTheme` to its `theme` parameter.

## Directory structure

```text
Templates/project/packages/GameAsset/
├── README.md
├── analysis_options.yaml
├── assets/
│   ├── 2d/
│   │   ├── animations/
│   │   │   └── .gitkeep
│   │   ├── atlases/
│   │   │   └── .gitkeep
│   │   ├── shaders/
│   │   │   └── .gitkeep
│   │   └── sprites/
│   │       └── .gitkeep
│   ├── 3d/
│   │   ├── materials/
│   │   │   └── .gitkeep
│   │   ├── models/
│   │   │   └── .gitkeep
│   │   └── textures/
│   │       └── .gitkeep
│   └── shared/
│       ├── audio/
│       │   └── .gitkeep
│       ├── fonts/
│       │   └── .gitkeep
│       └── images/
│           └── .gitkeep
├── lib/
│   ├── game_asset.dart
│   └── src/
│       ├── asset_paths.dart
│       ├── game_assets.dart
│       ├── game_image_cache.dart
│       ├── resource_scope.dart
│       ├── shader_library.dart
│       └── styles/
│           ├── .gitkeep
│           └── game_theme.dart
└── pubspec.yaml
```

# GameAsset

[简体中文](README.zh-CN.md)

Store shared images, audio, fonts, 2D sprites, atlases, frame animations, fragment shaders, 3D models, textures and materials in the game's `packages/GameAsset/` directory. Keep shared Flutter themes in `lib/src/styles/` and access them through `package:game_asset/game_asset.dart`.

```dart
final assets = GameAssets();
final panel = AssetRef(AssetCategory.sharedImage, 'ui/panel.png');
final panelImage = assets.imageProvider(panel);
final theme = GameTheme.build();
```

`packagePath` is relative to the package. `bundleKey` is the full Flutter package asset key. The root app can also pass that key to libraries accepting Flutter asset paths. `loadBytes(ref)` returns `ByteData` and `loadText(ref)` reads UTF-8. Both support an injected `AssetBundle` and throw an `AssetLoadException` with the key and original exception on failure. Retry once the asset is available. `imageProvider(ref)` uses Flutter's image variant selection.

Declare the files you use in this package's `pubspec.yaml`. Use `flutter.assets` for regular assets, `flutter.shaders` for individual Flutter fragment programs and `flutter.fonts` for font families and weights. Include only runtime files in declared directories. Pass the registered font family to `GameTheme.build(fontFamily: 'MyGameFont')` to share the app's root theme across menus and the HUD. Flutter handles missing glyphs through font fallback. See [Flutter asset documentation](https://docs.flutter.dev/ui/assets/assets-and-images).

`GameImageCache.load(ref)` coalesces concurrent reads and decodes for the same key. Retry failed loads as needed. Borrow images until cache cleanup. `ShaderLibrary.createAsset(ref, scope)` creates a separate shader from a packaged fragment program. The supplied `ResourceScope` disposes of it. In 2D apps, release resources after removing scene components from the [Flame host](../engine2d/README.md).

Flutter Scene decodes models, materials and textures. The 3D host detaches rendering references on exit. Flutter manages widget images and fonts. The app's audio layer handles playback, stopping and awaiting player disposal.

`ResourceScope.own(value, release)` registers synchronous cleanup per instance. `dispose()` runs callbacks in reverse order and is idempotent. If any fail, the rest still run before the first exception is rethrown with its stack trace.

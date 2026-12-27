# engine2d Flame 2D host plugin

engine2d mounts a Flame game in the Flutter widget tree and routes scenes by `World` name. The Dart package `kinetic_engine_2d` uses Flame 1.38.2. Game code supplies scene rules, input bindings and assets. [Package guide](../../Templates/project/packages/engine2d/README.md) · [Dependencies](../../Templates/project/packages/engine2d/pubspec.yaml)

## Features

- **Mount a Flutter view.** `EngineHost` calls `createGame` at widget state initialization and passes the same instance to `GameWidget`. The default loading view has a dark background. Initialization failures display the exception. Rebuild the host with a new widget key to recreate the game.
- **Replace scenes by name.** Map scene IDs to `World` factories. `EngineGame.onLoad()` installs Flame's `RouterComponent`. A nonempty map requires a valid initial ID. Routes use `maintainState: false`. Before switching, `onSceneChanging()` lets the app clear outgoing scene resources and references. With an empty map, organize Flame scenes directly in an `EngineGame` subclass.
- **Track focus and app lifecycle.** The host requests game focus on pointer down or up. When the app is `resumed` and the game has primary focus, `onHostActiveChanged(true)` notifies the game. Override the empty callback to suspend input or send neutral network input. Unmounting removes focus and lifecycle listeners. The game's `onDispose()` calls `dispose()` and Flame's superclass hook. [GameInput](GameInput.md) · [GameAsset](GameAsset.md) · [GameNet](GameNet.md)
- **Use bilinear atlas sampling by default.** When drawing atlas regions or batches, `EngineGame` replaces `FilterQuality.none` with `atlasFilterQuality`, which defaults to `FilterQuality.low`. Explicit `Paint` values of `low`, `medium` or `high` take precedence. To keep Flame's nearest-neighbor default, import `FilterQuality` from `dart:ui` and pass `atlasFilterQuality: FilterQuality.none`. [Atlas sampling source](../../Templates/project/packages/engine2d/lib/src/atlas_sampling_canvas.dart)

## Public API

Import `package:kinetic_engine_2d/engine_2d.dart`.

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `EngineHost` | `const EngineHost({Key? key, required EngineGame Function() createGame})`, `createGame` | Flutter host widget that takes a game factory and manages input focus. |
| `EngineGame` | `EngineGame({Map<String, World Function()> scenes = const {}, String? initialScene, Color background = const Color(0xFF101418), FilterQuality atlasFilterQuality = FilterQuality.low})` | Configure named scenes, initial scene, background and atlas filtering. Invalid initial scenes throw `ArgumentError`. |
| `EngineGame` | `background`, `backgroundColor()` | Read the background setting used by Flame. |
| `EngineGame` | `Future<void> onLoad()`, `void onDispose()` | Flame loading and cleanup hooks. Call superclass implementations to preserve route setup and cleanup. |
| `EngineGame` | `void switchScene(String id)` | Replace the current named scene. Unknown IDs throw `ArgumentError`. An unloaded router throws `StateError`. |
| `EngineGame` | `void onSceneChanging()` | Protected synchronous hook before route replacement. |
| `EngineGame` | `void onHostActiveChanged(bool active)` | Notify the game when the host synchronizes foreground and focus state. Use it to clear gameplay input. |

The entry point also re-exports these Flame types. [Public entry point](../../Templates/project/packages/engine2d/lib/engine_2d.dart)

| Purpose | API |
| --- | --- |
| World, components and camera | `World`, `Component`, `PositionComponent`, `CameraComponent`, `Vector2` |
| Sprites and frame animation | `Sprite`, `SpriteAnimation`, `SpriteAnimationTicker`, `SpriteComponent`, `SpriteAnimationComponent` |
| Scenes and keyboard events | `RouterComponent`, `WorldRoute`, `KeyboardEvents` |
| Collisions, hitboxes and raycasts | `HasCollisionDetection` and all public exports of Flame's `collisions.dart`, including `CollisionCallbacks`, `CircleHitbox`, `RectangleHitbox`, `PolygonHitbox`, `HasQuadTreeCollisionDetection` and `RaycastResult` |

## Integration example

```dart
import 'package:kinetic_engine_2d/engine_2d.dart';

EngineHost create2dHost() => EngineHost(
  createGame: () => EngineGame(
    scenes: {'menu': () => World(), 'level': () => World()},
    initialScene: 'menu',
  ),
);
```

Return a fresh `World` from each scene factory. Call `game.switchScene('level')` from menu events or game logic after loading. [Game source](../../Templates/project/packages/engine2d/lib/src/engine_game.dart) · [Host source](../../Templates/project/packages/engine2d/lib/src/engine_host.dart)

## Piskel frame animation

Sync each [Piskel MCP atlas](../thirdParty/piskel.md#sync-and-play) and register its directory in [GameAsset](GameAsset.md#2d-materials-and-map-assets). Use the two category-relative paths below. Flame reads the JSON frame map in insertion order and converts each integer duration from milliseconds to seconds.

```dart
import 'dart:convert';

import 'package:game_asset/game_asset.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';

Future<SpriteAnimationComponent> loadPulse(
  GameAssets assets,
  GameImageCache images,
) async {
  const path = 'spark/pulse';
  final image = await images.load(AssetRef(AssetCategory.atlas, '$path/sheet.png'));
  final text = await assets.loadText(AssetRef(AssetCategory.atlas, '$path/sheet.json'));
  final data = jsonDecode(text) as Map<String, dynamic>;
  final animation = SpriteAnimation.fromAsepriteData(image, data)..loop = true;
  return SpriteAnimationComponent(animation: animation);
}
```

In the world's `onLoad()`, call `await add(await loadPulse(assets, images))` with a scene-owned cache. For pixel art set `atlasFilterQuality: FilterQuality.none` on `EngineGame` and keep sprite sampling nearest-neighbor. Align the planned pivot to the world position, accounting for cell size and scale. Give each actor its own component and let Flame advance its ticker once per update.

For a one-shot set `animation.loop = false` and choose a final pose, removal or transition. Reset the ticker on replay. Drive gameplay events from the simulation and verify visible contact at the planned time. Remove consumers before disposing of the shared image cache.

## 2D lighting

[Module entry point](../../Templates/project/packages/engine2d/lib/lighting.dart) · [Firefly Courtyard demo](../../Templates/style/catalog/briefs/apidemo/lib/lighting2D/court.dart)

Adapted from Bonfire 4.2.2, this module uses Flutter Canvas and Flame 1.38.2. Retain the [MIT license and attribution](../../Templates/project/packages/engine2d/LICENSE) when copying the plugin. No Bonfire installation is required.

### Use in a World

```dart
import 'dart:ui';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

class Courtyard extends World {
  final lights = LightingComponent(color: LightingPreset.night.ambient);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    // Draw the ground and sprites before the lighting layer.
    lights.addOccluder(
      LightingOccluder.rect(const Rect.fromLTWH(48, -36, 16, 72)),
    );
    lights.addLight(LightSource(
      position: Vector2.zero(),
      config: LightingConfig(
        radius: 220,
        color: const Color(0x46ffb040),
        castShadows: true,
      ),
    ));
    await add(lights);
  }
}
```

Attach a separate lighting layer directly to each scene's `World`. Default priority is 1000000. Draw lit objects first. Higher-priority emissive details and HUD elements in `camera.viewport` escape ambient darkening. Lights and occluders use world coordinates, so camera movement, rotation and zoom need no manual conversion. The old world removes them on scene changes.

| Purpose | Interface and considerations |
| --- | --- |
| Lights | `addLight` returns a movable `LightSource`. Change `position`, `angle` or `enabled`. Remove with `removeLight`. Give each light its own `LightingConfig` to avoid advancing flicker and pulse clocks repeatedly. |
| Shape and falloff | `LightingType.circle`, `arc`, `rect`, `polygon`. Angles use radians. For `arc`, `endRadAngle` is the sweep. The default is `LightFalloff.smooth`. Linear gradients and blur are also available. |
| Blending | `cutout` removes ambient darkness according to intensity, then adds tint. Use transparency to preserve base colors. With transparent ambient light, `additive` brightens the base before applying the overall ambient color. |
| Day and night | `lights.applyPreset(LightingPreset.dusk)` transitions smoothly from the current color. Choose day, dusk, night or dungeon, or set a target with `animateToColor`. |
| Attached lights and moving occluders | On a `PositionComponent`, mix in `WithLighting` and call `lighting.setup(config)`. Animate parameters with `lighting.animateTo`. Mix in `WithLightingOcclusion` and implement `lightingOccluders` to return world outlines updated with the object. Call superclass methods when overriding mount, update or removal. Nested components and `HasVisibility` are supported. |
| Maps | `addOccluder` takes a static rectangle or polygon snapshot. Call `removeOccluder` and register again after changing the outline. Merge light-blocking tiles with `mergeOccluderTileGrid`. Callers read Tiled objects and convert coordinates. |
| Diagnostics | `lights.debug = true` draws green light boundaries, red occluders and yellow visibility polygons. `shadowComputations` counts polygons recomputed on the last draw. |

### Normal maps, specular highlights and light height

Preview lighting in [Material2D](../thirdParty/material2d.md). Export the engine2d packed texture for the `rgSpecular` example below. Preview lights stay out of the texture.

Register images using the [GameAsset directory conventions](GameAsset.md#2d-materials-and-map-assets). Keep the imports from `Courtyard` above and add `import 'package:game_asset/game_asset.dart';`. Store `final images = GameImageCache();` in the scene. Run both snippets in order inside `onLoad()` and finish with `await add(lights);`. If the scene already draws a base image, reuse its world rectangle.

```dart
final base = await images.load(AssetRef(AssetCategory.sprite, 'materials/courtyard.png'));
final map = await images.load(AssetRef(AssetCategory.sprite, 'materials/courtyard_engine2d.png'));
final bounds = Rect.fromLTWH(0, 0, base.width.toDouble(), base.height.toDouble());
await add(SpriteComponent(sprite: Sprite(base), size: Vector2(bounds.width, bounds.height)));
```

Add [NormalSurface](../../Templates/project/packages/engine2d/lib/src/lighting/normal_surface.dart) directly to the lighting layer. Here `map` is a decoded `dart:ui.Image`. Align `bounds` with the base image's world rectangle. The caller owns the texture and releases it after removing the material. Flutter bundles the program via the package's [shader declaration](../../Templates/project/packages/engine2d/pubspec.yaml). For warm-up, run `NormalSurface.loadProgram()` alongside image loading and pass the result to `program`.

```dart
lights.add(NormalSurface(
  image: map,
  bounds: bounds,
  encoding: NormalEncoding.rgSpecular,
  normalStrength: .8,
  specularStrength: 2.1,
  shininess: 22,
));
final lamp = lights.addLight(LightSource(
  position: Vector2(645, 396),
  config: LightingConfig(
    radius: 580,
    height: 120,
    color: const Color(0x50ffac44),
    castShadows: true,
  ),
));
lamp.config = lamp.config.copyWith(height: 300);
```

To isolate normal and specular contributions, temporarily set `lights.normalLightingEnabled = false` while keeping lights and shadows, then restore `true`. After removing the base and material components, call `images.dispose()` to release both cached images.

- By default `NormalEncoding.rgb` stores XYZ in RGB, mapping [0, 1] to [-1, 1]. X points right, Y down and Z out of the screen. For Y-up maps use `flipY: true`. `rgSpecular` stores X and Y in RG, reconstructs positive Z and takes specular intensity from blue. Both encodings use alpha for coverage. Prefer lossless textures.
- The [fragment shader](../../Templates/project/packages/engine2d/shaders/normal_light.frag) computes Lambert shading relative to a flat plane and adds orthographic Blinn–Phong highlights. `normalStrength` controls normal tilt, `specularStrength: 0` disables highlights and higher `shininess` concentrates them. Flat matte surfaces retain base lighting.
- `LightingConfig.height` is the light's perpendicular distance from the surface in radius units. It defaults to 100 and must be positive. Animate it with `lighting.animateTo`. Height changes incidence and highlights while preserving spot radius and 2D occlusion outlines.
- Materials affect matching world areas beneath the lighting layer, including previously drawn sprites. Use disjoint material regions or transparent pixels to exclude areas. Lights retain shape and shadow clipping. The normal effect of `cutout` fades with ambient darkness. `additive` draws before ambient color. Prefer smooth or linear falloff. With blurred edges the normal effect covers only the original shape.
- Skip shader and texture loading without materials. Disable a material with `surface.enabled` or use `normalLighting: false` on decorative lights. Each visible light–surface pair reuses shape and shadows and samples the texture once. On web, separate shader parameters per visible light prevent later lights from overwriting earlier ones. Reuse shader instances across frames and dispose of them on material removal. `lights.normalPasses` counts material passes on the last draw. At night in Firefly Courtyard only the main light uses this effect, giving 1 pass when enabled and 0 when disabled.

### Shadows and performance

Only lights with `castShadows: true` compute hard shadows. A light inside an occluder is fully blocked. Spot edge gradients leave shadow hardness unchanged. Choose `lights.quality` as needed. Low, medium and high use 24, 64 and 160 base rays respectively, plus rays at and to either side of each unique corner direction.

- Components with lighting mixins update their world's registry on mount and removal. Cull offscreen lights before rendering using radius and blur extent.
- The [static occluder index](../../Templates/project/packages/engine2d/lib/src/lighting/shadow_cache.dart) uses a 256-world-unit grid with fallbacks for oversized walls and queries. Camera motion, light rotation and color changes reuse static visibility polygons. Recompute when the light center, shadow radius, quality or static geometry changes. Moving occluders bypass caching only for lights covering them.
- [Ray calculations](../../Templates/project/packages/engine2d/lib/src/lighting/lighting_occluder.dart) filter candidate edges into 64 angular sectors. Merge adjacent walls on complex maps. Leave shadow casting off by default for decorative lights.

## Sprite stacking

[Module entry point](../../Templates/project/packages/engine2d/lib/sprite_stack.dart) · [Conversion skill](../../Skills/sprite-stack-make/SKILL.md) · [Web example](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/main.dart)

Keep `stack.json`, `stack.png` and optional manifest references `normal.png` and `shadow.png` together. Declare these assets in the app's `pubspec.yaml`. Prefer nearest-neighbor sampling for pixel art. This loading pattern lets the game own resources shared across scene instances.

```dart
import 'dart:ui' show FilterQuality;
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/sprite_stack.dart';

class RallyGame extends EngineGame {
  RallyGame() : super(atlasFilterQuality: FilterQuality.none);
  SpriteStackAsset? _rover;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final rover = await SpriteStackAsset.load('assets/rover/stack.json');
    _rover = rover;
    world.add(SpriteStackComponent(
      asset: rover, position: Vector2.zero(), scale: Vector2.all(3),
      yaw: .6, pitch: .55, light: const SpriteStackLight(),
    ));
  }

  @override
  void onDispose() {
    super.onDispose();
    _rover?.dispose();
  }
}
```

- **View and pivot.** Component `position` is the ground rotation center. Positive `yaw` rotates clockwise horizontally. Set the downward viewing angle with `pitch` in radians, clamped from 0.1 to π/2 (directly overhead). Flame's `angle` rotates the entire projected image. To inspect slices, construct with `groupSize: 6`, increase `groupGap` at runtime to separate groups and reset to zero to restore them.
- **Lighting and shadows.** Supply `SpriteStackLight` and load normals to enable a separate directional shader that computes diffuse lighting from each slice's RGB normals. `azimuth` increases from ground +X toward +Y. `elevation` sets altitude. `ambient` and `power` control intensity. The light operates independently of the scene's `LightingComponent`. The shadow is a black footprint silhouette controlled by `shadowOpacity`. For base textures only, load with `loadNormals: false, loadShadow: false`.
- **Depth and performance.** By default each update assigns sibling draw priority using `(position.y * 16).round() + depthBias`. Set `sortByY: false` to control `priority` manually. Sorting operates on whole objects. Split intersecting parts. Without dynamic lights, native platforms batch atlas draws and web samples individual frame regions for crisp pixels. Shallow angles add fill draws up to 12 draws per layer. For large gaps, add slices and decrease spacing.
- **Resource lifetime.** `SpriteStackAsset.load` defaults to `rootBundle`. Inject an `AssetBundle` or preloaded `normalProgram` as needed. Callers release shared assets. Components release only their own shader instances.

In `Templates/style/catalog/briefs/apidemo/`, run `flutter pub get` and `flutter run -d web-server -t lib/spriteStack/main.dart` and open the printed URL. The pixel car's [source image, height map and settings](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/input/) sit beside the code. Follow [first use](../../Skills/sprite-stack-make/SKILL.md#first-use) to set up the exporter once. Regenerate assets from the repository root.

```sh
S="$PWD/Skills/sprite-stack-make"
D=Templates/style/catalog/briefs/apidemo/lib/spriteStack
P="$S/scripts/.venv/bin/python"
"$P" -B "$S/scripts/sprite_stack.py" \
  --source "$D/input/source.png" --heightmap "$D/input/heightmap.png" \
  --bottom "$D/input/bottom.png" --config "$D/input/config.json" \
  --output Tools/Agent/sprite-stack/rover
```

After verifying the preview, sync only `stack.json`, `stack.png`, `normal.png` and `shadow.png` to `lib/spriteStack/assets/`.

### stack.json v1

`texture` and optional `normal` and `shadow` are PNG filenames in the same directory. `order` is `bottom-to-top`. For zero-based slice z, row is `z ~/ columns` and column is `z % columns`. Each cell contains `frameWidth × frameHeight` pixels plus `padding` transparent pixels on each side. Omitted `padding` defaults to 0. `rows` equals `layers / columns` rounded up. Skip trailing empty cells. `pivot` is a pixel coordinate relative to the trimmed frame and can lie outside it. `layerSpacing` is the unscaled vertical step between slices. The normal map matches the color atlas size. The unpadded shadow matches one frame. See the [sample manifest](../../Templates/style/catalog/briefs/apidemo/lib/spriteStack/assets/stack.json).

## DualGrid maps

[Module entry point](../../Templates/project/packages/engine2d/lib/dual_grid.dart) · [Map editor](https://github.com/raywang3543/DualGridTiles/blob/0c14be86855f06cb439127f269f6bb68ced4868c/README.md) · [Desert asset pack](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip) · [Two-terrain archipelago pack](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/islands.zip)

For maps with baked lighting, `asset.lighting` provides ambient occlusion `ao`, static shadows `shadow` and trimmed logical `bounds`. Both masks encode occlusion in alpha. Transform `bounds` into world coordinates with the ground translation and scale, sample both masks separately and overlay dynamic lights. `DualGridComponent` leaves mask composition to the game. Maps without baked data and editable projects return `null`. Both masks are released by `asset.dispose()`.

In [DualGridTiles](../thirdParty/dualgridtiles.md), choose Export → Game asset folder. Register the manifest and texture subdirectories following the [GameAsset conventions](GameAsset.md#2d-materials-and-map-assets). Import `package:game_asset/game_asset.dart` and `package:kinetic_engine_2d/dual_grid.dart` and load the map in the game's `onLoad()`.

```dart
final ref = AssetRef(AssetCategory.atlas, 'maps/forest/map.json');
final asset = await DualGridAsset.load(ref.bundleKey);
final map = DualGridComponent(asset: asset, priority: -100);
await world.add(map);
```

Hold the `asset` reference in the scene. Call `asset.dispose()` once after the last component using it unmounts. The game defines collision, traversal and trigger rules.

This standalone Flutter example registers `assets/maps/desert.zip` directly in the app's `pubspec.yaml`. Skip duplicate registration for maps already bundled by GameAsset.

```yaml
flutter:
  assets:
    - assets/maps/desert.zip
```

This minimal app centers the camera and displays the full map.

```dart
import 'package:flutter/widgets.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/dual_grid.dart';

void main() => runApp(const Directionality(
  textDirection: TextDirection.ltr,
  child: EngineHost(createGame: DesertGame.new),
));

class DesertGame extends EngineGame {
  DualGridAsset? _asset;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final asset = await DualGridAsset.load('assets/maps/desert.zip');
    _asset = asset;
    final map = DualGridComponent(asset: asset, priority: -100);
    world.add(map);
    camera.viewfinder
      ..position = map.size / 2
      ..visibleGameSize = map.size.clone();
  }

  @override
  void onDispose() {
    super.onDispose();
    _asset?.dispose();
  }
}
```

### Loading and lifetime

- **ZIP.** Pass the ZIP asset key. Use `archive` to read root-level `map.json` and PNG or WebP images in memory without filesystem writes.
- **Map folder.** Pass `assets/maps/desert/map.json` directly. Register the manifest and each subdirectory `assets/maps/desert/tilesets/`, `assets/maps/desert/lighting/` and `assets/maps/desert/decorations/` as Flutter assets. Omit the last if there are no decorations. The engine reads up to six images concurrently per batch and draws in manifest order. Resolve paths relative to the manifest. Terrain, decorations and both lighting masks support PNG or static WebP. Use complete filenames from the manifest, including the decoration path field `assets[].png`. Validate file format and dimensions before Flutter decoding.
- **Project JSON.** Pass a `DualGridTiles` v2 project saved in the editor. Atlases and decorations load from embedded PNGs. Open and resave legacy v1 projects first. Decoration-only JSON cannot produce a map by itself.
- **Ownership.** `DualGridAsset.load` defaults to `rootBundle`. Pass `bundle` to specify an `AssetBundle`. Components can share resources. Each releases its local drawing cache on removal. The caller releases assets after the last user leaves.

### Terrain and decorations

`asset.width` and `asset.height` are in tiles. `asset.tileSize` is the logical cell side. `asset.brushes[i].tilePixels` is the brush's texture side in pixels. A logical size of 48 can combine 24- and 192-pixel tiles. `filter` accepts `nearest` or `linear`, corresponding to `FilterQuality.none` and `FilterQuality.low`. The origin defaults to the upper left. Right and bottom boundary data points remain editable. Brushes and decoration layers are indexed separately from bottom to top starting at 0. The code uses the desert example's original layer names. The layer hidden below is Desert Scenery.

```dart
map.setTerrain(5, 8, 1, brush: 0);
final corner = map.getTerrain(5, 8);
final tileId = map.getTileId(5, 8);
map.setLayerVisible('沙漠景物', false);
map.setLayerVisibleAt(0, true);
map.showDecorations = true;
```

- **Grid.** `getTerrain` and `setTerrain` access binary corners in `0..width` and `0..height`. `getTileId` accesses cells strictly within width and height. Top-left, top-right, bottom-left and bottom-right contribute weights 1, 2, 4 and 8 to IDs 0–15. Changing a corner affects up to four neighboring cells. Runtime edits stay local to the component.
- **Composition.** `setBrushVisible(index, visible)` controls terrain. The lowest visible terrain draws tile 0. Higher layers skip 0 and preserve other tiles' alpha. Decorations draw above terrain, centered on each image with scale and horizontal flips preserved, clipped to map bounds. Visibility by name affects all matching layers. Use indices for individual layers. The master switch is `showDecorations`.
- **Performance.** Cache draw commands per layer. Native platforms can batch nearest-neighbor brushes. Web and linearly filtered brushes sample individual cell rectangles to avoid bleeding. `groundFilter` controls ground decoration filtering. Smooth filtering preserves fractional anchors and sizes. For nearest sampling on web, integer-scaled axes snap to pixels to avoid edge blending. Other scales retain offsets for equidistant pixels. Coalesce repeated corner edits per brush before the next draw. Use corners, tile IDs and object positions in `asset.layers` for collision, pathfinding and other rules.

### Sort characters and scenery together

By default `map.render` draws the entire map. For characters passing behind and in front of trees, draw in two passes in map-local coordinates. Cache `renderGround` as a ground image if needed. Each frame call `map.depth.render` for the visible region, then draw banners, status bars and orders. Avoid drawing the same map again in the scene tree. Store `map.groundRevision` and refresh the ground cache when its revision changes after corner edits or brush or ground decoration visibility changes.

```dart
void drawScene(ui.Canvas canvas, DualGridComponent map, ui.Rect view,
    ui.Offset feet, void Function(ui.Canvas) drawSoldier,
    void Function(ui.Canvas) drawOutline) {
  map.renderGround(canvas);
  map.depth.render(canvas, view, [
    DualGridActor(
      foot: feet,
      bounds: const ui.Rect.fromLTWH(-12, -36, 24, 38),
      draw: drawSoldier,
      reveal: drawOutline,
    ),
  ]);
}
```

- In the example `ui` means `dart:ui`. In map pixels, `foot` is the unprojected contact point, `bounds` is relative to it and `view` is the projected visible rectangle. The draw callback's origin already accounts for foot placement minus bilinearly sampled `asset.elevationAt(foot)`. The game handles terrain deformation and inverse input mapping using its camera projection. Elevation leaves collision and field of view unchanged.
- Draw ground first, then dynamic layers and characters by ascending foot Y. At equal depth draw scenery first and preserve character submission order. Draw foreground last. `depth.query(view)` filters props by spatial partition, visibility and projected bounds. Customize scenery in `paintProp` and call `prop.paint(canvas, opacity: opacity)` to preserve flips and opacity.
- Submit only characters visible to the player. Set `reveal` for allies to fade scenery according to overlap between occlusion regions and character bounds. The engine clips the cue using the original prop alpha. Characters without `reveal` sort normally without cues. See the [map editing guide](../thirdParty/dualgridtiles.md#elevation-and-dynamic-occlusion) for field values.

## Directory structure

```text
Templates/project/packages/engine2d/
├── LICENSE
├── README.md
├── analysis_options.yaml
├── shaders/
│   ├── normal_light.frag
│   └── sprite_stack.frag
├── lib/
│   ├── dual_grid.dart
│   ├── engine_2d.dart
│   ├── lighting.dart
│   ├── sprite_stack.dart
│   └── src/
│       ├── dual_grid/
│       ├── lighting/
│       ├── sprite_stack/
│       ├── atlas_sampling_canvas.dart
│       ├── engine_game.dart
│       └── engine_host.dart
└── pubspec.yaml
```

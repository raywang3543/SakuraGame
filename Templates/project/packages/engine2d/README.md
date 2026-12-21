# kinetic_engine_2d

[简体中文](README.zh-CN.md)

Import `package:kinetic_engine_2d/engine_2d.dart` for the Flame host, components, sprites, animation, collision and scene routing. Dual-grid maps use `archive` to read ZIP files.

`EngineHost` mounts `EngineGame` and notifies the game of focus and foreground changes. Provide named `World` factories to `EngineGame`, specify an initial scene and replace it with `switchScene()`.

`EngineGame` defaults to **bilinear sampling** (`FilterQuality.low`) for atlas sprites, animation frames and batched atlas draws. For nearest-neighbor sampling, use the `dart:ui` type `FilterQuality` and construct `EngineGame(atlasFilterQuality: FilterQuality.none)`.

Publish input frames with [GameInput](../GameInput/README.md) in the update loop and manage scene resources with [GameAsset](../GameAsset/README.md).

## DualGrid maps

`asset.tileSize` controls logical coordinates. Per brush, `tilePixels` stores tile side length in pixels and `filter` selects nearest or linear filtering. One 48-unit cell can display 12-pixel pixel art or 192-pixel hand drawings. Ground decorations default to nearest sampling. On web, an axis scaled by an integer snaps to pixel boundaries to prevent terrain colors bleeding into edges. When caching `renderGround`, check `groundRevision` to decide when to redraw.

Import `package:kinetic_engine_2d/dual_grid.dart`. Register the [sample ZIP](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip) in the app, load it with `final asset = await DualGridAsset.load('assets/maps/desert.zip');` and call `world.add(DualGridComponent(asset: asset));`. The same API accepts unpacked `map.json` or a v2 project with embedded images. Components share textures while keeping terrain edits and visibility independent. Call `asset.dispose()` once after removing all references.

For maps with baked lighting, `asset.lighting` exposes ambient occlusion `ao`, static shadows `shadow` and the trimmed logical rectangle `bounds`. Both images use alpha for occlusion strength. Transform `bounds` into world coordinates with ground translation and scale, sample the masks separately and add dynamic lighting. `DualGridComponent` leaves mask composition to the game. Maps without baked data and editable projects return `null`. Both images are released by `asset.dispose()`.

See [integration examples and runtime API](../../../../Books/packages/engine2d.md#dualgrid-maps).

## 2D lighting

Import `package:kinetic_engine_2d/lighting.dart` as needed. In each `World`, add a `LightingComponent`. Use `addLight` for lights and `addOccluder` for static occluders. Enable `castShadows` on shadow-casting lights. Attach `WithLighting` to lights following sprites and `WithLightingOcclusion` to moving occluders. Scenes without a lighting layer retain their original rendering path.

Add a [NormalSurface](lib/src/lighting/normal_surface.dart) to the lighting layer for normal mapping and specular highlights. Use RGB normals or RG normals with a blue-channel specular mask. Align the texture's world rectangle with the base image. Set virtual height with `LightingConfig.height`, exclude individual lights with `normalLighting: false` or toggle globally via `lights.normalLightingEnabled`. Web lights on the same material use independent normal parameters and reuse shader instances across frames. Keep the [fragment shader](shaders/normal_light.frag) and pubspec declaration when copying the package.

The lighting module adapts Bonfire 4.2.2. See [LICENSE](LICENSE) for copyright and license terms.

## Sprite stacking

Import `package:kinetic_engine_2d/sprite_stack.dart`. Load the manifest and adjacent atlas with `SpriteStackAsset.load('assets/rover/stack.json')`, create `SpriteStackComponent(asset: asset, light: const SpriteStackLight())` and add it to the world. Set heading with `yaw` and downward angle with `pitch` in radians. Sort by foot Y or set `sortByY: false` for manual sorting. After removing all instances the caller must invoke `asset.dispose()` once for shared assets. Keep the [shader](shaders/sprite_stack.frag) and its pubspec declaration for dynamic lighting.

The template repository provides a [PNG conversion skill](../../../../Skills/sprite-stack-make/SKILL.md), [web example](../../../style/catalog/briefs/apidemo/lib/spriteStack/main.dart) and [asset format and integration guide](../../../../Books/packages/engine2d.md#sprite-stacking).

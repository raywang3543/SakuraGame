# kinetic_engine_2d

通过 `package:kinetic_engine_2d/engine_2d.dart` 使用 Flame 宿主、组件、精灵、动画、碰撞和场景路由。双网格地图模块使用 `archive` 读取 ZIP。

`EngineHost` 挂载 `EngineGame`，并通知游戏宿主焦点和前后台状态。应用可将 `World` 工厂按名称传给 `EngineGame`，指定初始场景，再通过 `switchScene()` 替换当前场景。

`EngineGame` 绘制图集中的精灵、动画帧和批量图集时，默认使用**双线性采样**（`FilterQuality.low`）。需要最近邻采样时，从 `dart:ui` 导入 `FilterQuality`，并使用 `EngineGame(atlasFilterQuality: FilterQuality.none)`。

需要统一输入或资源管理的应用可使用模板中的 [Flame 输入适配](../../apps/game/lib/game_input.dart)和 [Flame 资源适配](../../apps/game/lib/game_assets.dart)，并从相应的包导入输入和资源类型。

## DualGrid 双网格地图

`asset.tileSize` 控制逻辑坐标。每支笔刷独立使用 `tilePixels` 和 `filter`，分别记录瓦片像素边长与最近邻或线性过滤方式。可用同一个 48 单位的逻辑格显示 12 像素的像素画或 192 像素的手绘图。缓存 `renderGround` 的结果时，按 `groundRevision` 判断是否需要重绘。

导入 `package:kinetic_engine_2d/dual_grid.dart`。在游戏应用中注册 [示例 ZIP](https://github.com/raywang3543/DualGridTiles/blob/0dabf559de847ae675c261c914588abe8d1cc268/examples/desert.zip)，用 `final asset = await DualGridAsset.load('assets/maps/desert.zip');` 加载，再调用 `world.add(DualGridComponent(asset: asset));`。同一接口也接受解压后的 `map.json` 和内嵌图片的 v2 工程。组件之间可以共享贴图，地形修改和显隐各自独立。移除所有引用后调用一次 `asset.dispose()`。

导出含烘焙光照的地图包后，`asset.lighting` 提供环境光遮蔽 `ao`、静态投影 `shadow` 和裁边后的逻辑矩形 `bounds`。两张图均以透明度表示遮蔽强度。渲染时将 `bounds` 按地表的平移和缩放换算到世界坐标，分别采样两张图，再叠加动态光源。`DualGridComponent` 不会自动合成遮罩。无烘焙数据的地图和可编辑工程返回 `null`。两张图随 `asset.dispose()` 一起释放。

参见 [接入示例和运行时 API](../../../../Books/packages/engine2d.md#dualgrid-双网格地图) 和 [回归测试](test/dual_grid_test.dart)。

## 2D 光照

按需导入 `package:kinetic_engine_2d/lighting.dart`。在各个 `World` 中添加一个 `LightingComponent`，用 `addLight` 放置光源，用 `addOccluder` 登记静态遮挡物。需要投影的灯须开启 `castShadows`。跟随精灵的灯和移动遮挡物分别使用 `WithLighting`、`WithLightingOcclusion`。未挂载光照层的场景沿用原有渲染流程。

给光照层添加 [NormalSurface](lib/src/lighting/normal_surface.dart) 可启用法线贴图和镜面高光。支持 RGB 法线或 RG 法线加蓝通道镜面遮罩，贴图的世界矩形与底图对齐。用 `LightingConfig.height` 调节虚拟灯高，`normalLighting: false` 排除单盏灯，`lights.normalLightingEnabled` 切换全局效果。复制包时保留 [片元着色器](shaders/normal_light.frag) 及 pubspec 中的声明。

光照模块改编自 Bonfire 4.2.2，版权及许可见 [LICENSE](LICENSE)。在含本包的 Dart workspace 中进入包目录运行 `flutter test` 和 `flutter test --platform chrome`。几何基准入口见 [benchmark/shadows.dart](benchmark/shadows.dart)。

Chrome 单测服务器不提供编译后的片元着色器。两项 Shader 像素回归在原生测试中执行，Web 端通过 apidemo 的 `lib/lighting2D/main.dart` 发布构建检查法线开关、灯高与投影裁剪。

## 精灵堆叠

导入 `package:kinetic_engine_2d/sprite_stack.dart`。用 `SpriteStackAsset.load('assets/rover/stack.json')` 加载清单和同目录图集，创建 `SpriteStackComponent(asset: asset, light: const SpriteStackLight())` 并添加到世界。用 `yaw` 改变朝向、`pitch` 改变俯角，单位为弧度。按脚点 Y 排序，手动排序时设 `sortByY: false`。共享资源由调用方在所有实例移除后调用一次 `asset.dispose()`。使用动态光照时保留 [着色器](shaders/sprite_stack.frag) 及其 pubspec 声明。

模板仓库提供 [PNG 转换技能](../../../../Skills/sprite-stack-make/SKILL.md)、[Web 示例](../../../style/catalog/briefs/apidemo/lib/spriteStack/main.dart)和[资源格式及接入说明](../../../../Books/packages/engine2d.md#精灵堆叠)。

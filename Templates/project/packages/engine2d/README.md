# kinetic_engine_2d

通过 `package:kinetic_engine_2d/engine_2d.dart` 使用 Flame 宿主、组件、精灵、动画、碰撞和场景路由。此包的运行时依赖为 Flutter 和 Flame。

`EngineHost` 挂载 `EngineGame`，并通知游戏宿主焦点和前后台状态。应用可将 `World` 工厂按名称传给 `EngineGame`，指定初始场景，再通过 `switchScene()` 替换当前场景。

`EngineGame` 绘制图集中的精灵、动画帧和批量图集时，默认使用**双线性采样**（`FilterQuality.low`）。需要最近邻采样时，从 `dart:ui` 导入 `FilterQuality`，并使用 `EngineGame(atlasFilterQuality: FilterQuality.none)`。

需要统一输入或资源管理的应用可使用模板中的 [Flame 输入适配](../../apps/game/lib/game_input.dart)和 [Flame 资源适配](../../apps/game/lib/game_assets.dart)，并从相应的包导入输入和资源类型。

## 2D 光照

按需导入 `package:kinetic_engine_2d/lighting.dart`。在各个 `World` 中添加一个 `LightingComponent`，用 `addLight` 放置光源，用 `addOccluder` 登记静态遮挡物。需要投影的灯须开启 `castShadows`。跟随精灵的灯和移动遮挡物分别使用 `WithLighting`、`WithLightingOcclusion`。未挂载光照层的场景沿用原有渲染流程。

光照模块改编自 Bonfire 4.2.2，版权及许可见 [LICENSE](LICENSE)。在含本包的 Dart workspace 中进入包目录运行 `flutter test` 和 `flutter test --platform chrome`。几何基准入口见 [benchmark/shadows.dart](benchmark/shadows.dart)。

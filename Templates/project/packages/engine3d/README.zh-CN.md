# kinetic_engine_3d

[English](README.md)

通过 `package:kinetic_engine_3d/engine_3d.dart` 使用 `SceneHost` 和 Flutter Scene 的场景、模型、相机、材质、灯光 API。运行时依赖为 Flutter 和 `flutter_scene`。构造向量、矩阵等数值时，应用可直接声明和导入 `vector_math`。

`SceneHost` 管理 GPU 初始化、预热、加载和场景释放。修改 `sceneKey` 可替换场景或重试，自带的错误界面也提供重试按钮。通过 `onTick(elapsed, dt)` 在场景 tick 中更新节点，`dt` 的上限为 0.05 秒。切到后台或设置 `running: false` 会暂停渲染。

`maxFrameRate` 默认为 `null`，宿主不限制渲染帧率。实际帧率受浏览器调度、屏幕刷新率和负载影响。需要限帧时传入有限正数，例如 `maxFrameRate: 60`。按时间推进游戏逻辑，避免高刷新率下游戏加速。

默认开启动态分辨率。Flutter Scene 按帧耗时调整 3D 画面的宽和高，范围为 `Scene.renderScale` 的 70% 至 100%，Flutter HUD 保持原分辨率。目标帧率跟随 `maxFrameRate`，未限帧时按 60 FPS 调节。宿主保持画质档位和全局光照策略，不启用额外的性能日志。

- 固定渲染比例可用 `SceneHost(createScene: Scene.new, adaptiveResolution: false)`。
- 更重视细节时可用 `SceneHost(createScene: Scene.new, minRenderScale: 0.85)`。下限必须大于 0 且不超过 1。

`prepareScene(scene)` 在 GPU 初始化和上述默认设置之后、视图显示之前执行，可覆盖 `scene.renderQuality`。运行时改变宿主的帧率上限、开关或下限会重新应用宿主设置。`releaseScene(scene)` 在场景节点断开之后、`Scene.dispose()` 之前执行，包括准备失败和场景被替换的情况。应用可以用 `viewBuilder` 包装就绪的场景视图。

在同一场景 tick 中，应用可先通过 [GameInput](../GameInput/README.zh-CN.md) 采样手柄并发布输入帧，再更新游戏逻辑。用 [GameAsset](../GameAsset/README.zh-CN.md) 的 `ResourceScope` 管理需要显式释放的场景资源。异步加载后应在将节点附加到场景之前检查资源作用域是否已释放。

需要分屏时可用 `SceneHost.viewsBuilder` 传入多台相机及各自的视口，与 `camera` 互斥。普通游戏无需设置。双目和头部追踪由可选的 GameXR 提供，engine3d 无需依赖它。

单相机网页游戏可显式选择 `webPresentation: ScenePresentation.domCanvas`，将 3D 帧送到独立画布，省去每帧上传到 Flutter 的开销。默认仍用 `ScenePresentation.flutterCanvas`。直接显示不参与 Flutter 上层滤镜和组件截图，WebGL 2 下额外的画布可能增加开销。启用前请在目标浏览器中比较，截图应采集完整网页。

## VegetationStudio 地形

调用 `scene_export_glb` 时设置 `includeTerrain: true`，将 GLB 和对应的地形 JSON 一起登记为资源。用 `await VegetationTerrain.loadAsset(path)` 加载一次，或用 `VegetationTerrain.fromJson(source)` 解析文本。以地块中心为原点、米为单位，调用 `heightAt(x, z)`、`normalAt(x, z)` 和 `slopeDegreesAt(x, z)` 查询地表高度、朝上的三角面单位法线和坡度角。越界返回 `null`。模型经过变换时需换算局部坐标，物理碰撞体需单独配置。

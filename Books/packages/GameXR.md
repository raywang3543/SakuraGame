# GameXR 可选空间交互插件

[GameXR](../../Templates/project/packages/GameXR/) 使用 [engine3d](engine3d.md) 的场景、材质、动画和渲染。普通游戏不复制 GameXR，继续使用原来的 `SceneHost` 和输入方式。游戏在清单中仍为 3D。

| 使用场景 | 入口 | 能力边界 |
| --- | --- | --- |
| 手机分屏 VR | `XRSceneHost` + `XRMobileVR` | 通过 [flutter_rotation_sensor](https://pub.dev/packages/flutter_rotation_sensor) 读取 Android、iOS 或浏览器姿态。仅旋转追踪，手机镜片畸变未校正。 |
| 桌面调试或外部定位设备 | `XRStreamBackend` | 应用提供可重新订阅的姿态流。普通屏幕 AR/MR 还需提供标定视图、真实背景和定位来源。 |
| WebXR VR | `XRWebSession.start(mode: XRMode.vr, ...)` | 使用设备的视图、投影及输入。位置追踪、控制器、手部关节取决于设备和授权。 |
| WebXR AR / MR | `XRMode.ar` 或 `XRMode.mr` | 两者都请求 `immersive-ar`。AR 可选环境命中检测，MR 要求命中检测。透视由设备合成，空间锚点按支持情况启用。 |

WebXR 为实验性接入。当前没有原生 OpenXR、ARCore、ARKit 驱动。不能依据浏览器支持 WebGL 或能显示分屏来判定头显可用。保留原 3D 入口，在用户主动选择后进入 XR。设备不支持、拒绝授权、追踪超时或会话退出时允许返回普通模式。

## 接入包

按[选包规则](../../Skills/plan-game/references/plugins.md)在插件清单中增加下列条目，已有 engine3d 时保留一行即可。表格只展示 XR 相关依赖。

| 包名 | 用途 | 依赖 |
| --- | --- | --- |
| `kinetic_engine_3d`（目录 `engine3d`） | 创建和加载共用的 3D 场景 | Flutter SDK、flutter_scene、flutter_scene_fmod、flutter_scene_rapier、flutter_scene_soloud、scene、vector_math |
| `game_xr`（目录 `GameXR`） | 双目视图、姿态与空间交互 | 本地 kinetic_engine_3d，Flutter SDK、flutter_scene、flutter_rotation_sensor、vector_math、web |

在工程的 Dart workspace 加入 `game`、`packages/engine3d` 和 `packages/GameXR`。应用的 `pubspec.yaml` 合并以下依赖，保留原有声明。旧工程升级时核对 `SceneHost` 是否已有 `viewsBuilder`，复制脚本会跳过已存在的插件。

```yaml
dependencies:
  kinetic_engine_3d:
    path: ../packages/engine3d
  game_xr:
    path: ../packages/GameXR
```

Android 在应用的 `<application>` 内加入 `<meta-data android:name="io.flutter.embedding.android.EnableFlutterGPU" android:value="true" />`，iOS 的 Info.plist 设 `FLTEnableFlutterGPU` 为 true。Web 使用 WebGL2。依赖的传感器包声明了 Material 图标，应用使用这些图标时在自己的 `flutter` 节点设置 `uses-material-design: true`。

## 手机双目

```dart
import 'package:flutter/widgets.dart';
import 'package:game_xr/game_xr.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

// 将实例保存在页面 State，重建时复用。进入按钮中先调用
// await XRMobileVR.requestPermission()，授权后再挂载。
final tracking = XRMobileVR();

Widget stereo(Scene Function() create, SceneTickCallback tick, Widget fallback) {
  return XRSceneHost(
    createScene: create,
    backend: tracking,
    stereo: XRStereo(ipd: .064, convergence: 2),
    onTick: tick,
    errorBuilder: (_, error) => fallback,
  );
}
```

- 单位为米，X 向右、Y 向上、Z 向前。默认头部在原点。将游戏出生点传入 `XRMobileVR(origin: ...)`。首个样本定义正前方，横屏后可用 `tracking.recenter()` 按下一次采样重新校准。
- 左右眼共用场景和一次逻辑更新。先调用 `onFrame(frame, elapsed, dt)`，再调用 `onTick(elapsed, dt)`，游戏逻辑只推进一次。每次 dt 最多 0.05 秒。默认随屏幕刷新。通过 `prepareScene`、`releaseScene`、`sceneKey` 复用场景的加载和释放流程。
- `running: false`、页面停用 TickerMode 或退到后台时停止订阅，恢复后等待新的姿态。首次等待超过 5 秒、后端不支持或流报错时显示 `errorBuilder`。更换 `sceneKey` 可重试。仅在挂载手机姿态后端时临时提高低于游戏所需的采样频率，最后一个订阅结束时恢复原值。
- `xrPick(scene, frame.head)` 返回几何命中。用 `XRDwell<Node>().update(hit?.node, dt)` 判断持续凝视，判定器应跨帧复用，暂停或追踪丢失时调用 `reset()`。瞄准控制器时改传 `input.aim`。多视图不启用 SceneView 的单相机自动指针拾取。
- `XRPlane.hit(ray)` 只检测指定尺寸的局部 XZ 平面。真实环境结果来自设备提供的 `frame.hits`。接入自定义后端时用 `XRStreamBackend` 创建新流，取消订阅时释放设备，AR/MR 须明确声明支持模式并提供 `views`，可通过 `viewBuilder` 组合真实背景。

## 浏览器沉浸式会话

仅在 Web 源文件导入下列入口。跨平台应用应通过条件导入隔离 Web 代码。使用 HTTPS 或本机开发环境，先调用 `XRWebSession.supported(mode)` 检查基础会话支持，具体扩展以启动结果为准。嵌入网页还需检查宿主的 `xr-spatial-tracking` 权限策略。GameClient 的 WebView 需单独验证。

```dart
import 'package:game_xr/game_xr_web.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

// 显示进入按钮前，先 await Scene.initializeStaticResources() 并准备独立场景。
// 在点击事件中直接调用此函数，由页面捕获启动异常并返回普通游戏。
Future<void> enterVR(Scene scene, XRFrameCallback update) async {
  final session = await XRWebSession.start(
    mode: XRMode.vr,
    scene: scene,
    onFrame: update,
  );
  await session.done;
}
```

1. 场景由应用持有。会话有效期间由 WebXR 独占帧循环，同一场景不能同时挂载在 SceneHost。保留会话引用以便离开页面时 `await session.stop()`。在启动失败或 `done` 完成后由应用释放场景和资源。AR/MR 场景需保留透明背景，避免不透明天空盒遮住现实环境。
2. `frame.inputs` 提供指向、握持、左右手、选择状态及可用关节。用 `frame.hits` 预览前方命中。在 `onFrame` 内确认 `session.supportsAnchors` 且有命中后，按放置动作调用一次 `session.anchor('piece', 0)` 并处理 Future 错误。读取 `frame.anchors['piece']` 跟踪锚点，丢失时该键缺席。用 `session.removeAnchor('piece')` 删除。锚点生命周期限于本次会话。
3. [WebGL 提交代码](../../Templates/project/packages/GameXR/lib/src/web_layer.dart) 使用 Flutter Scene 0.24.3 的内部 WebGL 上下文和纹理接口。升级时同步核对两个包的版本、离屏上下文的 XR 兼容性、双目视口、上下方向和透明通道。原生入口不导入这段代码。

## 回归与真机检查

- 在已复制并解析依赖的 workspace 中分别进入两个包运行 `flutter analyze`、`flutter test`。另建只包含 engine3d 的工程构建 Web，确认锁文件没有 `game_xr`、`flutter_rotation_sensor`，单相机仍能独立运行。
- 手机横屏确认左右眼无垂直视差，近远景视差方向正确，转头方向、回正、暂停恢复和权限拒绝符合预期。检查场景更新频率、相机与游戏移动、退后台后的订阅释放。
- 头显检查设备提交、跟踪丢失与恢复、有效帧率和控制器选择。AR/MR 还要检查透明背景、真实表面命中和锚点稳定性。重复进入退出，检查资源释放。模拟会话无法验证光学效果、设备延迟和实际权限。

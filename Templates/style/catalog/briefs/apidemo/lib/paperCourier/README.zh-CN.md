# 纸片信使

[English](README.md)

在 `Templates/style/catalog/briefs/apidemo/` 下运行。也可在演示库中搜索「纸片信使」或 `paperCourier`。

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/paperCourier/main.dart
# WebGL 2
flutter run -d chrome -t lib/paperCourier/main.dart
```

点击「折叠」或空格切换折叠与展开。展开时按住 E 临时折叠，松开恢复。拖动环绕，滚轮或双指缩放。「踏步」展示原地行走时四肢和尾巴的联动。「纸感」对照底色与纸纹、分阶光照、投影及远景雾。点击「复位」或按 R 回到初始视角和动作。

## 移植到另一个 Flutter Scene 工程

1. 复制此目录并保持路径 `lib/paperCourier/`。依赖沿用 apidemo 的 `flutter_scene: 0.24.3`、`vector_math` 和 `hooks`。将 `lib/paperCourier/assets/` 和 `flutter_scene_generated/` 登记在 `pubspec.yaml` 的 `flutter.assets` 下。
2. 在目标工程 `hook/build.dart` 的 build 回调中加入以下调用，沿用 `package:flutter_scene/build_hooks.dart`。若移动源码，同时修改清单内的着色器路径和模型加载路径。使用模板的 GameAsset 时可把两个 GLB 放进自己的模型目录，用 `Node.fromGlbBytes` 载入。
   ```dart
   await buildTargetShaderBundleJson(
     buildInput: input,
     buildOutput: output,
     manifestFileName: 'lib/paperCourier/paper_courier.shaderbundle.json',
     glesLanguageVersion: 300,
   );
   ```
3. 整体复用时可直接嵌入 `PaperCourier()`。自定义镜头与输入时参考 `stage.dart`。下例只接入角色，假设场景已初始化，`scene` 是 Flutter Scene 的 Scene 实例。

   ```dart
   final paper = await PaperRenderer.load();
   final model = await Node.fromGlbAsset(
     'lib/paperCourier/assets/courier.glb', maxTextureSize: 4096,
   );
   final courier = CourierRig(paper, model);
   final motion = FoldMotion();
   scene.add(courier.root);

   void update(double dt, double elapsed, Vector3 foot, bool held) {
     motion.advance(dt, folded: held);
     final angle = courier.pose(
       foot: foot, yaw: pi, fold: motion.value, time: elapsed,
     );
     paper.update(foot: foot, yaw: angle);
   }
   ```

   预热前先调用一次 update，之后在每帧调用。时间单位是秒，角度单位是弧度。场景由宿主管理，退出时释放。示例沿用原版的 X 轴镜像，因此场景根节点、相机坐标和 `mirrorX: true` 同时设置。普通无镜像场景用默认值。

## 修改美术和动作

- **材质**　`paper.dart` 按表面种类和原贴图共享材质。传给 `instance` 的节点需要一个带底色纹理的 PBR 图元，保留 UV、法线和顶点色。返回节点复用几何，变换由调用方设置。纸张采用不透明裁切，图集透明度低于 0.31 的像素被丢弃。玻璃单独混合。
- **纸纹**　`press.frag` 中角色使用模型 UV，平面取世界 XZ，立面取 (X+Z,Y)。`PaperRenderer.load(grain: 0)` 只关掉程序纸纹，`update(enabled: false)` 可关闭整组纸面光照效果。
- **纸片**　`courier.glb` 的部件有前后两层轮廓，间距 0.011。头部等部件的正反面取图集不同区域，侧壁使用浅色顶点色。奶白外框与深色内描边来自图集。替换角色时保留命名、部件枢轴与比例，或在 `courier.dart` 重设挂点。构造参数 `skin` 的 0、1、2、3 对应猫、兔、熊、企鹅。
- **朝向**　`motion.dart` 用 0.10 秒收折、0.16 秒展开。折叠时绕竖轴转向侧面并收拢四肢。观察模型时省略 `cameraYaw`。为远处角色传入相机水平角，可保留正反面并限制侧转。踏步参数 `stride` 取 −1 到 1。
- **场景**　只用纸面材质时无需 `orbit.glb` 或 `orbit_shadows.dart`。将自己的网格以 `PaperSurface.board` 接入。投影使用几何近似，支持一个标准尺寸的信使和最多 18 个落地长方体。换地图时提供自己的 (中心 X, 中心 Z, 半宽, 半深, 高度) 列表。省略列表可去除建筑投影。角色投影形状由 `silhouette` 近似，替换身体比例时同步调整。灯光方向默认 (12,18,8)，来自原版 orbit.lighting.json。

## 来源与检查

模型原样取自仓库 `Products/paper-city/arts/models/` 的 `courier.glb` 与 `scenes/orbit.glb`。分件与着色代码改编自同一归档的 `game/lib/view/orbit.dart`、`game/shaders/press.frag`。随附仓库 MIT 许可。运行时无需原工程或联网服务。

运行 `flutter test test/paper_courier_test.dart` 检查时长、中途反向、固定朝向和相机辅助朝向。

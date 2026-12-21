# 四季小树

[English](README.md)

在 `apidemo/` 目录运行

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/fourSeasons/main.dart
```

场景从春日花期开场，每 10.8 秒循环一年。点选春、夏、秋、冬可跳到对应时刻，保留当前播放或暂停状态。点击播放按钮或按空格切换暂停。拖拽或方向键调整视角，滚轮、双指捏合或加减键缩放。系统开启减少动态效果时默认暂停。

## 场景与资源

- `cycle.dart` 计算叶量、花期、积雪、冰层和四季配色。冬季融雪跨过循环起点。
- `bonsai.dart` 创建正交相机和灯光，叠加自动运镜与手动视角。`timeline.dart` 绘制标题、季节选择器和播放按钮。
- `forms.dart` 按网格模板装配陶盆、地表、树干、花叶、石块和草丛。`growth.dart` 根据每簇树叶的生长进度更新附着的花朵与小叶，按时间采样飘落物的三维位置并计算翻转和着地姿态。
- `garden.fmat` 绘制陶土、树皮、草地、树冠和积雪。`pond.fmat` 处理涟漪、反光、冰晶和裂纹。`paper.fmat` 绘制纸色背景与盆底投影。现有 Flutter Scene 构建钩子会编译这些材质。

参考用户提供的 `four-seasons-tiny-tree/index-readable.html`，离线整理了原作生成的网格、植株分布和飘落轨迹，着色逻辑适配到 Flutter Scene。运行时直接读取本目录资源，无需网页、JavaScript 或网络连接。

`assets/garden.json` 记录网格范围、叶簇与花叶的挂接关系、雪堆和天气参数。`assets/forms.bin` 按小端序保存数据。每个网格依次包含 Float32 位置、法线、RGBA、两组 UV，以及 Uint32 三角形索引。部分网格另有固定实例矩阵和颜色。飘落轨迹以 48 Hz 存储 XYZ 样本，季节跳转时可直接定位。

运行 `flutter test test/four_seasons_test.dart` 检查季节时间点、跨年连续性、资源范围和窄屏交互。

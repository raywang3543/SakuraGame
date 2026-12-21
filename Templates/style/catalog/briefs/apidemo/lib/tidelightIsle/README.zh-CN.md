# 驮光屿 · Tidelight Isle

[English](README.md)

在 `apidemo/` 目录运行

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/tidelightIsle/main.dart
```

拖动环绕，滚轮或双指捏合缩放。松手后约 8.5 秒恢复自动环绕。空格暂停或继续航行，R 复位视角，L 开关自动环绕，H 隐藏或显示界面。右下角的三个按钮依次用于暂停、复位和固定镜头。暂停时仍可移动镜头。

## 实现

- `island.dart` 加载体素表面与实例矩阵，按父子关系装配岛屿、鲸、海鸥和云层。几何资源在后台解压，静态方块共享一个立方体网格。
- `flight.dart` 控制相机和飞行动画。`motion.dart` 计算鲸的三维轨迹与朝向。`effects.dart` 按历史轨迹更新尾迹，驱动灯光、瀑布、烟雾、落叶和水面反光。
- `sunset.fmat` 和 `cloud.fmat` 分别绘制天空与阶梯状的云层。`voxel.fmat` 叠加半球光、方向光、阴影和远雾。`glow.fmat` 绘制光束、星光及其他半透明物体。材质由现有 Flutter Scene 构建钩子编译。
- `overlay.dart` 以 Flutter 绘制灯塔标志、标题和控制栏。

## 资源

场景布局、运动参数与着色参考用户提供的《云间巨龟》`index-readable.html`。原场景生成的体素表面、逐顶点环境遮蔽颜色、方块变换与粒子初始值已离线整理到本目录。运行时不读取 HTML，不需要浏览器或网络连接。

`assets/layout.json` 的 nodes 记录各节点的父级、原点和资源范围。mesh 数组依次为字节偏移、顶点数和索引数。instances 数组为字节偏移和实例数。motions 和 trail 保存水花、树叶、星光等的运动参数。

`assets/isle.bin.gz` 解压后为小端数据。每个网格依次存储 Float32 位置、法线、RGBA 和 Uint32 三角形索引。每个实例包含列优先的 4×4 变换矩阵和 RGBA，共 20 个 Float32。

运行 `flutter test test/tidelight_isle_test.dart` 检查资源范围、节点关系与鲸的运动朝向。

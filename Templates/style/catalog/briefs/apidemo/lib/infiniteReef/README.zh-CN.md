# 无尽珊瑚海

[English](README.md)

在 `Templates/style/catalog/briefs/apidemo/` 下运行独立入口。

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/infiniteReef/main.dart
```

进入场景后镜头沿沙沟自动前进。单击画面或按空格切换巡游，停下后仍可观察水下光斑和水草。拖动可平移海床，WASD 或方向键可控制镜头移动，松开后停在当前位置。按 R 回到起点并恢复巡游。

## 实现

- `field.dart` 用网格编号生成固定种子的珊瑚簇。沿沙沟留出低矮的海星和沙地。自动巡游沿同一条曲线行进，手动平移后恢复巡游会保留横向偏移。
- `reef.dart` 把相机放在局部坐标原点上方，朝 +Z 俯视。固定俯角并限制超宽窗口的视场角，使视野始终落在一块 32 × 16 的网格上。每种模型共用一个实例批次，跨格时只重建附近的布景，平时只平移批次的父节点。
- `reef.fmat` 将镜头的累计位移加回渲染坐标，在同一位置采样海床高度、沙纹和焦散。珊瑚用根部的地形高度定位，海星贴合沙面。纹理通过重复采样器循环，水雾遮住远处布景的切换。
- `plankton.fmat` 在镜头附近循环使用一批微粒。这里没有鱼群、角色和战斗逻辑。

## 素材来源

本演示改编自仓库内的 `Products/tunhai-plus/game/lib/sea.dart`、`game/shaders/waves.vert` 和 `game/shaders/reef.frag`。沙床来自该归档的 `arts/shared/images/tex/floor1.png` 和 `floor1_n.png`，转为 WebP。模型来自 `arts/3d/models/props/` 下的同名 GLB，保留网格和 512 像素颜色贴图，去除未用的法线和金属粗糙度贴图。资源随演示放在 `assets/` 中，运行时无需读取原工程。

在 apidemo 目录执行 `flutter test test/infinite_reef_test.dart` 可检查取景范围、布景复现和长距离往返。

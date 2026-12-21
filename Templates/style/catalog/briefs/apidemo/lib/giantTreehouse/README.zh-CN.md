# 巨树树屋

[English](README.md)

在 `apidemo/` 目录运行

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/giantTreehouse/main.dart
```

拖动旋转视角，滚轮或双指捏合缩放。右键拖动、按住 Shift 拖动或双指拖动可平移。双击画面或按 R 回到正面。

## 场景

- `tree.dart` 按高度和角度生成树皮、内壁与切面。树冠使用固定随机序列，在 31 组枝叶上分布弯曲的叶片网格。
- `furnishings.dart` 按房间和结构合并网格，保留吊灯、藤蔓和火苗的独立运动轴心。`atmosphere.dart` 更新萤火虫和烟囱上方的烟雾。
- `diorama.dart` 管理相机、光照与场景更新。工程的 Flutter Scene 构建钩子编译 `timber.fmat`、`mist.fmat` 和 `air.fmat`，分别负责分层着色与室内灯光、天空渐变、透明粒子。

## 本地资源

参考用户提供的 `giant-treehouse-gemini/index-readable.html`。静态网格、摆放参数和材质图集从原场景的几何数据与程序绘制纹理离线整理而来。运行时只加载本目录的资源，无需原网页、JavaScript 或网络连接。

- `assets/shapes.bin` 以小端顺序逐个保存网格。每个网格依次包含位置、法线和 UV 的 Float32 数组，最后是三角形索引的 Uint32 数组。
- `assets/layout.json` 的 shapes 记录类型、字节偏移、顶点数和索引数。groups 中每个零件依次记录网格编号、材质名、可选颜色和列优先的 3×4 仿射矩阵。motion 只用于可动组。
- `assets/atlas.webp` 每行五格，每格有效区域为 512×512 像素，四周各有 4 像素边距。palette 记录颜色、图块编号、水平与垂直重复次数、发光强度。编号 -1 表示纯色，发光字段 -1 标记只显示内侧的卧室拱顶。

运行 `flutter test test/giant_treehouse_test.dart` 可检查网格数据范围、材质引用、变换和动画参数。

# 北行 · Northbound

[English](README.md)

在 `apidemo/` 目录运行

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/vikingLongship/main.dart
```

长船沿峡湾自动往返。按 A、D 或左右方向键接管转向，W、S 或上下方向键调速，P 切换自动航行。拖动画面环顾，滚轮缩放。C 切换跟随、环绕和电影镜头，L 切换晨光、阴天和月光。空格暂停或继续，R 重置，H 收起或恢复仪表。窄窗口和移动平台显示按住转向与调速的按钮。

- `fjord.dart` 以航道中心线、岸距和分层噪声构造山体，按河段批量放置针叶树，并采样地表高度生成瀑布和村落。
- `model.dart` 和 `longship.dart` 生成船板、龙首、盾牌、帆索与船员网格。桨手根据桨柄位置计算肘部弯曲，桨叶经过水面时记录世界坐标。
- `voyage.dart` 负责航向、岸线碰撞、运镜、光照过渡和水痕网格。`instruments.dart` 用 Flutter 绘制罗盘、章节和控制栏。
- `surface.fmat` 控制表面光照、雾、布帆变形和瀑布水流。`sky.fmat` 绘制天空。`water.fmat` 扰动实时平面反射，`foam.fmat` 绘制扩散的桨痕和尾流。四份材质由现有 Flutter Scene 构建钩子编译。

场景布局、船体曲线和运动参数参考用户提供的 `viking-longship-northbound/index-readable.html`。四张 WebP 漫反射贴图取自该文件内嵌的 `weathered_planks_Diffuse`、`forest_floor_Diffuse`、`rock_face_03_Diffuse` 和 `cliff_side_Diffuse`。原导出包的 `NOTICE.md` 未对场景资源另作授权。运行时只加载本目录的资源和编译后的材质。

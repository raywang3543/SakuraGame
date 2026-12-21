# 纸上都市

[English](README.md)

在 `apidemo/` 目录运行

```sh
flutter pub get
flutter run -d macos --enable-flutter-gpu -t lib/paperCity/main.dart
```

立体书从 38% 展开。沿书页右侧的纸条拖动拉环，松手后停在当前位置。完全展开时，拖动画面可改变观察角度。自动预览会把小城展开、收拢，再带回 38%。点击右上角的「纸声」开关可听到纸片摩擦和折页到位的声音。

方向键每次调节 1 个百分点，按住 Shift 调节 10 个百分点。Home 收拢，End 展开，空格启动或暂停预览，R 重置视角与展开程度。

## 场景与资源

以用户提供的 `paper-city/src/` 正式版为参考。原场景中的静态纸片网格和印刷图案已离线整理到本目录。运行时由 Dart 计算折叠和交互，Flutter Scene 直接渲染三维场景，无需原网页、WebView、JavaScript 或网络连接。

- `folds.dart` 用同一个拉环进度驱动各级折轴。两片侧墙向内折叠，墙间距决定屋顶坡度和屋脊高度。烟囱、旗帜和老虎窗随屋顶移动。
- `stage.dart` 装配纸片并用正交相机取景，将纸环滑轨投影到屏幕。构建钩子编译 `cardstock.fmat`，材质叠加纸纤维、接触阴影和日光投影。
- `controls.dart` 绘制标题、刻度与控制栏。`rustle.dart` 在本地合成两段 PCM 采样，用 flutter_soloud 按拖动速度改变音量与播放速率。
- `assets/press.webp` 是印刷图集。`assets/sheets.json` 按部件名记录字节偏移、顶点数和索引数。`assets/sheets.bin` 以小端序依次保存各部件的 Float32 位置、法线、RGBA、UV 和 Uint32 三角形索引。

运行 `flutter test test/paper_city_test.dart` 检查网格、反向折叠、屋脊接合、拉环投影及横竖屏控件。

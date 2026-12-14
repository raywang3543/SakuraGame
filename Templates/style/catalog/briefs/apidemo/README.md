# API Demo 演示库

在 `apidemo/` 下执行下列命令启动演示库。

```sh
flutter pub get
flutter run -d macos
```

也可执行 `flutter build macos --release`，双击 `build/macos/Build/Products/Release/apidemo.app`。macOS 的 Info.plist 已启用 Flutter GPU。

首页支持按名称、效果键和介绍搜索。点击卡片进入场景，右上角可查看介绍。点击左上角「演示库」或按 Esc 返回，保留搜索和滚动位置。独立演示仍可通过 `flutter run -d macos -t lib/qingchengRain/main.dart` 等命令运行。

## 更新演示

- 编辑上一级的 `briefs.json` 和同目录的 WebP 预览图。构建钩子自动将清单和引用的预览图打包，顺序和介绍以清单为准。请勿直接编辑生成的 `assets/briefs/`。
- 新增场景时在 `lib/<effectKey>/main.dart` 提供可独立运行的入口，并在 `lib/catalog.dart` 的 `scenes` 注册中文名称和可嵌入的场景组件。清单的 `codePath` 应为 `apidemo/lib/<effectKey>/main.dart`。未注册的卡片显示「暂未接入」。
- 更新后重新构建 App。已安装的 App 读取包内快照，不依赖仓库路径。
- 用 `flutter analyze` 和 `flutter test` 检查清单、资源和导航。

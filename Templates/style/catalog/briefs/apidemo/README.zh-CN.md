# 效果演示

[English](README.md)

在仓库根目录运行 `Skills/.venv/bin/python -B Skills/brief-search/scripts/preview.py --all` 查看 Web 演示库，或用 `--demo coralCay` 打开单项演示。脚本直接编译本工程的 `lib/main.dart`，将 Web 产物输出到 `Tools/Agent/brief-search/`。本机服务连续 10 分钟无操作后自动退出并清理对应产物。

在 `apidemo/` 下执行下列命令启动演示库。

```sh
flutter pub get
flutter run -d macos
```

也可执行 `flutter build macos --release`，双击 `build/macos/Build/Products/Release/效果演示.app`。macOS 的 Info.plist 已启用 Flutter GPU。

首页支持按名称、效果键和介绍搜索。点击卡片进入场景，右上角可查看介绍。点击左上角「演示库」或按 Esc 返回，保留搜索和滚动位置。独立演示仍可通过 `flutter run -d macos -t lib/qingchengRain/main.dart` 等命令运行。

## 更新演示

- 编辑上一级的 `briefs.json` 和同目录的 WebP 预览图。顺序和介绍以清单为准。`pubspec.yaml` 直接引用 `../briefs.json` 和每张 `../<effectKey>.webp`，增删预览图时同步更新声明。构建钩子只负责着色器和材质。
- 新增场景时在 `lib/<effectKey>/main.dart` 提供可独立运行的入口，并在 `lib/catalog.dart` 的 `scenes` 注册中文名称、可嵌入的场景组件和独立启动函数 `launch`。清单的 `codePath` 应为 `apidemo/lib/<effectKey>/main.dart`。Web 链接 `?demo=<effectKey>` 调用对应的独立启动函数。
- 更新后重新构建 App。已安装的 App 读取包内快照，不依赖仓库路径。
- 用 `flutter analyze` 和 `flutter test` 检查清单、资源和导航。

# Flutter WebGPU 补丁

[English](README.md)

本目录保存 Flutter **3.50.3** 的本地定制补丁。它让 Flutter Web 和 Flutter Scene 在启动时分别优先尝试 WebGPU，并在初始化失败时回退。已发布的游戏需要重新构建、部署才会使用新补丁。只运行 GameHub 或游玩已构建的游戏，无需安装。

**[`restore.py`](flutter-webgpu-3.50.3/restore.py) 用于重新安装 WebGPU 定制。** 它会修改本机 Flutter SDK、Web 编译缓存和 Pub 缓存，影响共用这些目录的其他项目。想切回官方版本，请看文末的[切回官方环境](#切回官方环境)。

## 两层补丁各自做什么

| 层级 | 代码入口 | 启动行为 |
| --- | --- | --- |
| Flutter Web 界面与 2D 绘制 | [loader.js](flutter-webgpu-3.50.3/renderer/loader/loader.js)、[graphite_loader.js](flutter-webgpu-3.50.3/renderer/loader/graphite_loader.js) | 存在兼容的 CanvasKit 构建时尝试 Skia Graphite。环境不支持、探测失败或超过 8 秒，继续 Flutter 原有的渲染器选择流程。 |
| Flutter Scene 3D 场景 | [platform_backend.dart](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/web/platform_backend.dart)、[backend.dart](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/api/backend.dart) | 默认创建 WebGPU 后端，初始化失败或超过 6 秒时改用 WebGL 2。 |

两层独立选择后端。界面使用 WebGPU 时，3D 场景仍可能回退。上述超时只适用于启动阶段。

## 快速安装

以下命令从 SakuraGame 仓库根目录执行。准备 **Python 3.12.x**（含 `venv`）、**Node.js 24.x**、npm、Bash 和 `patch`，详见[部署说明](../../Books/Deployment.md#environment-and-tool-versions)。已在 macOS 上验证。使用 Linux 时需具备相同工具和 Flutter SDK 目录结构。Windows 原生环境不适用这套 Bash 脚本。

首次使用时运行[环境脚本](setup.sh)。它会在 `Tools/WebGPU/.venv` 创建独立的 Python 环境，检查当前 `PATH` 上的 Node.js 并打印两个版本。可重复执行，无需激活环境。虚拟环境由 Git 忽略，换机器或移动仓库时请在新位置重建。使用 nvm 时可先执行 `nvm use 24`。

```bash
bash Tools/WebGPU/setup.sh
```

安装前备份本地修改，或使用独立的 SDK 与 Pub 缓存。确认 `flutter --version` 显示 **3.50.3**，并确保 `dart` 来自同一 SDK。已用[项目 3D 模板](../../Templates/project/packages/engine3d/pubspec.yaml)下载两个 Scene 包时，可跳过下面两条 `dart pub cache add` 命令。

```bash
flutter --version
flutter precache --web
dart pub cache add scene_core --version 0.25.0
dart pub cache add scene3d --version 0.25.0
Tools/WebGPU/.venv/bin/python -B Tools/WebGPU/flutter-webgpu-3.50.3/restore.py
```

仅需要 Flutter Web 界面和 2D 绘制时，执行上面的两条 Flutter 命令后，单独运行以下命令即可。此入口自动准备同一个虚拟环境，不读写 Scene 包。

```bash
bash Tools/WebGPU/flutter-webgpu-3.50.3/renderer/install.sh
```

## 安装到哪里

补丁资源按脚本所在目录查找，移动仓库后无需编辑脚本。安装时终端会打印实际使用的目录。

| 目标 | 定位规则 |
| --- | --- |
| Flutter SDK | 优先使用 `FLUTTER_ROOT`。未设置时从 `PATH` 查找 `flutter`，解析符号链接后从 `bin/flutter` 推导 SDK 根目录。显式指定的目录无效时会停止。 |
| Flutter Web 缓存 | 使用同一个 SDK 的 `bin/cache/flutter_web_sdk`，并用该 SDK 内的 Dart 工具重建编译缓存。 |
| Pub 依赖 | 默认使用 `~/.pub-cache/hosted/pub.dev`。设置 `PUB_CACHE` 后使用其下的 `hosted/pub.dev`。 |
| esbuild | 优先使用随包版本。缺失或平台不匹配时，安装器在临时目录按锁文件执行 `npm ci`，可能需要联网。 |
| 3D 着色器工具 Tint | macOS 完整安装会校验随包的 `tint` 并复制到 `scene3d-0.25.0/tool/`。构建时按 [tint_binary.dart](flutter-webgpu-3.50.3/scene/scene3d-0.25.0/lib/src/generated_assets/tint_binary.dart) 查找适合当前平台的文件，找不到时使用缓存或下载。项目的 `flutter_scene_tint` 配置和环境变量 `FLUTTER_SCENE_TINT` 可依次优先指定自定义工具。 |

**多套 SDK 或使用版本管理器时**，先在同一终端执行以下设置，再运行快速安装命令。将示例目录换成实际 SDK 根目录，其中应包含 `bin/flutter`。如沿用默认 Pub 缓存，省略最后一行。

```bash
export FLUTTER_ROOT="$HOME/development/flutter"
export PATH="$FLUTTER_ROOT/bin:$PATH"
export PUB_CACHE="$HOME/.pub-cache-sakuragame"
```

后续构建和 IDE 也要使用相同的 SDK 和 Pub 缓存。若以前手动设置过指向旧目录的 Tint 路径，先执行 `unset FLUTTER_SCENE_TINT`，并检查终端启动配置。

## 重复安装与升级

完整安装会先核对 9 个 Scene 源文件，再构建加载器、应用[离屏绘制补丁](flutter-webgpu-3.50.3/renderer/offscreen.patch)并重建 Web 编译缓存，最后写入 Scene 补丁。旧版补丁中带固定路径的 Tint 源文件可直接升级。遇到未知的本地源码修改时，先对比并保留改动。安装分步写入，中断时不会自动撤销已完成的步骤。

## 验证安装

用随附的[离屏绘制测试](flutter-webgpu-3.50.3/renderer/check/lib/main.dart)检查图片合成、像素读取和 PNG 导出。

```bash
(
  set -e
  python="$PWD/Tools/WebGPU/.venv/bin/python"
  cd Tools/WebGPU/flutter-webgpu-3.50.3/renderer/check
  flutter pub get
  flutter build web --release --no-web-resources-cdn
  "$python" -m http.server 8080 --bind 127.0.0.1 --directory build/web
)
```

打开 [本地测试页](http://127.0.0.1:8080/)，查看浏览器标签页标题。测试结束后按 `Ctrl+C` 停止服务。

- **`PASS`** 表示离屏测试通过。回退路径也可能通过，因此还需在浏览器控制台执行 `typeof window.flutterCanvasKit?.renderGraphite === 'function'`。返回 `true` 表示该测试页已加载定制 Graphite 后端。
- **`ERROR …` 或停在 `START`** 时，查看控制台报错和网络请求，检查 `canvaskit/graphite.js` 与 `graphite.wasm` 是否可访问。也可检查 `window.isSecureContext` 和 `navigator.gpu`。
- **3D 场景** 需要另用实际 3D 工程验证。完成场景初始化后，在 Dart 调试器中检查 [useWebGpuBackend](flutter-webgpu-3.50.3/scene/scene_core-0.25.0/lib/src/gpu/api/backend.dart) 的值。随附测试只覆盖 Flutter Web 层。

## 维护与排错

日常安装直接使用预编译文件。只有修改原生渲染器时才需要联网重建，另需 `shasum`、`tar` 和 `unzip`。重建脚本自动准备独立环境，通过随包的 emsdk 仅安装 Emscripten 4.0.7 编译器组件（`releases-4.0.7`），沿用本工具的 Python 3.12.x 和 Node.js 24.x。

| 情况 | 处理方式 |
| --- | --- |
| Python 或 Node.js 版本错误 | 检查 `python3.12 --version` 和 `node --version`，然后执行 `bash Tools/WebGPU/setup.sh`。若已有虚拟环境损坏或版本不符，先移走 `Tools/WebGPU/.venv` 再重建。 |
| `Invalid Flutter SDK` 或 `Expected Flutter 3.50.3` | 核对打印的 SDK 路径与版本。遇到版本管理器包装脚本时，设置 `FLUTTER_ROOT` 指向实际 SDK。 |
| `Missing Web SDK` | 使用目标 SDK 执行 `flutter precache --web`。 |
| 缺少 Scene 文件 | 核对报错路径、`PUB_CACHE` 和两个 Scene 包的版本。仅装 2D 补丁时使用 `renderer/install.sh`。 |
| `Local edits at …`、`Unexpected SDK sources …` 或 `Patch mismatch …` | 保留本地修改，核对 SDK 与依赖版本，并对比原文件。不要跳过校验强行覆盖。 |
| Flutter 更新或 Pub 缓存重建 | 重新检查版本和补丁。当前补丁按 3.50.3 制作，升级到其他版本需先重新适配。 |
| 修改了 [native.cpp](flutter-webgpu-3.50.3/renderer/native.cpp) | 执行 `bash Tools/WebGPU/flutter-webgpu-3.50.3/renderer/rebuild.sh` 重新生成 `renderer/out/graphite.js` 和 `graphite.wasm`，再安装。 |

## 切回官方环境

当前没有一键卸载脚本。[originals/](flutter-webgpu-3.50.3/originals/) 保存了原版加载器和 Scene 包，未覆盖完整 SDK 和所有编译缓存。仅复制该目录无法完整撤销补丁。

要在保留现有环境的同时切回官方版本，可将终端和 IDE 指向全新安装的官方 Flutter SDK，更新或取消 `FLUTTER_ROOT`，设置独立的空 `PUB_CACHE`，取消本次设置的 `FLUTTER_SCENE_TINT`，再进入游戏工程执行 `flutter pub get` 并重新构建。若安装前已完整备份 SDK 和 Pub 缓存，也可使用该备份还原。

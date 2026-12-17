# SakuraGame 部署说明

按本文可在 macOS、Linux 或 Windows 上启动 GameService，将已构建的 Web 游戏放入游戏库，并从浏览器或 GameClient 游玩。命令默认从 SakuraGame 仓库根目录运行。Windows 批处理示例使用命令提示符（cmd.exe）。

## 1. 准备目标环境

开始前确认目标机器、部署目录、要部署的 Git 提交或标签，以及玩家从哪里访问。只启动空游戏库时，到第 3 步即可。要交付可玩的游戏，还需要已发布产物的位置和游戏的 slug。远程部署时，执行者需要能登录目标机器并写入部署目录。

按下文准备工具。部署 GameService 还需安装 Git 以获取项目。可从 [Node.js 官方下载页](https://nodejs.org/en/download) 选择对应操作系统和架构的安装包。

### 环境与工具版本

2026-12-10 核对

#### Web 游戏开发与游戏库

- 建议使用 **Flutter SDK stable 3.47.5**（自带 Dart 3.13.4）。游戏模板和 `GameClient` 均要求 Dart `>=3.13.4 <4.0.0`，`GameClient` 的依赖锁文件还要求 Flutter `>=3.47.0`。选择 Flutter 版本时需同时满足 Dart 约束。依据 `Templates/project/game/pubspec.yaml` 和 `GameClient/project/pubspec.lock`。
- 建议使用 **Python 3.12.x**，本机为 3.12.16。新建、重做和发布脚本通过 `python3` 执行。`audio-make` 要求 Python 3.12 或更高版本，使用该技能时还需安装其 Python 依赖。依据 `Skills/audio-make/requirements.txt`。
- 建议使用 **Node.js 24.x**。本机验证版本为 Node.js 24.22.1、npm 11.19.1 和 pnpm 10.30.1。`GameService` 继续使用 npm。
- `ThirdParty/` 的六个工具各自声明 `pnpm@10.30.1`。没有 pnpm 时可用 `npm install --global pnpm@10.30.1` 安装。在所需工具的根目录运行 `pnpm install --frozen-lockfile`，可用 `pnpm store path` 核对共享存储。[BehaviorTrees](Books/thirdParty/behaviortrees.md) 默认只安装 MCP 依赖，可用 `pnpm run mcp:test` 自检。网页与桌面启动脚本自动补装所需依赖。经典编辑器使用独立的 npm 和 gulp 3 工具链。

只部署已构建的 Web 游戏时，服务器准备 Node.js 和 `GameService` 的 npm 依赖即可。开发和试玩时准备浏览器。

#### Android 客户端构建

- 安装 **Android SDK Platform API 36**（`android-36`）、Build-Tools 36.0.0 和 NDK 28.2.13676358。`GameClient` 从 Flutter SDK 读取 Android API 和 NDK 版本。Flutter 3.47.5 对应 `compileSdk=36`、`targetSdk=36`、`minSdk=24`。
- **JDK 最低为 17**，建议使用 JDK 21，本机为 OpenJDK 21.0.10。项目使用 AGP 9.1.0 和 Gradle Wrapper 9.3.1，Java 和 Kotlin 的编译目标均为 17。依据 `GameClient/project/android/` 中的 Gradle 配置及 [AGP 9.1 兼容表](https://developer.android.com/build/releases/agp-9-1-0-release-notes)。

#### iOS 和 macOS 客户端构建

- 使用 Xcode 27.2 时，开发机须为 Apple 芯片 Mac，系统满足 **macOS Tahoe 26.6 或更高版本**。本机为 macOS 27.2.1。见 [Xcode 系统要求](https://developer.apple.com/xcode/system-requirements)和 [Xcode 27 发布说明](https://developer.apple.com/documentation/xcode-release-notes/xcode-27-release-notes)。
- 建议使用 **Xcode 27.2**，本机为 27.2（27B52），随附 iOS 和 macOS 27.2 SDK。仓库未锁定 Xcode 的最低版本。`GameClient` 工程设置的应用部署目标为 iOS 15.0 和 macOS 12.0。依据 `GameClient/project/ios/` 和 `GameClient/project/macos/` 中的 Xcode 工程配置及 [Xcode 27.2 发布说明](https://developer.apple.com/documentation/xcode-release-notes/xcode-27_2-release-notes)。

#### Windows 客户端构建

使用 Flutter SDK、Visual Studio 2022 的「使用 C++ 的桌面开发」工作负载和 Windows SDK。需要时在 Windows 设置中开启开发者模式以允许创建插件符号链接。建议将 `nuget.exe` 加入 PATH。打包脚本使用 Windows PowerShell 将完整程序目录压缩为 ZIP。

运行端需要 Windows 10 1809 或更新版本和 [Microsoft Edge WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/)。Windows 版通过 [webview_flutter_windows](https://pub.dev/packages/webview_flutter_windows/versions/1.3.2) 在同一窗口中打开游戏库和游戏。

#### 核验范围

版本来自仓库配置、本机工具输出和官方兼容表。`flutter doctor -v` 的 Android 工具链检查通过，Xcode 检测到 27.2，但未能读取已安装的模拟器运行环境。本次未构建客户端。

## 2. 获取项目并安装依赖

在目标机器上进入部署目录的上一级，运行以下命令。已有工作副本时直接进入仓库根目录。如指定了版本，在安装依赖前检出对应提交或标签。

```sh
git clone https://github.com/raywang3543/SakuraGame.git
cd SakuraGame
git rev-parse HEAD
npm --prefix GameService install --omit=dev
mkdir -p GameService/apps
```

记录 `git rev-parse HEAD` 的输出，便于后续更新和回滚。Git 忽略整个 `GameService/apps/` 目录，包括游戏图标。新检出后，按第 4 步恢复完整的游戏目录。需要完整开发工程和配套工具时，按 [README 的克隆说明](README.md#克隆完整项目) 初始化子模块。

## 3. 启动 GameService

```sh
./GameService/start.sh --no-openbrowser
```

在 Windows 上首次启动时，先安装项目本地依赖。启动脚本自动创建缺失的 `apps` 目录。

```bat
npm --prefix GameService install --omit=dev
GameService\start.bat --no-openbrowser
```

`GameService\instal.bat` 与 `instal.sh` 一样用于全局安装 `yumu-static-server`，本项目的游戏库使用仓库内的服务代码和本地依赖。

服务在前台运行，访问日志和错误显示在启动终端，按 `Ctrl+C` 停止。默认端口为 `9000`，启动时会打印实际监听地址。若端口已被占用，服务会尝试下一个端口。以日志中的实际端口为准，并相应调整浏览器地址、客户端或代理配置。

- **服务器本机**使用 `http://127.0.0.1:9000/`。
- **同一局域网内的设备**使用 `http://服务器局域网IP:9000/`。将 IP 和端口替换为目标机器的实际值，并确认设备能访问该端口。
- **需要持续运行时**，由目标系统的服务管理器运行同一脚本。使用仓库中的绝对脚本路径，确保服务账号能找到 `node` 并读取游戏产物，保留标准输出和错误日志。需要开机自启时在服务管理器里启用。
- **提供公网访问时**，配置域名和 HTTPS，由反向代理将站点根路径转发给 GameService，保留 `/<slug>/`、`/icons/` 和 `/_portal/` 资源路径。公网入口仅提供浏览和游玩所需的 `GET` 和 `HEAD`，局域网游戏删除入口留在管理网络。部署记录里写明实际域名、上游端口和日志位置。

## 4. 同步已有游戏或发布新游戏

从原服务器或发布包按 slug 复制整个游戏目录，包含入口 `index.html`、图标、资源和隐藏的 `.build-deployment.json`。游戏库会读取其中的类型、游戏 ID 和发布时间。

| 内容 | 目标位置 |
| --- | --- |
| Flutter Web 构建产物，含原有的 `.build-deployment.json` | `GameService/apps/<slug>/` |
| 游戏目录内的卡片图标 `icon.webp` 和 `icon.png` | `GameService/apps/<slug>/icons/` |
| 需要支持重做时的源码归档和索引 | `Templates/product/<slug>/` 和 `Templates/product/index.json` |

首次部署时，假设已将发布包解压到 `/path/to/release`，且发布包中的 `apps/` 按 slug 存放。将示例路径和 slug 换成实际值，从仓库根目录运行下面的复制命令。

```sh
release_dir=/path/to/release
game_slug=example-game
mkdir -p "GameService/apps/$game_slug"
cp -R "$release_dir/apps/$game_slug/." "GameService/apps/$game_slug/"
```

若使用旧版发布包，将旧包中按 slug 单独存放的游戏卡片图标合并到对应游戏的 `icons/` 子目录，保留 Flutter 自带的 `Icon-*.png`。站点图标仍在 `GameService/icons/site/`。

复制完成后刷新游戏库。游戏访问路径是 `/<slug>/`，应与构建产物的 Web base href 一致。迁移时沿用原 slug。要从 `project/` 构建新游戏，按仓库的验收和发布流程完成构建、图标安装和归档。[项目协作指南](AGENTS.md) · [游戏发布流程](Skills/publish-game/SKILL.md)

游戏依赖多人联机时，还要按该游戏的配置部署信令服务，并从两个玩家设备确认能建房和加入。使用仓库自带的信令时，参考 [GameNet](Templates/project/packages/GameNet/README.md)。

## 5. 连接 GameClient

在 Android、iOS、macOS 或 Windows 客户端打开右下角「设置」，填入服务的 IP 或主机名及端口。以同一局域网内的 Android 真机为例，服务器地址为 `192.168.1.10:9000` 时，主机填 `192.168.1.10`，端口填 `9000`。`10.0.2.2` 是项目给 Android 模拟器预设的宿主机地址。

客户端优先使用设备上已保存的服务器设置。没有有效的已保存地址时，`GameClient/Build/` 下的 Shell 和批处理构建脚本按以下顺序预设地址。

1. 若构建时指定了环境变量 `GAME_SERVICE_URL`，使用该完整 URL，跳过自动检测。GameService 部署在其他机器、使用 HTTPS 或端口不是 9000 时，请手动指定。
2. 否则，构建脚本使用 Node.js 检测构建机器的局域网 IPv4 地址。只有一个候选时自动使用 `http://<IP>:9000/`。有多个候选时，按网卡名称和 IP 选择序号，直接回车可跳过。非交互构建遇到多个候选时列出地址并跳过选择。
3. 跳过选择、没有安装 Node.js 或检测失败时，沿用客户端的平台默认值。Android 使用 `http://10.0.2.2:9000/`，macOS 和 Windows 使用 `http://127.0.0.1:9000/`。

在仓库根目录执行 `node GameClient/Build/get-lan-ip.js` 可以在 macOS 或 Windows 上单独查看或选择地址。自动检测只在构建时执行，服务器 IP 变化后可在客户端设置中更新。直接运行 Flutter 构建命令时，仍需通过 `--dart-define=GAME_SERVICE_URL=<服务首页完整 URL>` 预设地址。

```bash
# 自动检测构建机器的局域网地址
./GameClient/Build/build-android.sh
./GameClient/Build/build-macos.sh

# 手动指定服务首页
GAME_SERVICE_URL=http://192.168.1.10:9000/ ./GameClient/Build/build-android.sh
```

Android APK 使用已有签名时，将签名配置放在 `GameClient/Build/key.properties`，其中 `storeFile` 的相对路径以该目录为基准。Android 构建脚本将产物复制到 `GameClient/Build/app-release.apk`。构建工具版本见 [Android 客户端构建](#android-客户端构建)。

### 从 Windows 打包

从仓库根目录按目标选择一条命令。两个入口都调用 `build-common.bat`。macOS 客户端仍在 Mac 上运行 `build-macos.sh` 构建。

```bat
GameClient\Build\build-windows.bat
GameClient\Build\build-android.bat
```

Windows 包输出到 `GameClient\Build\Release\SakuraGame-windows-x64.zip` 或 `SakuraGame-windows-arm64.zip`。解压整个目录后运行 `SakuraGame.exe`，保留旁边的 DLL 和 `data` 目录。要指定其他服务器，可在同一个命令提示符窗口中执行以下命令。

```bat
set "GAME_SERVICE_URL=http://192.168.1.10:9000/"
GameClient\Build\build-windows.bat
set "GAME_SERVICE_URL="
```

### Windows 工具入口

先初始化子模块，并按上文准备 Node.js 24 和 pnpm 10.30.1。桌面端使用[共享 Electron 运行时](README.md#共享-electron-运行时)，首次启动需要网络或已缓存的压缩包。下列路径相对于仓库根目录。更多参数见[配套工具文档](Books/thirdParty/)。

| 项目目录 | 批处理入口 | 用途 |
| --- | --- | --- |
| `Skills\svg-make\scripts` | `ensure_env.bat` | 创建或复用 Python 3.10+ 虚拟环境，输出解释器路径 |
| `ThirdParty\BehaviorTrees` | `start-service.bat [端口]`、`start-client.bat` | 网页默认 7007，桌面使用 Electron |
| `ThirdParty\BehaviorTrees` | `build-deploy.bat` | 合并经典编辑器和内容站到 `deploy`。使用 Node.js 24 和 pnpm，另用 `CLASSIC_NODE_DIR` 指定含 `node.exe` 和 npm 的 Node.js 16–22 目录供 gulp 使用 |
| `ThirdParty\BehaviorTrees\apps\editor\scripts\btcpp-check` | `run.bat` | 使用 curl、Vitest 和 Docker Linux 容器检查 BT.CPP 导出，先在子模块根目录运行 `pnpm run setup:web` |
| `ThirdParty\MidiConverter` | `start-service.bat [端口]`、`start-client.bat` | 网页默认 7002，桌面支持 Electron 参数 |
| `ThirdParty\Material2D` | `start-service.bat [端口]`、`start-client.bat` | 网页默认 7010，开发服务固定为 7009。[材质工具说明](Books/thirdParty/material2d.md) |
| `ThirdParty\DualGridTiles` | `start-service.bat [端口]`、`start-client.bat` | 网页默认 7011，静态服务只需 Node.js 24。[双网格地图编辑器说明](Books/thirdParty/dualgridtiles.md) |
| `ThirdParty\PlinkFX` | `start-service.bat [端口]`、`start-client.bat [链接]` | 网页默认 7003，桌面支持带引号的音效链接 |
| `ThirdParty\VegetationStudio` | `start-service.bat web`、`start-service.bat mcp [参数]`、`start-client.bat` | 网页默认 7006，也可启动 MCP 或桌面端 |

## 6. 交付前检查

1. 从玩家实际使用的网络打开游戏库首页。空库部署应显示空状态，带游戏部署应显示预期的游戏卡片、图标和分类。
2. 从卡片进入游戏，再直接打开 `/<slug>/`，确认页面和资源加载并实际走通一轮核心玩法。
3. 若交付 GameClient，从目标设备打开同一游戏库并进入游戏。若要求服务开机自启，在目标机器重启后确认可再次访问。
4. 记录实际服务地址、部署提交、已部署的游戏 slug，以及交付范围内的检查结果。

## 7. 更新、回滚与排错

- **更新前**记录现有代码提交、启动方式和地址。在部署目录外保留同一版本的 `GameService/apps/` 和 `GameService/icons/`，包括隐藏发布记录。也保存该次安装生成的 `GameService/package-lock.json`，它受 Git 忽略。支持重做时，同时备份 `Templates/product/` 和其中的索引。
- **更新时**先准备新版本的代码、依赖和完整游戏目录，再切换服务或替换对应 slug 的目录。沿用已有 slug 时，整目录替换可以避免混入旧版资源。更新后按第 6 节检查。
- **回滚时**停止当前服务，恢复上一版代码、游戏产物、图标和所需归档。将保存的锁文件放回 `GameService/`，运行 `npm --prefix GameService ci --omit=dev` 恢复依赖，再用原配置启动。从玩家使用的网络复验。

| 现象 | 检查位置 |
| --- | --- |
| 服务启动失败 | 确认 `node` 在运行账号的 `PATH` 中，依赖已安装，且 `GameService/apps/` 存在。查看启动日志。 |
| `9000` 无法访问或打开了其他服务 | 从启动日志确认 GameService 的实际端口，核对代理和客户端地址。 |
| 首页没有预期的游戏 | 确认 `GameService/apps/<slug>/index.html` 存在，且 slug 对应的是普通目录。缺少类型时检查 `.build-deployment.json`。 |
| 卡片显示默认图标 | 检查 `GameService/apps/<slug>/icons/` 中的文件名，并访问 `/<slug>/icons/icon.webp` 或 `/<slug>/icons/icon.png`。 |
| 游戏页面打开但资源加载失败 | 检查 `index.html` 的 base href 是否为 `/<slug>/`，确认资源已完整同步，代理保留了请求路径。 |
| 本机能打开，真机连不上 | 在真机浏览器先打开服务地址，核对局域网 IP、实际端口、客户端已保存的设置及目标机器的网络访问规则。 |

游戏库目录和资源路径详见 [GameService README](GameService/README.md)。

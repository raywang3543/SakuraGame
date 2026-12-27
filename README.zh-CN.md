# SakuraGame

[English](README.md)

SakuraGame 是一个用 AI Agent 协作制作游戏的项目。你可以从一句玩法构想开始，做出能在浏览器里游玩的 2D 或 3D 游戏，也可以从游戏库里选一款已发布的作品，在原作的基础上制作新版本。

## 项目能做什么

- **把创意整理成游戏方案。** Agent 会通过提问和你一起确定玩家要做什么、怎么操作、如何获得反馈，并把美术、声音和验收要求写进方案。只有一个初步想法也可以开始，已有的设定可以直接告诉 Agent。
- **把方案做成可试玩的游戏。** Agent 按确认过的方案实现玩法、界面和所需资源，并检查玩家能否走通核心玩法。验收结果会说明哪些功能已经通过、哪些需要调整或补验。
- **在原作基础上重做。** 可以沿用原作的核心玩法，只调整关卡、难度、操作或美术，也可以重新设计玩法。重做从原作的副本开始，新版本作为独立作品发布，原作仍可游玩。
- **浏览和游玩已发布的作品。** 游戏库集中展示已发布的游戏，可以按名称搜索、按 2D 或 3D 分类，在浏览器中直接游玩。有归档的作品也可以从游戏库发起重做。

## 项目亮点

SakuraGame 是基于 Flutter 的开源 AI 游戏开发框架。**从需求确认、策划评审、开发自测、独立验收到发布归档，整个过程遵循商业游戏开发的项目推进流程。** [流程化管理](AGENTS.md)明确了每个阶段的职责、交付物和验收条件。即使没有开发经验，你也可以从一句话开始，让 AI 根据内置的开发知识追问细节，由你确认方案、需求变更和发布。

| 能力 | 实际用法 |
| --- | --- |
| Flutter 界面布局 | AI 根据参考图或文字，用 Dart 声明组件层级和尺寸约束。用 `Stack` 叠加 HUD，用 `LayoutBuilder` 和 `SafeArea` 适配不同屏幕。 |
| [WebGPU 渲染](Tools/WebGPU/README.zh-CN.md) | 应用 Flutter 3.50.3 补丁并重新构建后，界面与 2D 绘制（Skia Graphite）和 3D 场景（Flutter Scene）在兼容浏览器中各自优先尝试 WebGPU。初始化失败时，前者沿用 Flutter 默认选择，后者回退到 WebGL 2。 |
| [九个游戏模块](Books/packages/) | Flame 2D 与 Flutter Scene 3D 共用资源、音频和输入插件，按需接入关卡配置、行为树 AI、多人同步和 XR 空间交互。 |
| 可编辑的游戏资产 | 没有专用生成模型时，AI 也能编写乐谱并导出 MusicXML 和 MIDI、合成音效、绘制 SVG、生成材质贴图，以及用程序搭建场景和调整光照。 |
| [独立验收](Books/QualityStandards.md) | 每轮由新的审查 Agent 试玩、回听混音并核对性能，返修后重新验收。各主要场景的美术和音频须分别达到 95 分，单项至少 90 分。默认性能基准要求在 1080p、关闭垂直同步时平均至少达到 60 FPS，正式配置另测 10 分钟。 |
| [七款可视化工具](Books/thirdParty/) | AI 通过 MCP 批量调整参数，你可以制作像素动画，编辑行为树、地图和植被，实时预览材质光照，试听音乐和音效。 |
| [可复用的效果库](Templates/style/catalog/briefs/briefs.json) | 将外部参考或项目中的技法做成独立演示，保留截图和源码。库中已有 16 项示例。小参数模型可复用前沿模型写好的着色器和动画逻辑，在相同渲染条件下复现效果。 |
| [GameHub 游戏库](GameHub/README.md) | 在适合大屏的网页中浏览封面、试听主题曲、按名称搜索或按 2D、3D 筛选。退出全屏游戏后保留浏览位置。 |
| [本地发布与联机](Books/packages/GameNet.md) | 验收通过后，一句话即可授权 AI 发布到本地 GameHub。家人通过局域网用浏览器访问，服务端统一更新，无需逐台安装。联机作品配好信令服务后，支持 2 至 4 人通过 WebRTC 联机、同步对局和断线重连。 |
| [跨平台打包](Skills/release-game/SKILL.md) | 同一工程可发布到 Web，打包为 Android APK、iOS IPA、macOS 和 Windows 应用、[Steam 版（Windows 和 macOS）](Templates/SDK/GameSteam/README.zh-CN.md)，或导出 Bilibili Toy（B 站小玩法）工程与 ZIP 包。 |
| [多设备操作](Books/packages/GameInput.md) | 将虚拟摇杆、触控按钮、键盘和浏览器标准手柄映射到游戏动作，支持摇杆死区与手柄热插拔。鼠标点击和拖动可按玩法绑定。 |

## 克隆完整项目

主仓库和七个工具仓库均已公开，可以直接用 HTTPS 克隆。

### 首次克隆

```bash
git clone --recurse-submodules https://github.com/raywang3543/SakuraGame.git
cd SakuraGame
git submodule status --recursive
```

这会把 BehaviorTrees、MidiConverter、PlinkFX、VegetationStudio、Material2D、DualGridTiles 和 [Piskel](https://github.com/raywang3543/piskel) 检出到 `ThirdParty/`，使用主仓库锁定的提交。最后一条命令会列出七个子模块及当前检出的提交。

[Material2D](Books/thirdParty/material2d.md) 可从普通图片生成材质贴图并实时预览光照。[DualGridTiles](Books/thirdParty/dualgridtiles.md) 可编辑双网格地形并导出 engine2d 地图资源包。

### 已克隆主仓库

如果已经用普通 `git clone` 下载主仓库，在仓库根目录运行：

```bash
git submodule update --init --recursive
```

以后拉取主仓库的新版本后，再运行同一条命令来同步子模块版本。各工具的依赖、启动命令和 MCP 配置见 [配套工具文档](Books/thirdParty/)。

从已初始化 `Tools/` 子模块的版本升级后，旧检出可能留在 `Tools/`。如果旧版把 Material2D 或 DualGridTiles 作为普通目录管理，请先保存本地修改，再运行 `git pull --no-recurse-submodules`。若拉取后对应目录仍有依赖、配置或构建产物，将残留目录移到仓库外备份，再运行 `git submodule update --init --recursive`。

### 安装工具依赖

所有技能共用[同一个 Python 环境](Skills/README.zh-CN.md#公共-python-环境)。安装 Python 3.12.x 后，在仓库根目录运行 `python3.12 -B Skills/setup_env.py`，PowerShell 使用 `py -3.12 -B Skills\setup_env.py`。

使用 Node.js 24 和 pnpm 10.30.1。七个工具可以单独克隆、安装和运行。每个仓库保留自己的 `pnpm-lock.yaml` 和 `node_modules`，同一用户在同一磁盘上默认复用 pnpm 存储。只需安装要用的工具，例如 Material2D。

```sh
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
pnpm store path
pnpm start
```

从 npm 迁移时，先移走该工具旧的 `node_modules`，再按锁文件安装。更新子模块后，如果锁文件有变化，重新执行安装命令。

[BehaviorTrees](Books/thirdParty/behaviortrees.md) 默认只安装本地 MCP 所需依赖。在 `ThirdParty/BehaviorTrees` 运行 `pnpm run mcp:test` 可检查六个工具。网页和桌面启动脚本会按需安装依赖。需要 CLI 时运行 `pnpm run setup:cli`，需要完整开发环境时运行 `pnpm run setup:dev`。BehaviorTrees 的所有命令统一使用 Node.js 24.x。

### 共享 Electron 运行时

安装依赖后，在任一工具根目录运行 `pnpm run client`，也可使用 `./start-client.sh` 或 Windows 的 `start-client.bat`。首次启动按需下载并校验 Electron。仅使用网页时无需准备 Electron。

七个子模块通过父目录的 `ThirdParty/.shared-electron` 标记共用 `ThirdParty/.electron/<版本>/<平台>-<架构>/`。单独克隆的工具会使用自己仓库的 `.electron/`。这些目录均由 Git 忽略。手动打包的独立应用仍自带运行时。

从旧版本升级后，在各工具中执行 `pnpm install --frozen-lockfile`。如果之前已启动过桌面端，pnpm 可能保留旧的解压目录。关闭桌面客户端后，可移走该工具旧的 `node_modules` 再安装，验证成功后清理备份。在已安装依赖的各工具目录运行 `node -p "require('electron')"` 可核对共享路径。在 `ThirdParty/piskel/` 运行 `pnpm run client:test` 可检查编辑器和启动脚本。

升级 Electron 时，同步更新七个仓库的版本、`patches/electron.patch` 和锁文件。每个仓库自带补丁，以便独立安装。

## 部署游戏库

在新机器上启动游戏库、迁移已发布的游戏或验证其他设备的浏览器访问，请按 [SakuraGame 部署说明](Books/Deployment.md) 操作。

## 如何使用

在 Codex、Claude Code、DeepSeek Harness、WorkBuddy 或其他能打开本地项目的 AI Agent 中，将仓库根目录设为当前项目。新建对话，请 Agent 先阅读[项目的协作说明](AGENTS.md)，再根据它的提问逐步推进。

### 创建新游戏

直接描述你想做的游戏。可以先说主题、玩家要做的事，以及你已经想好的操作方式或画面风格。

> 帮我创建一款 2D 夜市送餐游戏。玩家骑自行车穿过小巷，要赶在餐点变凉前送到顾客手里。先和我一起定玩法。

### 重做已发布的游戏

在游戏库中找到原作，点击「重做」，将复制的提示词粘贴到 Agent 的对话里，再补充你想保留和修改的内容。也可以直接提供原作的游戏 ID。

> 帮我重做游戏 `<原作游戏 ID>`。保留送餐玩法，缩短前几关的路线，把夜市改成雨天场景。

新建和重做游戏时，问卷最后一题会询问本次开发的总时长。可选 **30分钟、1小时、5小时、无限、自定义**。自定义可填“90 分钟”等带单位的时长。策划、开发和返修合计占 85%，独立验收占 15%。各阶段用时按[预算比例](Books/QualityStandards.md#active-development-time)换算。选择无限时仍记录用时，等待你确认的时间不计入预算。

### 确认方案和试玩结果

1. **确认方案。** Agent 交付游戏规划后会暂停。你可以指出要修改的内容，或确认继续制作。
2. **查看验收结果。** 制作完成后，查看 Agent 的检查结果，也可以亲自试玩。需要调整时，告诉 Agent 你在哪一步遇到了什么问题，修改后会重新验收。
3. **确认发布。** 验收通过后，明确告诉 Agent 可以发布。发布完成后会得到游戏链接和游戏 ID，之后可以用它们游玩或发起下一次重做。

## 许可说明

SakuraGame 的原创代码和文档采用 [MIT 许可证](LICENSE)。第三方代码和素材保留各自的许可证及版权声明。

**VegetationStudio** 及其修改版本遵循 [koerye/foliage-mass-prototype 的原始许可](https://github.com/koerye/foliage-mass-prototype/blob/b8f8d3c2c2e2c5661220911f47c0603d213f7ba2/LICENSE)。

- 你可以出于非商业目的修改和分发**工具及其源码**。复制全部或实质性部分时，须保留原版权声明和 `LICENSE` 文件。若要商业分发，或将工具或其代码集成到商业游戏中，须事先取得版权所有者的书面授权。
- 你可以在内部运行或修改工具，为商业游戏制作模型、贴图等资产。仅分发**生成的资产**时，无需支付版税、署名或附带工具的许可证。自行导入的第三方素材仍须遵守各自的授权条款。

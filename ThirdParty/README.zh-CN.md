# SakuraGame 第三方工具目录

[English](README.md) · [项目介绍](../README.zh-CN.md)

在 AI Agent 中打开 SakuraGame 仓库根目录，直接描述你想做的事，比如制作一段循环播放的行走动画，或绘制一张能自动拼接地形的地图。你也可以在浏览器或桌面客户端中自行编辑。点击下方的工具名称，即可查看对应的 SakuraGame 使用指南，了解如何配置 MCP 和导出资源。

## 安装与启动

七款工具均以 [Git 子模块](../.gitmodules)的形式引入。若克隆时未包含子模块，或刚拉取了新版 SakuraGame，在仓库根目录执行以下命令，检出主仓库锁定的版本并查看各子模块的状态。

```sh
git submodule update --init --recursive
git submodule status --recursive
```

使用 [Node.js 24 和 pnpm 10.30.1](../Books/Deployment.md#environment-and-tool-versions)。只需为用到的工具安装依赖。各工具有独立的锁文件和 `node_modules` 目录，锁文件变更后需重新安装依赖。以 Material2D 为例，在仓库根目录执行以下命令，然后在浏览器中打开 [127.0.0.1:7010](http://127.0.0.1:7010/)。

```sh
cd ThirdParty/Material2D
pnpm install --frozen-lockfile
./start-service.sh
```

在任一工具目录中，运行 `./start-service.sh` 启动网页版，或运行 `./start-client.sh` 启动桌面客户端。PowerShell 下分别使用 `.\start-service.bat` 和 `.\start-client.bat`。下表列出了各工具的默认网页端口。

七款桌面客户端通过 [`.shared-electron`](.shared-electron) 标记共用 `ThirdParty/.electron/` 中的运行时，按 Electron 版本、系统和架构分别存放。首次启动时会按需下载并校验 Electron。单独克隆的工具使用自身目录下的 `.electron/`。只使用网页版时无需安装 Electron。

## 依赖管理

在对应工具目录执行下列命令。新安装默认只保留网页、桌面和 MCP 日常运行所需的包，包括轻量的 Electron 启动器。部分打包工具要求把 Electron 声明在 `devDependencies` 中，日常安装请使用默认参数。

| 命令 | 用途 |
| --- | --- |
| `pnpm install --frozen-lockfile` | 首次安装，或在锁文件更新后同步运行依赖。 |
| `pnpm run build` | 重新构建。成功或失败后，都会移除本次临时安装的构建依赖。 |
| `pnpm run setup:build` | 频繁构建时保留构建工具。 |
| `pnpm run setup:dev` | 保留完整开发环境。测试、代码检查和热更新命令也可能自动启用它。 |
| `pnpm run setup:runtime` | 停止开发进程后，清理开发、旧版完整安装或构建中断留下的本地依赖。保留构建产物、用户数据、pnpm 共享存储和共享 Electron。 |

启动脚本复用现有产物。产物缺失或过期时才按需构建。向已运行的 MCP 服务发出请求不会重复安装或清理依赖。BehaviorTrees 和 MidiConverter 在服务启动时用常驻的 esbuild 在内存中编译。Piskel 启动时检查编辑器产物。VegetationStudio 需要从源码启动桌面端时才检查页面。

DualGridTiles 随仓库提供编解码器，修改后运行 `pnpm run build:codecs`。PlinkFX 用 `pnpm run build` 生成 CLI 和 MCP，用 `pnpm run gallery:build` 生成网页和桌面工作台。BehaviorTrees 可用 `pnpm run build:web`、`build:desktop`、`build:cli` 或 `build:deploy` 单独构建各个目标。

在 SakuraGame 根目录运行 `node --test ThirdParty/profiles.test.mjs`，可在临时目录按锁文件安装依赖，模拟七款工具构建失败并检查清理结果。在 Piskel 目录运行 `pnpm run setup:test` 可检查并发启动和依赖切换。

## 游戏逻辑与地图

| 想做什么 | 工具 | 网页端口 | 作用与产物 |
| --- | --- | --- | --- |
| 设计 NPC 决策逻辑 | [BehaviorTrees](../Books/thirdParty/behaviortrees.md) | 7007 | 在画布上连接动作和条件节点，检查行为树中的循环引用和缺失的子节点，导出 Behavior3 JSON 或 BehaviorTree.CPP XML。 |
| 绘制地形与布置景物 | [DualGridTiles](../Books/thirdParty/dualgridtiles.md) | 7011 | 绘制时自动从 4 × 4 图集中选取过渡地块，支持分层摆放景物，可导出 engine2d 能直接加载的地图清单和 PNG 图片。 |

## 美术与动画

| 想做什么 | 工具 | 网页端口 | 作用与产物 |
| --- | --- | --- | --- |
| 制作像素动画 | [Piskel](../Books/thirdParty/piskel.md) | 7012 | 分层逐帧绘制精灵并预览动画。通过 MCP 导出 PNG 图集及配套的 JSON 文件，记录每帧的位置、尺寸和时长。 |
| 为 2D 图片添加光照效果 | [Material2D](../Books/thirdParty/material2d.md) | 7010 | 从一张图片生成高度图、法线贴图和镜面反射强度图。移动光源预览效果，导出供 engine2d 使用的合并纹理。 |
| 搭建 3D 环境 | [VegetationStudio](../Books/thirdParty/foliage-mass-prototype.md) | 7006 | 生成植物和岩石，雕刻地形并布置场景。可导出单个 GLB 模型或完整场景，导出场景时可附带光照数据。 |

## 音乐与音效

| 想做什么 | 工具 | 网页端口 | 作用与产物 |
| --- | --- | --- | --- |
| 将乐谱转换为 MIDI | [MidiConverter](../Books/thirdParty/midiconverter.md) | 7002 | 读取 MusicXML 或 ABC 乐谱，检查乐谱结构，在钢琴卷帘中编辑和试听音符，导出标准 MIDI 文件。 |
| 制作游戏与界面音效 | [PlinkFX](../Books/thirdParty/plinkfx.md) | 7003 | 合成脚步、拾取和点击等音效。可调整音高和时长，对比不同变体，导出 WAV 或 OGG 音频。 |

各工具保留各自的许可证。VegetationStudio 工具本身及其生成资产的使用条款见[项目许可说明](../README.zh-CN.md#许可说明)。

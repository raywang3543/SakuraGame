# 插件接入

## 对照清单

先按[基础插件强制要求](../../plan-game/references/plugins.md#基础插件强制要求)核对清单。复制脚本只处理清单中能解析的目录，不能代替必选项检查。缺少清单条目时先交回策划补齐。清单齐全后在工作区根运行复制命令。脚本从 `project/plans/plugin-plan.md` 读取模板目录，包括清单中的本地间接依赖。清单格式见[计划插件契约](../../plan-game/references/plugins.md)。

```sh
python3 Skills/implement-game/scripts/copy_packages.py
```

脚本仅复制清单中目标路径缺失的包，保留模板的目录层级。目标路径已存在时直接跳过，保留其中的本地修改和已生成文件。清单外的本地包原样保留。加 `--dry-run` 可预览复制和跳过的结果。

复制缺失的父包时，模板内的嵌套包随父目录一同复制。父包已存在时，清单单独列出的嵌套包若缺失，仍按自己的目标路径复制。按计划决定启用的包和 workspace 成员，完成依赖接入后按 `project/plans/` 制作或接入所需产物。

## 游戏与框架的修改范围

- 游戏规则、界面、文案、模拟与快照、设备和联机策略放在 `project/game/`。优先通过插件公开参数、回调和适配器接入。比如房间何时停止接纳新成员由应用的 `allowNewGuest` 决定。计划要求 WebSocket 备用通道时，按 [GameNet 说明](../../../Books/packages/GameNet.md#可选的-websocket-中继)配置服务端和会话。
- `project/packages/` 是当前工程的副本。可按计划更新资源、配置、行为树、生成代码和相应的依赖与打包声明。项目专属产物、标识、服务地址和调参值留在工程内。
- 发现插件通用问题时，先用最小用例复现并记录受影响的包。任务包含框架维护时，在 `Templates/project/packages/` 修复，保留原有默认行为，补充包内回归测试并更新 `Books/packages/`。将相关文件的差异合并到当前副本，保留工程自己的改动。上述复制脚本会跳过已有包，升级时需单独核对差异。
- 分别在新复制的 workspace 和当前游戏验证依赖、静态检查及相关测试。修改传输时还要验证默认路径、可选路径、断线重连和退房。交付时分开列出框架与项目改动。

## 依赖与资产清单

1. 在 `project/game/pubspec.yaml` 的 `dependencies` 中用 `../packages/<模板目录>` 加入直接使用的插件，按各包清单核对间接依赖。
2. 检查 `project/pubspec.yaml` 及各成员的 `resolution: workspace`。继承已有 Dart workspace。若计划选用带 `resolution: workspace` 的模板包而项目还没有 workspace，在 `project/pubspec.yaml` 声明 Dart 环境和实际应用、所需本地包的 `workspace` 项。统一各成员的 `resolution: workspace`，包括加入的应用及未预置该字段的模板包。复用现有依赖约束，核对需要的本地路径依赖与包版本能够在同一 workspace 解析。GameConfig 的打包工具要求 `project/pubspec.yaml` 和 `project/packages/GameConfig/pubspec.yaml` 存在。纯独立工程在所有所选包都支持独立解析时可沿用原有模式。
3. 在 `project/game/` 运行 `flutter pub get`。检查解析出的包路径与计划一致，确认所用插件支持计划的平台和输入方式。逐一确认三个基础插件均已在应用依赖中声明并解析到当前工程的本地副本。后续步骤新增或删除资源后同步对应 `pubspec.yaml`，重建以核对实际打包结果。

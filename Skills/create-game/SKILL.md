---
name: create-game
description: 从工作区的 Templates/project/game 模板创建或重建 project/game 游戏工程。
---

# 创建游戏工程

先按[工作目录保护](../../AGENTS.md#启动范围与工作目录保护)检查 `project/`。有需保留的内容时说明替换影响，等待用户确认处理方式。确认可替换后在仓库根目录运行以下命令。

```sh
python3 Skills/create-game/scripts/create_game.py
```

脚本删除已有的 `project/`，创建新的 `project/`，然后将 `Templates/project/game/` 整个目录复制为 `project/game/`。

脚本成功后按[效果演示查阅规则](../plan-game/references/art-references.md#查阅效果演示)准备参考，交给 [plan-game](../plan-game/SKILL.md) 创建规划。

脚本失败时，报告具体错误。

---
name: create-game
description: 从工作区的 Templates/project/game 模板创建或重建 project/game 游戏工程。
---

# 创建游戏工程

在工作区根目录运行：

```sh
python3 Skills/create-game/scripts/create_game.py
```

脚本删除已有的 `project/`，创建新的 `project/`，然后将 `Templates/project/game/` 整个目录复制为 `project/game/`。

新建游戏流程中，若用户指定参考 brief，脚本成功后先[查阅对应实现](../../AGENTS.md#策划前查阅-brief-实现)，再调用 [plan-game](../plan-game/SKILL.md)。

脚本失败时，报告具体错误。

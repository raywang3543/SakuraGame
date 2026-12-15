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

脚本成功后，先按[效果演示查阅规则](../../AGENTS.md#策划前查阅-brief-实现)处理参考，再调用 [plan-game](../plan-game/SKILL.md)。用户指定效果时逐一查阅指定项。未指定时必须完整读取 `briefs.json`，只对匹配项查阅源码和参考图，无匹配则直接继续。

脚本失败时，报告具体错误。

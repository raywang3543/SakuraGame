---
name: remake-game
description: 按原作的 gameId 从 Templates/product 恢复完整游戏工程到仓库根目录的 project/。
---

# 重做游戏

使用用户给出的原作 `gameId`。游戏库「重做」按钮生成的提示词中也有这个 ID。先按[工作目录保护](../../AGENTS.md#启动范围与工作目录保护)检查 `project/`。有需保留的内容时说明替换影响，等待用户确认处理方式。确认可替换后在仓库根目录运行以下命令。

```sh
python3 Skills/remake-game/scripts/remake_game.py <gameId>
```

脚本按 `Templates/product/index.json` 中的 `gameId → 游戏目录名` 映射复制整个归档，保留原目录结构。复制成功后，用副本替换根目录的 `project/`。如果旧 `project/` 是符号链接，只移除链接本身。

脚本成功后报告原作 ID、归档路径和工作工程路径。工作副本沿用原 `projectSlug`，到[本次发布归档](../publish-game/SKILL.md#4-清理并归档)时再同步新值。按[效果演示查阅规则](../plan-game/references/art-references.md#查阅效果演示)准备参考，将工作副本、改版要求和查阅结果交给 [plan-game](../plan-game/SKILL.md)。

仅当本次修改涉及美术资产时，才在交付重做规划前按[重做游戏时更新效果图](../plan-game/references/art-references.md#重做游戏时更新效果图)重新生成受影响场景的效果图。不涉及美术资产时，沿用已有参考。

脚本失败时，报告具体错误。遇到 ID 未登记或源码缺失时，指出缺少的记录或目录。

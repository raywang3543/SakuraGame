# SakuraGame 技能目录

[English](README.md) · [项目介绍](../README.zh-CN.md)

在 AI Agent 中打开 SakuraGame 仓库根目录，直接描述你想做的事。你可以让 Agent 从头制作一款游戏，也可以只做一件事，比如预览水面效果，或把试玩录像剪成宣传片。点击下方的技能名称，即可查看对应的 `SKILL.md`。

示例中的 `S` 是当前技能的 `SKILL.md` 所在目录的绝对路径，`PROJECT_ROOT` 是选定的项目根目录。项目命令从项目根目录运行。脚本、资源和参考资料从所属技能目录读取，迁移相互依赖的游戏技能时保留同级目录结构。工程、模板和交付物从项目根目录向下定位，不向上级目录搜索。中间产物遵循[仓库公共规则](../AGENTS.md#temporary-workspace-and-cleanup)。系统工具、签名材料及明确指定的外部路径沿用各自的位置。

## 公共 Python 环境

所有技能共用 `Skills/.venv`，包括只用标准库的脚本、内联 Python 代码和跨技能调用。[汇总清单](requirements.txt) 只列出需要第三方 Python 包的技能，各技能在自己的 `requirements.txt` 中维护依赖。

所有技能均要求使用 Python 3.12.x。在仓库根目录用已安装的 Python [创建环境](setup_env.py)，之后运行脚本和更新依赖都用公共解释器，无需激活。

| 操作 | macOS / Linux | PowerShell |
| --- | --- | --- |
| 首次创建环境 | `python3.12 -B Skills/setup_env.py` | `py -3.12 -B Skills\setup_env.py` |
| 检查解释器版本 | `Skills/.venv/bin/python -V` | `& .\Skills\.venv\Scripts\python.exe -V` |
| 更新依赖 | `Skills/.venv/bin/python -B Skills/setup_env.py` | `& .\Skills\.venv\Scripts\python.exe -B Skills\setup_env.py` |

初始化脚本会安装并检查全部依赖，准备默认音色库。只安装 Python 依赖时可加 `--skip-soundfont`。任一依赖清单变更或缺少依赖时，执行「更新依赖」。

在使用 `S` 的示例中，设置 `P="$S/../.venv/bin/python"` 后用 `"$P" -B "$S/scripts/…"` 运行脚本。PowerShell 设置 `$P = "$S\..\.venv\Scripts\python.exe"`，用 `& $P -B "$S\scripts\…"` 运行。Python 启动其他 Python 进程时使用 `sys.executable`。

迁移仓库时保留技能目录结构，跳过 `.venv`，在新位置重新创建环境。若环境损坏，先停止使用它的任务，移走旧环境后再初始化。

## 游戏设计与开发

| 想做什么 | 技能 | 作用与产物 |
| --- | --- | --- |
| 竞品分析、前期调研与商业策划 | [gdd-make](gdd-make/SKILL.md) | 拆解单款游戏、对比竞品、调研市场与立项可行性，或编写和修订商业游戏策划书（GDD）。具体问题可直接在对话中回答，正式报告和策划书默认交付到 `GDDs/`。 |
| 创建新游戏 | [create-game](create-game/SKILL.md) | 将 `Templates/project/game/` 中的 Flutter 游戏模板复制到 `project/game/`，为后续规划准备新工程。 |
| 重做已发布的游戏 | [remake-game](remake-game/SKILL.md) | 根据原作的 `gameId` 从 `Products/` 找到归档，将副本恢复到 `project/`。原作仍可游玩。 |
| 制订或修改项目计划 | [plan-game](plan-game/SKILL.md) | 通过问卷确定玩法、操作、美术、音频和验收标准，在 `project/plans/` 中编写计划。也可以只修改某道题的答案，并同步更新受影响的章节。 |
| 开发游戏或修复问题 | [implement-game](implement-game/SKILL.md) | 按已确认的计划开发 Flutter 游戏，也可单独调整功能或修复验收中发现的问题。完成开发自测，收集独立验收所需的证据。 |
| 独立验收 | [review-game](review-game/SKILL.md) | 每轮由新的独立审查 Agent 试玩并回听录音，检查画面、操作、插件和性能，交付验收结论、相关证据和本地试玩链接。 |

**`create-game` 和 `remake-game` 都会替换整个 `project/` 目录。** 如果目录中有需要保留的内容，Agent 会先询问你如何处理。

新建或重做游戏时，项目计划经你确认后才进入开发。游戏通过独立验收后，由你决定是否发布。详见[项目协作流程](../AGENTS.md)和[游戏质量标准](../Books/QualityStandards.md)。

## 效果演示与游戏资源

| 想做什么 | 技能 | 作用与产物 |
| --- | --- | --- |
| 查找已有的效果 | [brief-search](brief-search/SKILL.md) | 按名称、标识或效果描述检索[演示目录](../Templates/style/catalog/briefs/briefs.json)，列出匹配项，也可按需提供单个场景或整个目录的预览链接。 |
| 添加效果演示 | [brief-make](brief-make/SKILL.md) | 在 [`apidemo/`](../Templates/style/catalog/briefs/apidemo/) 中制作并验证可独立运行的 Flutter 演示，保存 WebP 截图，并在 `briefs.json` 中登记效果说明、源码路径和截图路径。 |
| 绘制矢量图 | [svg-make](svg-make/SKILL.md) | 规划构图，绘制或修改 SVG 插画和图标，也可将位图、标志或线稿转换为可编辑的矢量图，并检查渲染效果。 |
| 制作精灵堆叠资源 | [sprite-stack-make](sprite-stack-make/SKILL.md) | 将对齐的俯视 PNG 与灰度高度图转换为 Flame 可用的分层图集和配置清单。还可导出法线贴图、阴影和 360° 旋转预览。 |
| 制作音乐与音效 | [audio-make](audio-make/SKILL.md) | 创作或改编游戏配乐，支持循环播放和自适应分层。还可制作游戏和界面音效、导出乐谱与音频，并回听评审曲目。 |
| 精听与分析音乐 | [audio-analyze](audio-analyze/SKILL.md) | 仅依据上传或本地的音频，按时间戳分析曲式、配器与情绪变化，区分直接听到的细节、乐理推断和主观感受。 |

## 发布、打包与宣传

| 想做什么 | 技能 | 作用与产物 |
| --- | --- | --- |
| 发布到 GameHub | [publish-game](publish-game/SKILL.md) | 构建网页版游戏并部署到 [GameHub 游戏库](../GameHub/README.zh-CN.md)，安装图标，将工程归档到 `Products/`，核验游戏链接和游戏 ID。 |
| 在本地打包 | [release-game](release-game/SKILL.md) | 按所选平台生成 Android APK、iOS IPA、macOS 应用、Windows ZIP，或 Bilibili Toy（B 站小玩法）网页工程与 ZIP 包，保存到 `Releases/`。Toy 可按需接入[关注与视频互动查询、页面跳转和返回解锁](../Templates/SDK/bilibiliToy/README.zh-CN.md#查询关注与视频互动)。 |
| 制作游戏宣传片 | [pv-make](pv-make/SKILL.md) | 将实机录像剪辑成 MP4 宣传片。若选择投稿 B 站，还会制作两张封面，分别请你确认成片和投稿信息，待平台审核通过后关联已有的小玩法。 |

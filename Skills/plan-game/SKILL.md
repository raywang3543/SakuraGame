---
name: plan-game
description: 在 SakuraGame 的 Web 游戏工程中通过问卷新建或全面重做游戏计划，也可按修改范围或具体需求更新已有计划。可按题号、题名或自然语言修改已有计划的一项问卷答案。按需输出配置和行为树 AI 计划。
---

# 制作游戏计划

新建或重做游戏时，先核对[策划前的效果演示查阅结果](../../AGENTS.md#策划前查阅-brief-实现)。用户指定的效果须逐一查阅实现。未指定时必须完整读取 `briefs.json`，有匹配项就逐项查阅源码和参考图，无匹配则直接继续。若遗漏，先补查，再选择工作流或提问。若因需求不足暂未完成匹配，须在收集到必要信息后、编写或修改计划前完成匹配和查阅。

以 `project/game/` 为 Flutter Web 应用的目标目录，在 `project/plans/` 创建或更新计划文档，目录缺失时创建。已有工程时用实际文件补充现状，新建工程时按目标目录规划。工作区改动限于计划文档、参考说明和策划效果图。插件接入、开发和运行验证交给后续的「计划实现」技能。

选择流程前先读[游戏品质准则](../../Books/品质准则.md)。新建、重做和补全计划时，按[必需品质检查](references/acceptance.md#必需品质检查)将目标画面、操作反馈和验收方式写进核心策划、美术计划与开发计划。局部修改只同步受影响的设计和检查项，保留其余已确认内容。

## 选择工作流

新建或修改计划时，`manifest.json` 的 `inputMethods` 中每一种输入方式都必须能独立完成普通界面提供的全部操作。XR 模式另按 `xrInputs` 组合覆盖该模式全部操作。按[界面操作映射](references/plan-contract.md#界面操作映射)写明操作路径，并将逐种验证列入硬验收。

先根据用户的请求选择流程。

- 新建、全面重做或补全计划时，执行下文的「逐题收集」和「定计划并交接」。
- 能按题号、题名或描述定位到一项已有问卷答案时，直接进入[单项修改](references/questionnaire-edit.md#确认是哪一项)。明确要求单项修改但目标题目、新答案或原计划有缺失时，在该分支内补齐必要信息。
- 用户想修改当前游戏但未说明范围时，先问[修改范围多选题](references/questionnaire-edit.md#选择修改范围)。已经说明要改哪些方面或已给出具体要求时，带入已有信息，只补问必要的细节，再修改受影响的计划内容。

从 `remake-game` 进入时，所有分支都按本次修改对美术资产的实际影响决定是否出图。涉及美术资产时，交付前按[重做游戏时更新效果图](references/art-references.md#重做游戏时更新效果图)只为受影响的主要场景重新出图。其余场景沿用已有参考。

## 逐题收集

1. 读取 [问卷题干与答案归一](references/intake.md) 及 [选项表](references/options.json)。已有计划时读取 `manifest.json` 和受影响的文档，继承仍成立的答案与手工内容。
2. 带入用户已经给出的答案，覆盖九道基础题。第 3 题选 3D 时先问显示模式（3A），选中任一 XR 模式再问空间交互（3B），按 [3D 条件题](references/intake.md#3d-条件题)处理，再继续第 4 题。问到未答题时按顺序逐字使用固定题干，列全适用选项，标出推荐项并提供「其他（手动输入）」。第 9 题按[输入方式多选规则](references/intake.md#输入方式多选)提问。明确无法满足用户需求时，当场按[手动答案处理规则](references/intake.md#手动答案处理)说明限制和可行选项，询问用户如何取舍。记录用户原意、方案假设和需要在实现阶段落实的事项。
3. 固定目标平台为 Web。视角、核心循环和局域网具体玩法由已有需求推导。用户没指定时作出合理取舍并记录为方案假设，不把它们加成固定问卷。

## 定计划并交接

在本节的完整策划流程中，写计划文件前先逐份阅读 [`Books/packages/`](../../Books/packages/) 下所有插件的说明文档。以这些说明作为选包、确定复用接口和写明主应用接入职责的依据。

开发计划优先复用插件已提供的能力。只有现有接口满足不了具体需求时，才在主应用规划补充实现，并写明缺口和补充范围。按[开发计划契约](references/plan-contract.md#development-planmd)记录分工。

按 [2D 美术规则](references/art-references.md#2d-游戏)为新制图像选择制作方式。2D 像素游戏先[逐项判断是否适合精灵堆叠](references/art-references.md#2d-像素游戏的精灵堆叠)，适合的资产默认规划由实现阶段调用 [sprite-stack-make](../sprite-stack-make/SKILL.md)。普通图像和堆叠所需的俯视原图缺少生图工具或可读策划效果图时，默认规划用 [svg-make](../svg-make/SKILL.md) 绘制并导出 PNG。动效由运行时代码驱动。策划阶段只写制作规格与验收要求。

按[音频计划规则](references/audio-planning.md)优先安排接入用户提供的音频。需要新制配乐时，默认在音频计划中写明由实现阶段调用 [audio-make](../audio-make/SKILL.md) **为游戏创作音乐**，说明玩家行为、场景情绪和循环需求。背景音乐默认导出 `.mp3`，新制音效默认用同一技能制作并导出 `.wav`。

需要制作下列资产时，从 [`Books/thirdParty/`](../../Books/thirdParty/) 阅读对应工具说明，核对本机工具和可用的 MCP 能力，按实际支持的产出格式制定计划。

| 创建的产物 | 工具使用规则 |
| --- | --- |
| 2D 材质与光照 | 逐场景评估受光需求。需要凹凸或镜面高光时，按[材质与光照需求](references/art-references.md#2d-材质与光照需求)优先用 Material2D 生成合并贴图，另行规划游戏内光源。 |
| 2D 瓦片地图 | 需要新建或编辑瓦片地图时，按[瓦片地图需求](references/art-references.md#2d-瓦片地图需求)规划地形、图集和装饰，由实现阶段使用 DualGridTiles 制作并导出游戏资源包 ZIP。 |
| 3D 场景环境 | 新建时按[场景环境需求](references/art-references.md#3d-场景环境需求)优先用 Vegetation Studio 生成适用的模型和光照。检测到 [Flutter Scene Editor](../../Books/thirdParty/flutter-scene-editor.md) 时，可规划在其中继续搭建、编辑并导出场景资源。 |
| AI 行为树文件 | 使用 [Behavior Trees MCP](../../Books/thirdParty/behaviortrees.md)。 |

当次无法确认 MCP 的连接状态或某项能力时，依据本地说明继续写计划，并把对应事项标为待核实。正式素材制作、行为树导出和场景搭建在实现阶段执行。

1. 执行 [策划工作流](references/design-workflow.md)，按 [文件生成顺序](references/design-workflow.md#文件生成顺序) 安排前置文档和可并行任务。先锁定 Brief，再确定操作与镜头、核心循环、调研和验收需求。按游戏需要使用本技能的玩法、美术、音频和验收规则。
2. 按 [产物契约](references/plan-contract.md) 把上述决定写入清单和策划。用稳定的功能编号关联玩法、模块、配置、资源和验收。美术参考按 [美术参考流程](references/art-references.md) 登记，需求有变更时同步更新受影响的文档。
3. 按 [插件清单规则](references/plugins.md) 只读检查模板包和现有游戏依赖，在 `plugin-plan.md` 列全当前游戏需要的本地包，包括工程中已有的包。开发计划直接链接该清单，记录接入步骤和待核实的 Web 能力。
4. 直接写入 `manifest.json`、`game-design.md`、`plugin-plan.md`、`development-plan.md`、`art-plan.md`、`audio-plan.md` 及[适用的专项计划](references/plugins.md#可选专项计划)。以目标文件为索引写全[专项计划](references/plan-contract.md#专项计划的完整性)。更新时按[文件交付](references/plan-contract.md#文件交付)修改受影响的文件，保留仍适用的手工内容。

交付计划目录、关键假设、引用来源及待接入和待核实的事项。插件复制、依赖配置修改、依赖解析、业务代码、正式素材、运行配置和音乐制作均由后续流程执行。

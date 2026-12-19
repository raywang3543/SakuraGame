---
name: implement-game
description: 按 SakuraGame 已确认的规划完整开发或继续实现 Flutter Web 游戏，也用于局部功能修改和验收问题返修。完成开发自测并交接原始证据，正式验收由 review-game 独立执行。
---

# 实现游戏

在 SakuraGame 工作区执行。先读[游戏品质准则](../../Books/品质准则.md)，按本次范围选择步骤，确认每步产物可接入后再推进。保留已确认的需求和验收门槛。新增的复制、生成、转换和校验脚本一律用 Python，可直接调用 Flutter、Dart 和 MCP 工具。游戏运行时逻辑和动效按工程约定使用 Dart，实时渲染特效可用 Shader。

下文的计划文件统一从 `project/plans/` 读取。

## 选择实现范围

| 任务 | 执行范围 |
| --- | --- |
| 完整开发 | 执行全部适用步骤，覆盖所有主要场景、必需品质检查和玩法硬验收。 |
| 独立局部修改 | 定位受影响的功能、资源和依赖，执行对应步骤，复测修改点、相邻流程和共用模块。无需重建无关配置或资源。完成自测后交付本次修改。 |
| 验收返修 | 以问题编号和复现路径为起点，修复后重走原路径并做关联回归，交接新版本和证据供独立复验。涉及规划变更时先交回策划并重新确认。 |
| 继续开发 | 核对上次进度、变更、未验证项、证据版本和剩余预算，从未完成或已失效的步骤继续，沿用原任务的交付范围。 |

所有分支均须核对基础插件。局部和返修任务按影响范围执行下文的配置、资源、打磨与自测步骤。改动涉及公共加载、输入、混音或渲染时，扩展回归到所有受影响场景。重做和同次开发中的返修沿用完整开发的预算与正式验收要求。

按[有效开发时长](../../Books/品质准则.md#有效开发时长)核对预算适用范围。计时适用时，从正式进入实现起按[开发时长记录](references/acceptance.md#开发时长记录)登记，续做或返修时追加。预留验证时间，预算耗尽按品质准则收尾。

按已确认范围尽最大努力达到最高质量。功能跑通后优先打磨实机美术，再复核操作反馈、边界状态、性能和兼容性。旧计划中的建议轮数只用于安排复盘。遇到瓶颈时更换实现方法，必要时重构或重做资产，不得因已经投入的时间或 Token 降低要求。

先读取 `project/plans/plugin-plan.md`，按[基础插件强制要求](../plan-game/references/plugins.md#基础插件强制要求)逐包核对，缺项先补齐。按成品需要创建 `project/audios/` 和 `project/arts/`，列有 `game_config` 时才创建 `project/configs/`，列有 `game_ai` 时才创建 `project/AIs/`。按[资源目录约定](references/assets.md#资源目录约定)将中间产物统一放到 `Tools/Agent/`。`audios/`、`arts/` 只保留最终导出结果。更新时将确认的成品同步到对应插件，按插件副本登记和加载。配置和行为树仍保留工程内的源文件。

计划包含 XR 时，核对[模式与交互字段](../plan-game/references/plan-contract.md#manifestjson)和插件清单，按 [GameXR 接入说明](../../Books/packages/GameXR.md)配置 `engine3d` 与 `GameXR`。按模式实现 `xrInputs` 和普通入口的 `inputMethods`。手机双目使用 `XRMobileVR` 和 `XRSceneHost`。WebXR 通过 `XRWebSession.supported` 检测，在用户操作中启动对应的 `XRMode.vr`、`XRMode.ar` 或 `XRMode.mr` 会话，按实际能力处理扩展和权限。避免与普通视图同时驱动同一场景，失败和退出时释放资源并恢复入口。

## 执行顺序

1. **读取计划并开始实现。** 直接读 `project/plans/game-design.md`、`project/plans/manifest.json`、适用的专项计划与本地引用，按计划中的游戏维度、平台、玩法、输入、锁定需求和验收编号推进。以 `project/game/pubspec.yaml` 和应用入口为工程接入点。局域网按计划中的传输方式、信令和目标人数实现，采用替代路线时使用计划内的能力依据。读取未决事项，先推进已有明确设计的部分。
2. **补齐所需插件。** 按[插件接入](references/packages.md)核对依赖，缺包时运行复制脚本。脚本按 `project/plans/plugin-plan.md` 将本地缺失的插件从 `Templates/project/packages/` 复制到 `project/packages/`，跳过已存在的目标包，保留清单外的本地包。随后配置应用与各包的依赖和适用的 Dart workspace。按[游戏与框架的修改范围](references/packages.md#游戏与框架的修改范围)区分游戏代码、生成文件和通用插件修复。
3. **制作配置表。** 采用 `game_config` 时，按 `config-plan.md` 在 `project/configs/` 生成配置。完整开发覆盖全部配置和关卡，局部调整只更新受影响的文件。逐关核对 ID 和数据，检查字段、类型、单位、边界、主键和引用。按[配置接入规则](references/config.md)复制到 `project/packages/GameConfig/assets/configs/`，运行 `python3 Skills/implement-game/scripts/prepare_config.py --project project` 校验 JSON 并更新资产登记。未选用 `game_config` 时跳过。
4. **接入或制作背景音乐。** 按 `audio-plan.md` 和[配乐和音效](references/assets.md#配乐和音效)复用或创作配乐，登记后在实际场景试听。已确认无配乐时跳过配乐制作。
5. **接入或制作音效。** 按 `audio-plan.md` 和[配乐和音效](references/assets.md#配乐和音效)复用或制作音效，登记后逐事件触发试听。已确认无音效时跳过音效制作。
6. **制作美术资产。** 按 `art-plan.md` 和[美术资产规则](references/assets.md#美术资产)制作或复用资产。2D 像素游戏逐项复核适用性，对适合堆叠的新制素材调用 [sprite-stack-make](../sprite-stack-make/SKILL.md)，按[精灵堆叠流程](references/assets.md#2d-像素游戏的精灵堆叠)导出、同步和加载。普通 2D 图像及堆叠俯视原图缺少生图工具或可读效果图时，默认调用 [svg-make](../svg-make/SKILL.md) 绘制并导出 PNG。源稿、生成脚本与预览保存在 `Tools/Agent/`，将最终导出结果保存到 `project/arts/`，再复制到 `project/packages/GameAsset/assets/`，确认资源键可用。无独立美术文件时按计划实现并检查程序绘制效果。
7. **制作 2D 瓦片地图。** 2D 游戏需要新建或编辑瓦片地图时，按 `art-plan.md` 和[瓦片地图流程](references/assets.md#2d-瓦片地图)使用 DualGridTiles 制作、校验并导出游戏资源包 ZIP，通过 GameAsset 加载。直接复用成品时核对接入。
8. **制作 2D 材质并接入光照。** 2D 游戏按场景需要，依照[材质与光照流程](references/assets.md#2d-材质与光照)优先用 Material2D 从定稿底图生成合并贴图，通过 GameAsset 加载，在 engine2d 中布置光源并验证实际受光效果。
9. **接入 3D 场景。** `manifest.json` 的 `dimension` 为 `3d` 时，按 `art-plan.md` 和 [3D 场景接入](references/assets.md#3d-场景)组织场景。新建时优先用 [Vegetation Studio](../../Books/thirdParty/foliage-mass-prototype.md) 生成适用的模型和光照。检测到 [Flutter Scene Editor](../../Books/thirdParty/flutter-scene-editor.md) 时，可在其中继续编辑并导出。将最终场景和所需依赖先保存到 `project/arts/`，再复制到 `project/packages/GameAsset/` 并验证游戏实际加载。2D 游戏跳过本步。
10. **制作 AI 行为树。** 清单列有 `game_ai` 时，按 `ai-plan.md` 使用 Behavior Trees MCP 制作、校验和导出 Behavior3 JSON。将行为树及计划所需的 AI 资源文件先保存到 `project/AIs/`，再按[行为树接入](references/assets.md#行为树)复制到 `project/packages/GameAI/assets/AI/`，登记应用资源与运行时节点。未选用 `game_ai` 时跳过。
11. **开发游戏。** 按 `development-plan.md` 的模块、实现顺序和入口，在 Flutter 应用目录 `project/game/` 完成开发。让真实游戏流程调用前面生成的配置、配乐、音效、美术、场景和 AI 产物中适用的部分。用实际运行验证加载与生命周期，按项目计划处理失败、暂停、重开、离焦及联机同步。
12. **实机视听检查与打磨。** 从正式入口进入范围内的主要场景，优先按[实机画面对照](references/acceptance.md#实机画面对照)采证和自评，再按[实机音频自测](references/acceptance.md#实机音频自测)录制、回听和评分。修正后在相同条件下复测。程序绘制和全程静音也须按设计验证。
13. **开发自测与交接。** 对照计划完成[集成验证与交付](references/acceptance.md#集成验证与交付)，生成或更新 `project/交付说明.md`，核对本次范围、证据和未完成项。全部适用自测达标后交接原始证据。受阻时说明未完成项、尝试、原因及解除条件，不得宣称通过。自测结果仅用于开发交接，正式验收由 [review-game](../review-game/SKILL.md) 独立执行。

专项步骤按本次实现范围、插件清单和对应计划执行。插件接入后，按计划制作或接入所需的配置、行为树及资源。有产出要求的步骤遇到 MCP 或输入缺失时，先恢复连接或补足已有上下文能确定的信息，再记录仍然存在的阻塞。

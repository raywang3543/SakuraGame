---
name: implement-game
description: 按 SakuraGame 已有的 game-design、manifest 和专项计划实现可玩的 Flutter Web 游戏，从复制插件、制作并接入配置和资源到完成开发和验收。用于「实现游戏」「按计划开发游戏」或继续实现已策划的游戏。
---

# 实现游戏

在 SakuraGame 工作区执行。先读[游戏品质准则](../../Books/品质准则.md)，按以下步骤完成现有计划，确认每步的产物可接入后再推进。保留已确认的需求和验收门槛。新增的复制、生成、转换和校验脚本一律用 Python，可直接调用 Flutter、Dart 和 MCP 工具。游戏运行时逻辑和动效按工程约定使用 Dart，实时渲染特效可用 Shader。

下文的计划文件统一从 `project/plans/` 读取。

新建、重做或完整开发一款游戏时，给 AI 的开发时间预算为 **1 小时**，按[有效开发时长](../../Books/品质准则.md#有效开发时长)计算。正式进入实现时，按[开发时长记录](references/acceptance.md#开发时长记录)记下实际开始时间，续做或返修时追加记录，按剩余预算安排实现、打磨和验证。独立局部任务无需单独计时。

按已确认范围尽最大努力达到最高质量。功能跑通后优先打磨实机美术，再复核操作反馈、边界状态、性能和兼容性。旧计划中的建议轮数只用于安排复盘。遇到瓶颈时更换实现方法，必要时重构或重做资产，不得因已经投入的时间或 Token 降低要求。

先读取 `project/plans/plugin-plan.md`，进入适用的资源步骤时按需创建当前工程下的目录。只有清单列有 `game_asset` 时才创建 `project/audios/` 和 `project/arts/`，列有 `game_config` 时才创建 `project/configs/`，列有 `game_ai` 时才创建 `project/AIs/`。按[资源目录约定](references/assets.md#资源目录约定)将中间产物统一放到 `Tools/Agent/`。`audios/`、`arts/` 只保留最终导出结果。更新时将确认的成品同步到对应插件，按插件副本登记和加载。配置和行为树仍保留工程内的源文件。

计划包含 XR 时，核对[模式与交互字段](../plan-game/references/plan-contract.md#manifestjson)和插件清单，按 [GameXR 接入说明](../../Books/packages/GameXR.md)配置 `engine3d` 与 `GameXR`。按模式实现 `xrInputs` 和普通入口的 `inputMethods`。手机双目使用 `XRMobileVR` 和 `XRSceneHost`。WebXR 通过 `XRWebSession.supported` 检测，在用户操作中启动对应的 `XRMode.vr`、`XRMode.ar` 或 `XRMode.mr` 会话，按实际能力处理扩展和权限。避免与普通视图同时驱动同一场景，失败和退出时释放资源并恢复入口。

## 执行顺序

1. **读取计划并开始实现。** 直接读 `project/plans/game-design.md`、`project/plans/manifest.json`、适用的专项计划与本地引用，按计划中的游戏维度、平台、玩法、输入、锁定需求和验收编号推进。以 `project/game/pubspec.yaml` 和应用入口为工程接入点。使用 GameConfig 时按配置计划重建全部配置和关卡。局域网按计划中的传输方式、信令和目标人数实现，采用替代路线时使用计划内的能力依据。读取未决事项，先推进已有明确设计的部分。
2. **补齐所需插件。** 运行[插件复制脚本](references/packages.md)。脚本按 `project/plans/plugin-plan.md` 将本地缺失的插件从 `Templates/project/packages/` 复制到 `project/packages/`，跳过已存在的目标包，保留清单外的本地包。随后配置应用与各包的依赖和适用的 Dart workspace。按[游戏与框架的修改范围](references/packages.md#游戏与框架的修改范围)区分游戏代码、生成文件和通用插件修复。
3. **制作配置表。** 清单列有 `game_config` 时，按 `config-plan.md` 的完整数据在 `project/configs/` 重新生成全部配置文件，逐关核对 ID 和数据，检查字段、类型、单位、边界、主键和引用。按[配置接入规则](references/config.md)复制到 `project/packages/GameConfig/assets/configs/`，运行 `python3 Skills/implement-game/scripts/prepare_config.py --project project` 校验 JSON 并更新资产登记。没有该插件时跳过。
4. **接入或制作背景音乐。** 清单列有 `game_asset` 时，按 `audio-plan.md` 优先接入用户提供的 WAV、MP3 或 OGG。需要新制时，默认调用 [audio-make](../audio-make/SKILL.md) **为当前游戏创作音乐**。根据玩法和场景设计主题旋律、节奏与配器，完成写谱、渲染和音乐性复核后接入该曲的 MP3。用户已指定制作方式或格式时按计划执行。按[配乐和音效](references/assets.md#配乐和音效)将音频保存到 `project/audios/`，再复制到 `project/packages/GameAsset/assets/shared/audio/`，登记并在游戏中试听。没有该插件或计划明确无配乐时跳过。
5. **接入或制作音效。** 清单列有 `game_asset` 时，按 `audio-plan.md` 复用已有音效。需新制时，默认按 [audio-make 音效流程](../audio-make/SKILL.md#创作事件音效) 先在 PlinkFX 搜索对应的参考音效，再独立创作并导出 `.wav` 文件。先保存到 `project/audios/`，再按[配乐和音效](references/assets.md#配乐和音效)复制到 `project/packages/GameAsset/assets/shared/audio/`，登记并在游戏中触发试听。没有该插件或计划明确无音效时跳过。
6. **制作美术资产。** 清单列有 `game_asset` 时，按 `art-plan.md` 和[美术资产规则](references/assets.md#美术资产)制作或复用资产。2D 像素游戏逐项复核适用性，对适合堆叠的新制素材调用 [sprite-stack-make](../sprite-stack-make/SKILL.md)，按[精灵堆叠流程](references/assets.md#2d-像素游戏的精灵堆叠)导出、同步和加载。普通 2D 图像及堆叠俯视原图缺少生图工具或可读效果图时，默认调用 [svg-make](../svg-make/SKILL.md) 绘制并导出 PNG。源稿、生成脚本与预览保存在 `Tools/Agent/`，将最终导出结果保存到 `project/arts/`，再复制到 `project/packages/GameAsset/assets/`，确认资源键可用。没有该插件时跳过。
7. **制作 2D 瓦片地图。** 2D 游戏需要新建或编辑瓦片地图时，按 `art-plan.md` 和[瓦片地图流程](references/assets.md#2d-瓦片地图)使用 DualGridTiles 制作、校验并导出游戏资源包 ZIP，通过 GameAsset 加载。直接复用成品时核对接入。
8. **制作 2D 材质并接入光照。** 2D 游戏按场景需要，依照[材质与光照流程](references/assets.md#2d-材质与光照)优先用 Material2D 从定稿底图生成合并贴图，通过 GameAsset 加载，在 engine2d 中布置光源并验证实际受光效果。
9. **接入 3D 场景。** `manifest.json` 的 `dimension` 为 `3d` 且插件清单列有 `game_asset` 时，按 `art-plan.md` 和 [3D 场景接入](references/assets.md#3d-场景)组织场景。新建时优先用 [Vegetation Studio](../../Books/thirdParty/foliage-mass-prototype.md) 生成适用的模型和光照。检测到 [Flutter Scene Editor](../../Books/thirdParty/flutter-scene-editor.md) 时，可在其中继续编辑并导出。将最终场景和所需依赖先保存到 `project/arts/`，再复制到 `project/packages/GameAsset/` 并验证游戏实际加载。2D 游戏或清单未列出该插件时跳过本步。
10. **制作 AI 行为树。** 清单列有 `game_ai` 时，按 `ai-plan.md` 使用 Behavior Trees MCP 制作、校验和导出 Behavior3 JSON。将行为树及计划所需的 AI 资源文件先保存到 `project/AIs/`，再按[行为树接入](references/assets.md#行为树)复制到 `project/packages/GameAI/assets/AI/`，登记应用资源与运行时节点。没有该插件时跳过。
11. **开发游戏。** 按 `development-plan.md` 的模块、实现顺序和入口，在 Flutter 应用目录 `project/game/` 完成开发。让真实游戏流程调用前面生成的配置、配乐、音效、美术、场景和 AI 产物中适用的部分。用实际运行验证加载与生命周期，按项目计划处理失败、暂停、重开、离焦及联机同步。
12. **实机画面检查与品质打磨。** 从正式入口进入各主要场景，对照 `art-plan.md`、可用的策划效果图和 `game-design.md` 允许的界面，按[实机画面对照](references/acceptance.md#实机画面对照)逐场景采证、自评、修正并复拍，直至满足[美术评分与否决条件](../../Books/品质准则.md#美术评分与否决条件)。使用程序化动效或未使用 `game_asset` 的游戏也要执行本步。
13. **校验、修正并交接。** 按 `development-plan.md` 和 `game-design.md` 的[验收流程](references/acceptance.md)执行构建、测试、浏览器试玩和实机验证。完成实机打磨和必要的补测，修复后复测受影响的流程，补齐验收证据。汇总实际开发用时供复盘，禁止凑时长。按[交付说明规范](../../Books/品质准则.md#交付说明规范)生成或更新 `project/交付说明.md`，将其纳入最终自检。适用的必需项全部达标后交出原始证据供独立审查。确受工具、设备或用户决策阻塞时，保留已有产物，报告未完成项、已尝试的办法和原因，不得宣称通过。

专项步骤按本次完整插件清单和对应计划执行。插件接入后，按计划制作或接入所需的配置、行为树及资源。有产出要求的步骤遇到 MCP 或输入缺失时，先恢复连接或补足已有上下文能确定的信息，再记录仍然存在的阻塞。

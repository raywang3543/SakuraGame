# 资源制作与接入

## 资源目录约定

- `project/audios/` 和 `project/arts/` 只保留当前版本接入游戏的最终导出结果及随附许可。音频沿用 GameAsset 的 `assets/shared/audio/` 下的相对路径。美术建议沿用 `assets/` 下的分类路径，保留模型、光照文件、图集和配套数据的相对位置。
- 制作和转换均在 `Tools/Agent/` 下进行。生成脚本、SVG 源稿、模型工程、字体原件、谱面、分轨、未采用的母版、历史版本、候选、预览和报告留在该目录。只复制选定的成品，避免将整个制作目录复制到工程或插件。用户提供的原件保留在原位置。
- 更新时重新导出，按文件同步成品和 GameAsset 副本，移走已停用的版本。按计划、资源键和构建结果核对，不能只看扩展名。编译依赖（如着色器和构建清单）放在应用或插件实际读取的位置。将必要的来源、署名与许可写入计划或随包许可文件。清空临时目录后仍须能从工程独立构建，计划和交付说明不得依赖临时文件或验收报告。

## 配乐和音效

- **复用音频。** 按 `audio-plan.md` 的来源和用途接入已有文件。用户提供的 WAV、MP3 或 OGG 优先使用，可直接解码时保留原格式并跳过生成。目标平台确需转换时，从源文件转换为可播放的副本并保留原件。实施时新增或替换用户指定的音频，或因转换改变目标文件名时，同步更新 `audio-plan.md`、`asset-scope.audio` 和受影响的开发说明。
- **创作游戏配乐。** 需要新制背景音乐时，默认调用 [audio-make](../../audio-make/SKILL.md) 为当前游戏创作原创旋律并完成编曲。用户已确认其他制作方式、改编来源或目标格式时按计划执行。沿用项目已有命名。
  1. 结合 `audio-plan.md` 中的创作提示词、玩家操作和关卡节奏，按 [audio-make 原创流程](../../audio-make/SKILL.md#从描述创作原创乐谱) 先研究参考曲谱、比较独立写出的候选主题，再完成和声、配器和段落。为关键音效留出空间，循环曲写好末句到首句的过渡。
  2. 编写多声部 MusicXML 源谱，在技能目录运行 `python3 scripts/pipeline.py --input <源谱路径> --name <曲名>`。按技能的「游戏 BGM：音色库选型与峰值对齐」选择 `--soundfont` 和 `--normalize-to`。若项目已配置 `audio`，传入 `--manifest ../../project/plans/manifest.json` 使用项目设置。
  3. 复核旋律和编配是否符合玩法，按技能要求在 `Report.md` 记录结果。默认接入本次导出的 MP3，位于仓库根目录下的 `Tools/Agent/audio-make/<曲名>/<曲名>.mp3`。循环曲先检查 WAV 的时长与首尾衔接，再在游戏中试听实际接入文件的循环效果。
- **新制音效。** 有其他已确认的制作方式或目标格式时按计划执行。默认按 [audio-make 音效流程](../../audio-make/SKILL.md#创作事件音效) 为每个事件先搜索 PlinkFX 参考音效，结合提示词和参考特征独立编写短谱、渲染并复核。在各自的 `Report.md` 中记录参考与创作取舍。按计划文件名只接入本次创作的 WAV，默认位于仓库根目录下的 `Tools/Agent/audio-make/<音效名>/<音效名>.wav`。
- **保存和复制。** 将要接入的音乐和音效先保存到 `project/audios/`，再复制到 `project/packages/GameAsset/assets/shared/audio/`。可按项目约定使用 `music/` 和 `sfx/` 子目录。
- **登记和接入。** 在 GameAsset 的 `pubspec.yaml` 中通过 `flutter.assets` 登记实际子目录或文件，用 `AssetRef(AssetCategory.audio, ...)` 引用相对路径。配乐用 `MusicCue` 登记，音效用 `SoundCue` 登记，按目录 ID 播放。按 [GameAudio 规则](../../../Books/packages/GameAudio.md) 核对 Web 的 SoLoud 初始化、在真实用户手势中启用音频、静音回退和重开时的播放实例生命周期。在对应游戏场景中试听配乐并核对循环，在游戏中触发并试听音效。

## 美术资产

按 `art-plan.md` 的统一美术方向、资产表与参考编号制作。优先执行用户指定的制作方式和格式，直接复用的资产保留原件。2D 新制图像遵循[策划选定的方式](../../plan-game/references/art-references.md#2d-游戏)。实现时生图工具不可用或未获得可用图片，也按以下流程转用 `svg-make`，记录原因和源文件路径，保持已确认的画风、尺寸、状态与运行时文件名。用户锁定制作方式时遵守该约束。

### 用 svg-make 制作 2D 图像

1. 阅读并调用 [svg-make](../../svg-make/SKILL.md)，按技能初始化环境。依据文字规格、本地参考和可用裁图创作，只有要求忠实转换时才按原图转换流程执行。将可编辑源稿保存在 `Tools/Agent/svg-make/<资产名>/`，多部件作品同目录保存 `scene.json`。按部件分组，统一各帧的画布、比例和锚点。
2. 用技能的 `validate_svg.py` 校验源稿，有绑定场景时附加 `--scene scene.json`。用 `render_svg.py` 按目标宽度和画布比例导出 PNG，例如在 `Tools/Agent/svg-make/runner/` 中将 `runner.svg` 导出为 `runner.png`，确认成品后复制到 `project/arts/2d/sprites/`。按技能复核预览，检查输出尺寸、实际显示大小和深浅底色下的透明边缘。需要图集时按计划排列各帧并核对帧序、间距及配套数据。修改时先改 SVG，再重新校验、导出和更新插件副本。
3. 由 Dart 根据玩法状态驱动部件变换、切帧和循环，继续用代码实现粒子、拖尾、镜头和交互反馈，按需使用 Shader。用连续帧检查起势、响应、收尾及锚点。缺少生图工具时不要改用 Dart 重画角色、道具或背景。若导出失败，按[工具说明](../../svg-make/references/tooling.md)排查并记录未解决的阻塞。

### 运行时接入

将运行时文件先保存到 `project/arts/`，再复制到 `project/packages/GameAsset/assets/`。制作时使用的 SVG 源稿、场景映射和检查预览留在 `Tools/Agent/`。按 [GameAsset 规则](../../../Books/packages/GameAsset.md) 将精灵 PNG 放入 `2d/sprites/`、图集图片放入 `2d/atlases/`，动画数据和 Shader 放入各自类别，通用图片和字体归共享目录。3D 模型、贴图和材质按类别存放。3D 独立模型按资产表直接复用、转换或制作后导出 `.glb`，采用程序化建模时也以 GLB 文件接入游戏。

按文件类型登记 `flutter.assets`、`flutter.shaders` 或 `flutter.fonts`。按[实机质感要求](../../../Books/品质准则.md#商业级实机质感)把主体、近景道具和背景放到同一游玩镜头中检查比例、轮廓、透明边缘、材质及识别度。对照资产表逐个触发动作和外观变体，替换临时占位物，检查复用素材与新制素材的风格是否一致。

## 3D 场景

按场景需求组织地形、摆放、光照、镜头参考和玩法所需的出生点、可行走区域与碰撞。新建时按以下顺序制作，复用已有成品时直接核对接入。

1. **生成模型和光照。** 读取 [Vegetation Studio MCP 指南](../../../Books/thirdParty/foliage-mass-prototype.md)并按 [Flutter Scene Editor 说明](../../../Books/thirdParty/flutter-scene-editor.md)复查本机环境。适合的部分优先在 Vegetation Studio 的 Scene Studio 中布置，检查关键视角和模型预算。用 `scene_export_glb` 导出 GLB。要继续在编辑器中加工或需要光照时，设置 `includeLighting: true`，记录同次导出的 GLB 路径和 `lightingPath`，确认两份文件有效。
2. **继续编辑（可选）。** Flutter Scene Editor 可用且适合当前场景时，导入上一步的 GLB，按配套光照 JSON 校准并继续搭建，按[编辑与导出流程](../../../Books/thirdParty/flutter-scene-editor.md#编辑与导出)保存最终场景和依赖。跳过此步时直接使用第一步的成品。
3. **接入游戏。** 将最终场景及构建、运行所需的依赖先保存到 `project/arts/` 下的场景目录，再复制到 GameAsset，保留相对路径。新场景可放在 `project/packages/GameAsset/assets/3d/models/scenes/<场景名>/`。直接使用 GLB 时，在 GameAsset 的 `flutter.assets` 登记模型及所需的配套文件，用 GameAsset 资源键加载。使用 `.fscene` 时按[场景编译与加载](../../../Books/thirdParty/flutter-scene-editor.md#场景编译与加载)接入。

根据 [3D 引擎规则](../../../Books/packages/engine3d.md)核对尺寸、坐标系、材质和光的类型、位置、颜色及强度。光照 JSON 含 Three.js 设置时，按目标引擎支持的字段显式转换。在真实游戏相机中验证最终布局和光照，以及玩家能走到、碰到和看见的内容。

## 行为树

按 `ai-plan.md` 定义优先级、分支中断与恢复、默认行为和可观察的触发结果。调用 Behavior Trees MCP 的 `list_node_types`，可用 `get_example` 核对模板。用计划定义 Behavior3 树，声明自定义节点类别与属性，提交 `validate_tree` 并处理诊断。需要转换时用 `convert_tree` 的 `behavior3` 输出。将验证通过的 JSON 及计划所需的 AI 资源文件先保存到 `project/AIs/`，再复制到 `project/packages/GameAI/assets/AI/`。工具接口见 [Behavior Trees](../../../Books/thirdParty/behaviortrees.md)。

按 [GameAI 包文档](../../../Books/packages/GameAI.md) 在应用的 `flutter.assets` 登记实际的 `packages/game_ai/assets/AI/<文件>.json`。用 `Behavior3TreeDefinition` 验证运行时可加载，为每种自定义节点名注册相符的工厂。每个角色实例化独立树和黑板，由宿主推进 `tick()`，需要随游戏暂停的计时由游戏时钟驱动。用玩家可观察的行为验证分支切换与默认行为。

# 资源制作与接入

## 资源目录约定

- `project/audios/` 和 `project/arts/` 只保留当前版本接入游戏的最终导出结果及随附许可。音频沿用 GameAsset 的 `assets/shared/audio/` 下的相对路径。美术建议沿用 `assets/` 下的分类路径，保留模型、光照文件、图集和配套数据的相对位置。
- 制作和转换均在 `Tools/Agent/` 下进行。生成脚本、SVG 源稿、模型工程、字体原件、谱面、分轨、未采用的母版、历史版本、候选、预览和报告留在该目录。只复制选定的成品，避免将整个制作目录复制到工程或插件。用户提供的原件保留在原位置。
- 更新时重新导出，按文件同步成品和 GameAsset 副本，移走已停用的版本。按计划、资源键和构建结果核对，不能只看扩展名。编译依赖（如着色器和构建清单）放在应用或插件实际读取的位置。将必要的来源、署名与许可写入计划或随包许可文件。清空临时目录后仍须能从工程独立构建，计划和交付说明不得依赖临时文件或验收报告。

## 配乐和音效

按[音频计划规则](../../plan-game/references/audio-planning.md)确定来源、制作方式与目标格式。以下仅说明制作、导出与接入，实机质量按[实机音频自测](acceptance.md#实机音频自测)验证。

- **复用音频。** 按 `audio-plan.md` 的来源和用途接入已有文件。用户提供的 WAV、MP3 或 OGG 优先使用，可直接解码时保留原格式并跳过生成。目标平台确需转换时，从源文件转换为可播放的副本并保留原件。实施时新增或替换用户指定的音频，或因转换改变目标文件名时，同步更新 `audio-plan.md`、`asset-scope.audio`、适用的 `manifest.json` 中的 `mainBgm` 和受影响的开发说明。
- **创作游戏配乐。** 采用 `audio-make` 时沿用项目已有命名，按以下步骤制作。
  1. 结合 `audio-plan.md` 中的创作提示词、玩家操作和关卡节奏，按 [audio-make 原创流程](../../audio-make/SKILL.md#从描述创作原创乐谱) 先研究参考曲谱、比较独立写出的候选主题，再完成和声、配器和段落。为关键音效留出空间，循环曲写好末句到首句的过渡。
  2. 编写多声部 MusicXML 源谱，在技能目录运行 `python3 scripts/pipeline.py --input <源谱路径> --name <曲名>`。按技能的「游戏 BGM：音色库选型与峰值对齐」选择 `--soundfont` 和 `--normalize-to`。若项目已配置 `audio`，传入 `--manifest ../../project/plans/manifest.json` 使用项目设置。
  3. 复核旋律和编配是否符合玩法，按技能要求在 `Report.md` 记录结果。默认接入本次导出的 MP3，位于仓库根目录下的 `Tools/Agent/audio-make/<曲名>/<曲名>.mp3`。循环曲先检查 WAV 的时长与首尾衔接，再在游戏中试听实际接入文件的循环效果。
- **新制音效。** 采用 `audio-make` 时按 [audio-make 音效流程](../../audio-make/SKILL.md#创作事件音效) 为每个事件先搜索 PlinkFX 参考音效，结合提示词和参考特征独立编写短谱、渲染并复核。在各自的 `Report.md` 中记录参考与创作取舍。按计划文件名与格式接入成品。管线输出的 WAV 默认位于仓库根目录下的 `Tools/Agent/audio-make/<音效名>/<音效名>.wav`。
- **保存和复制。** 将要接入的音乐和音效先保存到 `project/audios/`，再复制到 `project/packages/GameAsset/assets/shared/audio/`。可按项目约定使用 `music/` 和 `sfx/` 子目录。
- **登记和接入。** 在 GameAsset 的 `pubspec.yaml` 中通过 `flutter.assets` 登记实际子目录或文件，用 `AssetRef(AssetCategory.audio, ...)` 引用相对路径。配乐用 `MusicCue` 登记，音效用 `SoundCue` 登记，按目录 ID 播放。按 [GameAudio 规则](../../../Books/packages/GameAudio.md) 核对 Web 的 SoLoud 初始化、在真实用户手势中启用音频、静音回退和重开时的播放实例生命周期。在对应游戏场景中试听配乐并核对循环，在游戏中触发并试听音效。

## 美术资产

按 `art-plan.md` 的统一美术方向、资产表与参考编号制作。优先执行用户指定的制作方式和格式，直接复用的资产保留原件。2D 新制图像遵循[策划选定的方式](../../plan-game/references/art-references.md#2d-游戏)。生图工具不可用或未获得可用图片时，普通图像和堆叠俯视原图默认转用 `svg-make`，记录原因和源文件路径，保持已确认的画风、尺寸、状态与运行时文件名。用户锁定制作方式时遵守该约束。

### 2D 瓦片地图

1. **制作地图。** 按 [DualGridTiles 指南](../../../Books/thirdParty/dualgridtiles.md)准备瓦片尺寸一致的 4×4 PNG 图集。在 `Tools/Agent/` 下用 `create_project` 新建工程或载入已有工程，用 `apply_operations` 编辑地形、笔刷和装饰。也可在编辑器中制作并保存工程 JSON。角点包含右边界和下边界，检查格子时用瓦片坐标。
2. **校验和导出。** 对最新保存的工程调用 `validate_project` 和 `preview_map`，检查图层顺序、接缝、地标与通路。校验通过后用 `export_map` 指定 `format: "package"` 和输出路径，或在编辑器中导出「游戏资源包 ZIP」。核对 `map.json` 引用的图集和装饰 PNG 均在包内。工程 JSON 和合成预览留在制作目录。
3. **加载和交互。** 将 ZIP 保存到 `project/arts/2d/atlases/maps/`，按 [GameAsset 约定](../../../Books/packages/GameAsset.md#2d-材质与地图资源)复制到 `project/packages/GameAsset/assets/2d/atlases/maps/` 并登记。按 [DualGrid 示例](../../../Books/packages/engine2d.md#dualgrid-双网格地图)用 `DualGridAsset.load(ref.bundleKey)` 加载，将 `DualGridComponent` 加入世界。结合地图原点、缩放和瓦片尺寸换算坐标，按计划实现碰撞、寻路和触发。运行时改地形时同步更新相关规则。最后一个使用者卸载后释放地图资源。

### 2D 材质与光照

1. **准备底图。** 按 [Material2D 指南](../../../Books/thirdParty/material2d.md)选定受光区域对应的最终图像。若给固定瓦片地图制作整图材质，可用 DualGridTiles 的 `export_map` 指定 `format: "map"` 导出原尺寸合成图作输入。地图布局变化后重新生成受影响的贴图。运行时可变的区域按计划分块更新或排除。
2. **预览和导出。** 用 `preview_material` 改变光源位置，检查凹凸方向、细节和反射范围。用相同底图、预设和材质参数调用 `export_maps`，指定 `maps: ["engine2d"]` 和新的 `outputDir`。也可在编辑器导出「engine2d 合并贴图」。确认 `_engine2d.png` 与底图尺寸一致、透明区域对齐，保留无损 PNG。参数文件 `_material.json` 与预览留在 `Tools/Agent/`。
3. **接入光照。** 将运行时需要的底图和合并贴图保存到 `project/arts/2d/sprites/materials/`，已有底图沿用原资源键。按 [GameAsset 约定](../../../Books/packages/GameAsset.md#2d-材质与地图资源)同步、登记并加载。按 [engine2d 示例](../../../Books/packages/engine2d.md#法线贴图镜面高光与灯高)将 `NormalSurface` 直接添加到 `LightingComponent`，指定 `NormalEncoding.rgSpecular`，使 `bounds` 对齐底图的世界矩形。游戏单独配置环境色、光源、灯高及遮挡，预览灯光不会随贴图导出。检查受光范围内的精灵与 HUD 绘制顺序，组件卸载后再释放图片。

### 2D 像素游戏的精灵堆叠

1. **复核选材。** 按[策划判断规则](../../plan-game/references/art-references.md#2d-像素游戏的精灵堆叠)逐项核对镜头、动作和结构。旧计划未指定制作方式时也自动判断。适合的新制或重烘焙资产默认调用 [sprite-stack-make](../../sprite-stack-make/SKILL.md)。同步补齐 `art-plan.md`、`asset-scope.art` 和开发验收项，涉及已确认的设计变更时交回策划。普通资产沿用原流程。
2. **准备输入。** 阅读转换技能，将输入与导出分目录存放。按实际结构制作透明背景的俯视 `source.png` 和等尺寸、同方向、逐像素对齐的灰度 `heightmap.png`。缺少高度图时按结构补绘并说明推断部分，禁止直接以亮度代替高度。悬空处按需提供 `bottom.png`，多段结构按计划分件。用 `svg-make` 生成的俯视 PNG 仅作输入，留在临时目录。
3. **导出和复核。** 每个资产或部件用独立名称，指定 `--output Tools/Agent/sprite-stack/<资产名>` 和 `--preview`，按规格设置层数、层距、枢轴及可选的 `--bottom`、`--normal`、`--shadow`。检查切片尺寸、正侧背面、旋转中心和层间连续性。复用已有合规堆叠成品时可跳过制作，直接核对清单。
4. **同步成品。** 核对 `stack.json` 引用与计划一致后，逐个运行[同步脚本](../scripts/sync_sprite_stack.py)。以 `rover` 为例，从仓库根执行 `python3 Skills/implement-game/scripts/sync_sprite_stack.py Tools/Agent/sprite-stack/rover`。脚本以导出目录名为资产名，先同步到 `project/arts/2d/atlases/<资产名>/`，再同步到 `project/packages/GameAsset/assets/2d/atlases/<资产名>/`。只同步 `stack.json`、`stack.png` 和清单引用的 `normal.png`、`shadow.png`，更新时移除旧清单已停用的可选图。原图、高度图、底部图、配置和 `preview.webp` 均不随包交付。
5. **登记和加载。** 在 `project/packages/GameAsset/pubspec.yaml` 的 `flutter.assets` 逐项登记实际子目录，如 `assets/2d/atlases/rover/`。按 [GameAsset](../../../Books/packages/GameAsset.md) 和 [engine2d](../../../Books/packages/engine2d.md#精灵堆叠) 用 `SpriteStackAsset.load(AssetRef(AssetCategory.atlas, 'rover/stack.json').bundleKey)` 加载，交给 `SpriteStackComponent`。使用最近邻采样，以 `yaw` 和 `pitch` 控制朝向与俯角。需要动态光照时配合 `SpriteStackLight`。共享资产在最后一个使用者移除后释放。
6. **实机验证。** 比对两份成品及 Web 构建包中的文件。从游戏入口验证真实资源键、不同朝向和俯角下的接地、遮挡、层间缝隙、像素边缘与适用的法线光照和投影，检查高密度场景性能、重开和控制台错误。离线预览不含实时法线着色，须以实机结果验收。

### 用 svg-make 制作 2D 图像

1. 阅读并调用 [svg-make](../../svg-make/SKILL.md)，按技能初始化环境。依据文字规格、本地参考和可用裁图创作，只有要求忠实转换时才按原图转换流程执行。将可编辑源稿保存在 `Tools/Agent/svg-make/<资产名>/`，多部件作品同目录保存 `scene.json`。按部件分组，统一各帧的画布、比例和锚点。
2. 用技能的 `validate_svg.py` 校验源稿，有绑定场景时附加 `--scene scene.json`。用 `render_svg.py` 按目标宽度和画布比例导出 PNG，例如在 `Tools/Agent/svg-make/runner/` 中将 `runner.svg` 导出为 `runner.png`。堆叠原图转入[精灵堆叠流程](#2d-像素游戏的精灵堆叠)，普通精灵成品复制到 `project/arts/2d/sprites/`。按技能复核预览，检查输出尺寸、实际显示大小和深浅底色下的透明边缘。需要图集时按计划排列各帧并核对帧序、间距及配套数据。修改时先改 SVG，再重新校验、导出和更新插件副本。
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

---
name: audio-make
description: 新制游戏或界面音效时，默认先搜索 PlinkFX 参考音效，再独立写短谱并导出 WAV。创作音乐或旋律时，默认先选取并研究参考曲谱，再独立写谱。支持游戏 BGM、整套 OST、探索与 Boss 战配乐、循环与动态分层设计及评审。也可从 music21 或 thesession.org 检索曲谱、配伴奏、移调改编，或将 ABC、MusicXML、MIDI 转为音频和五线谱。
---

# 乐谱管线（audio-make）

把「一段音乐描述或一份乐谱」变成 6 类交付文件：**最终 MusicXML 乐谱 + SVG 五线谱 + WAV + MIDI + MP3 + Report.md**。
中间产物（原始谱、编曲谱、修复谱、各步 JSON 报告）在管线结束前自动清理，交付目录不留冗余。

## 任务选择与游戏音乐知识

**原创作曲默认先研究参考曲谱。** 普通作曲、写新旋律、游戏 BGM 和整套 OST 都执行下方[原创流程](#从描述创作原创乐谱)，无需用户另提搜索要求。游戏配乐另读对应的游戏指南。用户明确不要参考时直接独立写谱，要求离线时只用本地资料。

**新制事件音效默认先搜索 PlinkFX。** 点击、拾取、跳跃、碰撞等按[创作事件音效](#创作事件音效)逐项执行，无需用户另提搜索要求。音效不走参考曲谱检索。直接复用或转换已有音频时跳过创作步骤。

只检索、给已有旋律配伴奏、保留主题改编、转换和指定参数处理沿用各自的直接路径。只要方案、分析、评审或候选时按需回答，不主动生成或改写作品。仅实际出谱与渲染时要求六类交付。

按需阅读下表，专项任务可组合。所有路径相对本技能目录。

| 任务 | 阅读与动作 |
|---|---|
| 游戏原创、重新编曲、按项目配乐、整套 OST | 用 [01 创作工作流](references/game-music/01-design-workflow.md) 提炼场景，原创先按 07 研究参考，再按 [02 作曲理论](references/game-music/02-composition-theory.md) 和 [05 配器](references/game-music/05-orchestration.md) 写谱，最后用 08 复核 |
| 城镇、探索、潜行、解谜等场景 | 加读 [03 场景](references/game-music/03-scene-recipes.md)，按玩家动作挑选相应条目 |
| 遭遇、Boss、追逐、战斗阶段 | 加读 [04 战斗](references/game-music/04-battle-music.md)，检查主动交战的前五秒 |
| 循环、同步分层、状态切换 | 加读 [06 循环与动态音乐](references/game-music/06-adaptive-music.md)，区分谱内实现和引擎建议 |
| 所有原创作曲、研究参考曲、保留原主题改编 | 读 [07 乐谱研究](references/game-music/07-score-study.md)，区分独立写谱和保留原作材料 |
| 评价、诊断、交付游戏配乐 | 读 [08 音乐性复核](references/game-music/08-quality-review.md)，按问题补读相关指南 |

游戏创作时，Agent 阅读策划和相关资源，用研究结果完善内部设计卡。自然语言即可启动，不强制提供配置或逐步确认。`--manifest` 只负责音色库与峰值目标。整套 OST 可共享研究结果，先统一原创主题，再逐曲创作、渲染和复核。

已有完整配器的源谱默认直接用 `pipeline.py --input`，避免重复叠加 `--harmonize`、`--vary`、前尾奏或改写指定保留声部。最后一次管线成功后，Agent 按 08 在现有 `Report.md` 补写游戏音乐设计与复核，保留技术结果和六类交付。多声部乐谱可用于分层设计，当前管线输出整曲混音，未自动导出独立 WAV 分轨或实现游戏引擎切换。

## 管线

原创时 Agent 在管线外完成选谱、研究和候选比较，只有独立写出的新谱进入 `pipeline.py --input`。直接处理已有作品时用 `--input` 读取本地文件，或用 `--query` 取得曲库原谱。管线本身不会根据文件名猜测创作意图。

```
                本地乐谱
                    │
                    ▼
             compose.py（二次创作，music21）
                    │  .arranged.musicxml
                    ▼
        repair_render.py（scoreproof：修复 + 报告 + SVG）
                    │  .repaired.musicxml + .svg + 报告
                    ▼
        render_audio.py（MIDI → tinysoundfont → WAV → lameenc → MP3）
                    │
                    ▼
        pipeline.py 收尾规整（finalize_output）：
          修复谱定名 <name>.musicxml、报告定名 Report.md、清理中间产物、校验 6 类文件
```

音频始终基于**修复后**的乐谱渲染，因此听到的内容与谱面一致；交付目录里这份谱就是 `<name>.musicxml`。

## 可移植性

乐谱渲染管线**只依赖 Python 解释器与 pip 包**。音效创作前的 PlinkFX 检索在管线外执行。渲染不调用 fluidsynth、ffmpeg、brew 等命令行程序，
也不读取 `~/Library`、`~/.fluidsynth`、`/usr/share/sounds` 之类的本机路径（音色库只认技能目录或 `MSP_SOUNDFONT`）：

| 环节 | 实现 | 说明 |
| --- | --- | --- |
| WAV | `tinysoundfont` | 进程内加载 SoundFont 并按 MIDI 事件时间渲染 |
| MP3 | `lameenc` | 进程内把 PCM 编码成 MP3；不可用时回退 `pydub` + `imageio-ffmpeg` 自带二进制 |
| 音色库 | `assets/soundfonts/basic/GeneralUser-GS.sf2` | 技能默认库，随技能目录迁移；缺失时 `setup_env.py` 自动下载；进阶库放 `assets/soundfonts/advanced/` 按需指定 |

换到另一台机器只需要：拷贝技能目录 → `python3 scripts/setup_env.py` → `python3 scripts/env_check.py`。
`scripts/.venv` 含绝对路径，拷贝技能时跳过该目录，让 `setup_env.py` 在新机器上重建。

## 运行前先确认虚拟环境（每次执行脚本前）

运行脚本时，`ensure_runtime()` 会在当前解释器版本过低或缺少依赖时自动切换到 `scripts/.venv`。
如果此时虚拟环境不存在，脚本会以退出码 2 结束，不会自动重建。运行前先在技能根目录执行以下检查。

```bash
test -x scripts/.venv/bin/python || python3 scripts/setup_env.py
python3 scripts/env_check.py   # 可选，确认解释器、依赖、引擎、音色库都就绪
```

看到 `运行环境不满足要求 … 请先执行一次环境准备` 就是这个情况：先跑 `setup_env.py`，再重跑原来的脚本。
如果技能路径变了且保留了旧环境，执行 `python3 scripts/setup_env.py --force-venv` 重建 `scripts/.venv`。
默认音色库在 `assets/soundfonts/basic/GeneralUser-GS.sf2`（进阶库在 `assets/soundfonts/advanced/`），重建环境时会自动检测并跳过已有音色库的下载。

## 首次使用

```bash
python3 scripts/setup_env.py     # 建 scripts/.venv（Python 3.12）+ 装 pip 依赖 + 下载音色库到 assets/soundfonts/basic/
python3 scripts/env_check.py --full   # 自检：解释器、依赖、WAV 引擎、音色库、MP3 编码器、曲库、API
```

所有脚本都可以直接用 `python3 scripts/xxx.py` 调用。要直接导入 `music21` 时，使用 `scripts/.venv/bin/python`。scoreproof 与 music21 ≥10 都需要 Python ≥3.12。

默认用 Python 3.12 建环境（`setup_env.py --python 3.13` 可改）。虚拟环境**一律用 Python 标准库 `venv` 在技能目录内创建、依赖用 `pip` 安装**，不需要 `uv`。
3.13/3.14 也能跑，但 pydub 0.25.1 在 3.13+ 上需要 `audioop` 垫片，`requirements.txt` 已按版本声明 `audioop-lts`，无需额外处理。

## 检索来源约定

用户说“从技能的曲库中寻找乐谱”时，一律按 **music21 内置曲库**处理，检索时显式传 `--source corpus`。
这是调用方的约定，脚本本身不会识别这句话，仍需要这个参数才生效。

## 创作事件音效

1. **搜索对应音效。** 先读 [PlinkFX 使用说明](../../Books/thirdParty/plinkfx.md)。根据触发动作、材质和预期反馈，在 PlinkFX 本地目录中按分类和英文关键词搜索。可用 MCP 的 `list_sounds`（`category`、`query`）或下方 CLI。没有同名效果时，换近义词、扩大分类，按起音、主体或尾音分别找相近参考。
2. **提取参考特征。** 选择最贴近事件的候选，用 `show_sound(name="coin-soft")` 和 `measure_sound(sound="coin-soft")` 或对应 CLI 查看配方和测量值。将示例名换成所选音效名，结合触发频率决定借鉴哪些特征。例如连续拾取金币时可借鉴快速上行的双音，缩短尾音以减少叠响。只看名称或描述不算完成参考研究。
3. **独立创作。** 按目标设计新的音色、音高走向、节奏、力度和衰减，编写短谱。在技能目录运行 `python3 scripts/pipeline.py --input <源谱路径> --name <音效名>`，音效名不含扩展名。需要自然衰减时用 `--tail-seconds` 指定额外尾音秒数。PlinkFX 仅供参考，不直接交付预设或其渲染文件。
4. **复核成品。** 检查 WAV 的实际时长、起音和尾音，按事件触发节奏试听。可用 PlinkFX 的 `measure <成品.wav> --like <参考名>` 对比时长与响度，用 `check <成品.wav> --cat <分类>` 排查爆音和截尾。发现问题时调整短谱或渲染参数，重新渲染并复测。最后在已有 `Report.md` 补记 PlinkFX 音效名、借鉴的特征、原创调整与复核结果。未试听时注明。

例如在仓库根目录为轻柔的金币拾取声查找参考。CLI 的 `list` 接受分类，按输出中的名称和描述筛选，再查看选中的音效。

```bash
node ThirdParty/PlinkFX/dist/cli.js list pickup | grep -i coin
node ThirdParty/PlinkFX/dist/cli.js show coin-soft
node ThirdParty/PlinkFX/dist/cli.js measure coin-soft --json
```

CLI 未构建且 MCP 不可用时，可直接搜索 `ThirdParty/PlinkFX/library/catalog.gen.json` 的 `sounds`，按 `cat`、`name`、`desc` 筛选，查看测量值 `m` 和包络 `env`。CLI 和 MCP 使用 `name`（如 `coin-soft`），与内部 `id`（如 `coinSoft`）可能不同。仍无合适参考或目录不可用时，记录尝试和限制，依据需求独立创作，不虚构参考。用户明确不要参考或限定来源时遵从其要求。

## 从描述创作原创乐谱

1. **定目标、找谱。** 从用途、情绪、时长和演奏限制确定研究问题。按 [07 乐谱研究](references/game-music/07-score-study.md) 优先读用户指定材料，缺少时主动用 `fetch_score.py` 搜索、筛选并实际取谱。只看标题不算研究。
2. **提炼写法、选主题。** 用 `study_score.py` 或可读谱面提取具体小节证据，比较多首作品的节奏、和声、声部与结构。把适用的方法写入设计卡，独立试写不同主题，比较后再展开低音、段落与配器。
3. **独立写谱、渲染。** 用 `music21` 从空谱逐声部写出新 MusicXML，单旋律可写新 ABC。将新谱交给 `pipeline.py --input`，仅在新谱需要补伴奏等处理时加相应参数。禁止用检索谱直接变奏、移调、拼接或换乐器后当作原创。
4. **对照复核。** 按 07 对照最终谱与参考，过近则重写并复测。核对音频，循环曲检查 WAV 时长与接缝。最后在现有 `Report.md` 记录参考来源、小节证据、借鉴方法、原创差异、候选取舍、复核范围及实际音色库。未能取谱或未试听要说明，游戏曲目合并到 08 的复核章节。

在技能目录执行，例如将已写好的多声部源谱交给管线处理。

```bash
python3 scripts/pipeline.py --input ../../Tools/Agent/original.musicxml --name original
```

## 直接处理已有乐谱的三种用法

```bash
# 1) 本地乐谱（.abc / .musicxml / .mxl / .mid）→ 仓库根目录下的 Tools/Agent/audio-make/my-tune/
python3 scripts/pipeline.py --input tune.abc --name my-tune

# 2) 关键词检索（默认先 thesession.org，再 music21 曲库）→ 仓库根目录下的 Tools/Agent/audio-make/<曲名>/
python3 scripts/pipeline.py --query "drowsy maggie" --source session
python3 scripts/pipeline.py --query "bach" --source corpus --limit 5 --pick 0

# 3) 先看候选再决定（不写任何文件）
python3 scripts/pipeline.py --query "cooley's" --list

# 换输出根目录（子目录规则不变）：--out-dir ~/Music/scores
# 排查问题时保留中间产物：--keep-intermediates（默认清理）
```

常用组合：

```bash
# 移到 A 大调 + 分解和弦伴奏 + 前奏尾奏，并额外导出 PNG 便于目视检查
python3 scripts/pipeline.py --input tune.abc \
  --to-key "A major" --harmonize arpeggio --intro 1 --outro 1 --png

# 截取 1-8 小节、换成小提琴、加快速度
python3 scripts/pipeline.py --input tune.abc \
  --bars 1-8 --instrument Violin --tempo 132

# 两首拼成组曲
python3 scripts/pipeline.py --input a.abc --append b.abc --suite-title "Set"
```

分步执行时用单步脚本：`fetch_score.py`（取谱）、`compose.py`（二次创作）、`repair_render.py`（修复 + SVG + 报告）、`render_audio.py`（MIDI/WAV/MP3）。每个脚本都支持 `--json` 便于程序化处理，`--help` 查看全部参数。
**单步脚本的产物是中间态，规整只由 `pipeline.py` 保证**：调试时把它们的 `--out-dir` 指到临时目录，
不要指向交付目录，否则会重新引入中间文件。

## 游戏 BGM：音色库选型与峰值对齐

制作游戏背景音乐时，音色库决定听感与风格，且不同库的原始响度差异很大，按项目需要对齐峰值，并单独复核听感响度。

### 按游戏类型选音色库

| 游戏类型 / 场景 | 推荐音色库 | 理由 |
| --- | --- | --- |
| 通用、多风格、不知道选哪个 | `FluidR3 GM`（~148 MB，MIT） | 钢琴温暖、弦乐丰富、各乐器平衡，最全能 |
| 复古 / 像素 / 8-16bit 怀旧 | `TimGM6mb`（6 MB）、SC-55 类 SF2 | 体积小、老式音源质感 |
| 日系 JRPG / 动漫 / J-POP | `SGM_V2_01.sf2`（~97 MB） | 日系流行与游戏音色调校 |
| 摇滚 / 动作 / 射击 | `Arachno SoundFont - Version 1.0.sf2`（~148 MB） | 动态硬朗，源自经典游戏 MIDI 音源 |
| 史诗 / 奇幻 / 管弦大编制 | `Timbres of Heaven`（~430 MB）、`MuseScore General` | 细节最丰富，弦乐与管弦乐突出 |
| 资源紧张 / 快速迭代 | `GeneralUser-GS.sf2`（~31 MB，技能默认） | 加载快、GS 布局变奏多 |

音色库放在 `assets/soundfonts/`，分两级目录：

- `assets/soundfonts/basic/` —— 基础版，只放技能默认库 `GeneralUser-GS.sf2`（**不传参数时的默认选择**）
- `assets/soundfonts/advanced/` —— 进阶版，放 `FluidR3_GM_GS`、`TimGM6mb`、`SGM_V2_01`、`Arachno` 等进阶库，**不会自动启用**

用 `--soundfont "assets/soundfonts/advanced/<文件名>.sf2"` 指定；文件名含空格要加引号，也可只传裸文件名（如 `--soundfont TimGM6mb.sf2`，按进阶版→基础版顺序查找）。也可用 `MSP_SOUNDFONT` 环境变量批量切换。**注意：把文件放进 `advanced/` 不会自动切换**——默认始终用 `basic/` 下的 `GeneralUser-GS.sf2`，必须显式传参或走下面的 manifest 推断。切换范围仅限 `.sf2` / `.sf3`；Kontakt、SFZ 等专有格式不支持。

### 从项目 manifest 自动推断（推荐）

制作游戏 BGM 时，用 `--manifest` 指向项目的 `project/plans/manifest.json`，技能会按它自动决定音色库和归一化目标，无需每次手敲参数：

```bash
python3 scripts/pipeline.py --input level1.mid --name level1 \
  --manifest ../../project/plans/manifest.json
```

manifest 里可写显式字段（最高优先级，供人工或上游 Agent 定稿）：

```json
"audio": {
  "soundfont": "TimGM6mb.sf2",
  "normalizeTo": 0.89
}
```

未写 `audio` 字段时按项目标签自动推断：`artStyle` 优先于 `genre`，例如 `pixel` → `TimGM6mb`、`anime` → `SGM_V2_01`、`action`/`shooter` → `Arachno`、`rpg` → `SGM_V2_01`、`casual`/`puzzle` → `GeneralUser-GS`；命中标签即套用归一化 `0.89`。标签推断出的音色库文件必须在 `assets/soundfonts/` 的某一级目录中存在，否则回退到默认库。

**优先级（高 → 低）**：命令行 `--soundfont` / `--normalize-to` > manifest `audio` 显式字段 > manifest 标签推断 > `MSP_SOUNDFONT` 环境变量 > 技能默认库 `basic/GeneralUser-GS.sf2`。报告 `audio.engine.soundfont_source` / `normalize_source` 记录本次的值来自哪一层，便于核对。

### 峰值归一化

不同音色库原始峰值差异可达 7 倍（实测 SGM_V2_01 峰值 0.067、Arachno 0.468）。直接用会导致游戏里不同关卡的 BGM 忽大忽小。用 `--normalize-to` 把 WAV 峰值统一到同一水平：

```bash
# 所有 BGM 统一归一化到 0.89（留 11% headroom 防削波）
python3 scripts/pipeline.py --input level1.mid --name level1 \
  --soundfont "assets/soundfonts/advanced/SGM_V2_01.sf2" \
  --normalize-to 0.89 --tail-seconds 0
```

- 取值 `0~1`，推荐 `0.89`；默认 `0` 表示不归一化，保持原行为。
- 报告 `audio.wav.peak_before` / `peak` 记录归一化前后峰值，`audio.engine.normalize_to` 记录目标值。
- 归一化在 WAV 写出前完成，MP3 由该 WAV 编码，编码后峰值可能变化。峰值对齐不能保证听感响度一致，当前管线不执行 LUFS 匹配。
- `--gain` 是合成器增益（影响整体音量与动态），`--normalize-to` 是输出峰值对齐（只缩放最终波形），两者可同时使用；对齐峰值用后者，不要靠手动调 gain。
- 若曲子含 `--fade-out-ms`，淡出在归一化之后作用于 MP3，不影响已写出的 WAV 峰值。
- BGM 循环用 `--tail-seconds 0`（技能默认已关），只关闭额外尾音。按 06 核对 WAV 帧数、回接和听感，未经验证不宣称无缝。

## 二次创作参数（速查）

| 类别 | 参数 | 说明 |
| --- | --- | --- |
| 基础 | `--transpose +2` / `--to-key "G major"` / `--octave -1` | 移调（半音、音程名或目标调） |
| 基础 | `--tempo 132` / `--tempo-scale 1.15` | 设定或按比例调整速度 |
| 基础 | `--meter 3/4` | 换拍并重划小节（音高时值不变） |
| 基础 | `--bars 1-8` | 截取小节（`5-`、`-16` 亦可） |
| 基础 | `--instrument Violin` | 更换乐器（`--instrument-part N` 只改一个声部） |
| 和声 | `--harmonize block\|arpeggio\|alberti\|waltz\|bass` | 配和弦标记 + 伴奏声部 |
| 和声 | `--chord-per-bar 2` / `--accompaniment-instrument "Acoustic Guitar"` | 和弦密度与伴奏乐器 |
| 变奏 | `--vary ornament\|rhythm\|motif\|octave`（可重复） | 邻音装饰 / 节奏加密 / 主题变形 / 八度叠奏 |
| 变奏 | `--vary-density 0.4` / `--seed 42` | 密度与随机种子（同种子结果可复现） |
| 变奏 | `--motif-bars 2` / `--motif-transforms sequence,inversion,retrograde` | 动机长度与变形序列 |
| 结构 | `--intro N` / `--outro N` | 前奏 / 尾奏小节数 |
| 结构 | `--form AABA --section-bars 4` / `--sections "1-8,9-16"` | 段落重排与重复 |
| 结构 | `--append b.abc c.abc --suite-title "Set"` | 拼接成组曲 |

操作按固定顺序应用：`append → sections → meter → transpose → tempo → instrument → vary → harmonize → intro → outro`。顺序影响结果（例如先截取再移调，和先移调再截取得到的日志不同）。完整语义、限制与例子见 `references/compose-ops.md`。

## 产物（交付目录只保留 6 类文件）

默认导出到仓库根目录下的 `Tools/Agent/audio-make/<name>/`。脚本根据技能所在位置确定仓库根目录，从任何工作目录启动都使用同一默认路径。
接入 SakuraGame 时，制作脚本、谱面、MIDI、分轨、试听和报告统一放在 `Tools/Agent/`。按[资源目录约定](../implement-game/references/assets.md#资源目录约定)只把最终采用的音频复制到 `project/audios/`，再同步到 GameAsset。不要把整套管线输出直接写进工程。

使用 `--out-dir` 可以指定其他输出根目录，每首音乐仍会创建独立的 `<name>/` 子目录。相对路径以运行命令时的工作目录为准。
管线结束前会做一次「规整」：
把修复后的乐谱定名为 `<name>.musicxml`、报告定名为 `Report.md`，**清理全部中间产物**。
单页谱面时目录里恰好是下面 6 个文件：

| 文件 | 内容 |
| --- | --- |
| `<name>.musicxml` | 最终乐谱（scoreproof 修复后；音频与谱面的共同来源） |
| `<name>.svg` | 五线谱（Verovio 雕刻；多页时每页一个 SVG，见下方说明） |
| `<name>.wav` | tinysoundfont 渲染的音频（16-bit 立体声，默认无额外尾音，便于 BGM 无缝循环） |
| `<name>.mid` | MIDI（由最终乐谱经 scoreproof 校验转换） |
| `<name>.mp3` | lameenc 编码的 MP3（默认 192k；`--mp3-encoder ffmpeg` 可改走 pydub + ffmpeg） |
| `Report.md` | 完整报告：来源、创作记录、修复项、置信度、音频参数、产物清单 |

**多页谱面是唯一例外**：SVG 按页拆成多个文件（`<name>.svg`、`<name>-2.svg` …），其余 5 类各 1 个，
报告「产物清单」会逐页列出。这是谱面完整性的要求，不视为多余产物。

**被清理的中间产物**：`<name>.source.abc/.musicxml`（原始谱）、`<name>.arranged.musicxml`（编曲谱）、
`<name>.repaired.musicxml`（修复谱，已定名为 `<name>.musicxml`）、`<name>.repair.json` / `.audio.json` /
`.report.json` / `.repair.md` / `.compose.json`（各步报告）、`--png` 生成的 PNG 预览。
需要排查问题时加 `--keep-intermediates` 保留它们（此时仍会额外生成 `<name>.musicxml` 与 `Report.md`）。

**报告里的路径是相对报告文件的**：`Report.md` 里所有路径都相对**报告文件所在目录**书写
（同一目录的产物就是纯文件名），并且只指向这 6 类交付文件，不会出现已清理中间文件的死链。
所以把整个输出目录复制或移动到别处，产物路径依然有效。
两点例外：输入谱与音色库如果在输出目录之外，会写成 `../…` 形式——只移动输出目录时这两条会失效，需要时用 `--out-dir` 重新生成。
终端摘要与 `--json` 仍打印绝对路径，便于直接打开。

所有交付文件与报告直接写入曲目子目录。需要交付到其他位置时，用 `--out-dir` 指定目标根目录，无需先生成再复制。

## 交付前必须确认

1. **6 类交付文件齐全**：`pipeline.py` 结束时会自检（清理中间产物后逐个校验存在且非空），缺文件会直接报错；不要在它报错后仍然声称完成。单页谱面时目录里恰好 6 个文件；多页谱面时 SVG 会多出几页，见「产物」章节。
2. **SVG 是真谱面**：`Report.md` 的「五线谱（SVG）」章节必须显示"谱面内容校验：通过"。想亲眼确认就加 `--png --keep-intermediates` 导出 PNG 预览并打开查看（这两个参数会临时打破"只留 6 个文件"的规范，检查完删掉 PNG 即可）。
3. **报告里的置信度与复检**：关注 `Report.md`（或 `--json` 输出）里的 `repair.confidence`（`exact`/`high`/`medium`/`low`）、`note_recall`，
   以及 `repair.summary.issues`（修复前）与 `issues_after`（修复后复检）。置信度低于 `high`、
   或复检后仍有问题时，要在回复里说明。
4. **音频时长可能长于谱面时值**：MIDI 导出会**展开反复记号**，所以带 `|:` `:|` 的曲子音频会按反复次数变长，
   这是正确行为，不要当成错误。
5. **速度**：检索得到的谱会按曲式补一个惯用速度（`Q:`）；本地谱若没标速度，音频按 120 BPM 渲染，
   报告会提示，可用 `--tempo` 覆盖。
6. **和声编配是启发式的**：`--harmonize` 用规则选和弦，不是人工校对。交付时必须说明这一点，建议用户听一遍。
7. **来源与权利**：thesession.org 与 music21 曲库的曲目版权各自独立，公开发布前提醒用户确认权利状况。
8. **音频引擎**：`Report.md` 的「音频」章节（或 `--json` 的 `audio.engine`）记录实际使用的 WAV 引擎（tinysoundfont）、MP3 编码器（lameenc 或 pydub+ffmpeg）与音色库路径；若 MP3 回退到了 ffmpeg，要在回复里说明。
9. **报告路径**：`Report.md` 里的路径相对报告文件所在目录，且只指向 6 类交付文件；交付前确认产物路径能在报告旁边解析到（`../…` 形式的输入谱/音色库除外）。若发现报告里是绝对路径，说明用的是旧版本脚本，重跑即可。

## 已知限制与排错

- **音色库再分发条款未确认**：GeneralUser GS 仓库里没有 LICENSE 文件，所以技能不随仓库分发该文件，而是由 `setup_env.py` 按需下载到 `assets/soundfonts/basic/`。要把音色库一起打包给别人时，先自行确认授权。
- **MP3 编码有回退链**：默认 `lameenc`（纯库、无子进程）；它不可用时自动改用 `pydub` + ffmpeg，ffmpeg 优先取 `imageio-ffmpeg` 自带二进制，其次才是系统 PATH。任何一条路径都要求产出非空文件，否则直接报错，不会静默失败。
- **系统 ffmpeg 可能损坏**：本机就出现过 `libx265.215.dylib` 缺失导致 ffmpeg 崩溃。脚本会实际执行 `-version` 探测；因为默认走 lameenc，这条路径平时用不到。
- **尾音**：默认不渲染额外尾音（`--tail-seconds 0`），实际 WAV 长度仍受 MIDI 事件和渲染块影响。需要释音自然衰减时显式加 `--tail-seconds 1~2`，此时 WAV 会比乐谱时值略长。
- **扁平声部导出 MusicXML 会让长度翻倍**：所有合成声部（伴奏等）在导出前统一 `makeMeasures`；重建声部时保持原有结构风格，避免“小节 + 扁平元素”混合。
- **thesession 的 ABC 只有正文**：拍号由曲式推断、调性字段（`Edorian`、`Dmajor`）需要转成 ABC 的 `K:` 写法，
  速度按曲式补 `Q:`（如 jig 用 `Q:3/8=116`），规则见 `references/thesession-api.md`。推断不出时会在报告里给出警告。
- **修复后会再校验一次**：报告里同时给出修复前后的校验问题数；复检仍有问题时不要声称“已修好”。
- **music21 曲库首次检索较慢**：要建立索引，第一次可能要几十秒。
- **music21 曲库条目不能一律 `corpus.parse(path)`**：部分条目要用检索结果自带的 `parse()`，脚本已按此处理。

排错细节见 `references/troubleshooting.md`；scoreproof 的接口与报告字段见 `references/scoreproof.md`。

## 目录

```
audio-make/
├── SKILL.md
├── requirements.txt
├── scripts/
│   ├── .venv/             # 本地虚拟环境，由 setup_env.py 创建，Git 忽略
│   ├── msp_common.py      # 运行时自举、scoreproof 调用、音色库/编码器解析
│   ├── setup_env.py       # 一次性环境准备（建 venv + 装依赖 + 下载音色库）
│   ├── env_check.py       # 依赖自检
│   ├── fetch_score.py     # 检索与取谱
│   ├── study_score.py     # 只读查看小节、对照单旋律
│   ├── compose.py         # 二次创作
│   ├── repair_render.py   # scoreproof 修复 + 报告 + SVG
│   ├── render_audio.py    # MIDI → WAV（tinysoundfont）→ MP3（lameenc）
│   └── pipeline.py        # 一键编排（主入口）
├── assets/
│   └── soundfonts/
│       ├── basic/
│       │   └── GeneralUser-GS.sf2 # 技能默认库，setup_env.py 按需下载，不随仓库分发
│       └── advanced/              # 进阶库：FluidR3_GM_GS / TimGM6mb / SGM_V2_01 / Arachno，按需指定
├── references/
│   ├── game-music/        # 8 份按需读取的中文指南与 ATTRIBUTION.md
│   ├── compose-ops.md     # 二次创作参数完整说明
│   ├── scoreproof.md      # scoreproof 接口与报告字段
│   ├── thesession-api.md  # API 结构与 ABC 头合成规则
│   └── troubleshooting.md # 环境与常见故障
└── examples/
    └── drowsy-maggie.abc  # 可直接用于自测的示例
```

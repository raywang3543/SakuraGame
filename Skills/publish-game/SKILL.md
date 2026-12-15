---
name: publish-game
description: 将当前游戏工程作为新游戏发布到 GameService。准备发布信息和图标，构建发布、安装图标并归档。核验发布结果后清空 Tools/Agent/。
---

# 发布游戏

发布前对照[游戏品质准则](../../Books/品质准则.md)和[验收判定规则](../review-game/SKILL.md#结果判定)核对当前版本的验收报告。报告覆盖必需品质检查、总体验收通过且用户已明确确认发布后，再开始以下五步。报告缺失或不完整、版本不符或结论为「阻断」「待验证」时，先回到验收流程处理，按[发布条件](../../AGENTS.md#用户反馈复验与发布条件)重新交付结论并等待发布确认。新建工程和从归档恢复的工程遵循相同流程。

## 1. 创建发布信息并验收图标

先读取 `project/plans/manifest.json`，核对当前游戏的发布信息。

- **名字**取 `title`。
- **描述**取 `originalDescription`。
- **类型**取 `dimension`，支持 `2d` 和 `3d`。XR 游戏仍归入 `3d`，核对验收报告已覆盖[各模式的真机检查](../plan-game/references/acceptance.md#xr-真机验收)。WebXR 跨设备游玩时，在交付信息中注明可信 HTTPS 入口及已验证的设备和浏览器。
- **游戏库主背景音乐**取 `mainBgm`，有配乐时核对它与音频计划和 GameAsset 的 `assets/shared/audio/` 下的路径一致，例如 `music/theme.mp3`。无配乐时省略。构建后脚本会检查指定的文件，归档后在游戏库聚焦新卡片，确认循环播放的是所选曲目。

清单缺失或字段无效时，先补齐策划信息。Slug、游戏 ID 和图标使用用户为本次发布指定的内容，其余按下列规则准备。

- **Slug**。为本次发布拟一个唯一的 URL 路径名，以小写字母开头，只使用小写字母、数字和连字符，避开保留路径 `icons`。如遇占用，选一个新的 slug。
- **游戏 ID**。为本次发布生成 UUID，例如运行 `python3 -c 'from uuid import uuid4; print(uuid4())'`，保存生成的值供后续步骤使用。
- **图标**。用内置 ImageGen 生成与本次游戏主题相符的方形透明底图标。将同一张图导出为 `512 × 512` 的 `icon.png` 和 `icon.webp`，暂存到 `Tools/Agent/` 下的独立目录。检查两份文件的外观、尺寸和实际透明度，验收通过后保留该目录，第三步再安装到游戏发布目录。不要提前创建 `GameService/apps/<slug>/`。

确定 slug 和游戏 ID 后，在仓库根目录运行以下命令。脚本自动从清单读取上述信息并创建 `project/.build-deployment.json`。

```sh
python3 -B Skills/publish-game/scripts/prepare_release.py "$slug" --game-id "$game_id"
```

在 macOS 上，将 `source_icon` 设为方形源图路径，将 `staging_dir` 设为已创建的暂存目录，再执行：

```sh
sips -s format png -z 512 512 "$source_icon" --out "$staging_dir/icon.png"
cwebp -lossless -exact "$staging_dir/icon.png" -o "$staging_dir/icon.webp"
sips -g pixelWidth -g pixelHeight -g hasAlpha "$staging_dir/icon.png" "$staging_dir/icon.webp"
```

## 2. 构建并发布

用第一步确定的 slug 构建并部署：

```sh
python3 -B Skills/publish-game/scripts/publish_game.py "$slug"
```

脚本读取第一步创建的 `.build-deployment.json`，更新 Web 入口的标题和描述，构建 Flutter Web release，并将产物部署到 `GameService/apps/<slug>/`。在运行中的 GameService 打开 `http://localhost:9000/<slug>/` 确认游戏加载。服务未运行时，使用 `./GameService/start.sh --no-openbrowser` 启动。

## 3. 安装图标

用第一步的 slug 和暂存目录安装验收后的两份图标：

```sh
python3 -B Skills/publish-game/scripts/install_icon.py "$slug" "$staging_dir"
```

脚本将两份图标安装到 `GameService/apps/<slug>/icons/`，保留 Flutter 已有的 `Icon-*.png`。若目标文件同名，脚本会停止，先核对冲突文件。刷新游戏库，确认对应卡片加载 `/<slug>/icons/icon.webp`，并检查 `/<slug>/icons/icon.png` 可访问。归档前脚本会核对这两份文件。

## 4. 清理并归档

归档前按[资源目录约定](../implement-game/references/assets.md#资源目录约定)核对 `project/audios/`、`project/arts/` 只含最终导出结果及随附许可。中间产物统一放在 `Tools/Agent/`。确认编译依赖、许可及署名已在应用、插件或计划中保留。清理计划、交付说明中指向临时文件和 `project/review/` 的链接。

归档前检查非标准目录中的测试脚本和临时产物，仅移除确认不参与重新编译、运行或重做的文件。保留运行源码、资源、配置、依赖清单和锁文件、平台工程及重做需要的规划文件。

用第一步的同一个 slug 和游戏 ID 归档：

```sh
python3 -B Skills/publish-game/scripts/archive_game.py "$slug" --game-id "$game_id"
```

脚本对照本次 Web 包内的 GameAsset 资源键和文件内容筛选成品。音频匹配 `shared/audio/` 下的相对路径，美术兼容完整分类路径及省略前缀的旧布局。构建转换过的文件可与同键的插件副本比对。未匹配项按原相对路径移至 `Tools/Agent/<slug>-exports-<唯一标识>/`，脚本会输出实际路径。如有未匹配项，逐项核实没有遗漏成品后再执行第 5 步。

将工程移入 `Templates/product/` 前，脚本自动清理以下内容，无需手动删除。

- 工程根目录的 `review/`，包括验收报告、录音、截图、日志和测试快照。完成发布前核对后再运行归档。发布检查的临时文件放在 `Tools/Agent/`，归档完成后不要再向源码归档写入检查记录。

- 工程根目录、游戏应用和各 Dart 包下的编译产物、依赖缓存、覆盖率报告及测试目录，包括 `build/`、`.dart_tool/`、`coverage/`、`test/`、`tests/`、`integration_test/` 和 `test_driver/`。
- Android 测试目录和构建缓存、Apple 平台的 Pods、Flutter 平台临时文件及本机 IDE 生成文件。

脚本先暂存待清理的文件，再将工程移入 `Templates/product/<slug>/`，并将游戏 ID 登记到 `Templates/product/index.json`。脚本在第一步的 `.build-deployment.json` 中填入当前 UTC 时间 `publishedAt`，将记录移到 `GameService/apps/<slug>/`。归档成功后删除验收材料与构建缓存等暂存内容。归档失败时，已移出的文件和目录随工程一并恢复。

## 5. 核验发布结果并清空临时目录

归档成功后，从游戏库核对卡片、图标和适用的背景音乐，进入游戏确认可玩，核对游戏 ID 和源码归档路径。发布或核验失败时保留排查材料，解决问题后再清理。

**每次发布核验通过后都必须再次清空整个 `Tools/Agent/`，即使验收结束时已经清空过。** 结束本次临时检查进程，保留正式 GameService。确认没有其他任务或试玩实例仍在使用该目录后，从仓库根目录运行[验收收尾共用的清理脚本](../review-game/scripts/clear_agent.py)。

```sh
python3 -B Skills/review-game/scripts/clear_agent.py
```

脚本删除所有任务的临时文件、隐藏项和子目录，保留目录本身。符号链接只删除链接。若仍有占用，保留相关服务和文件，待占用结束后重试。清理后确认目录为空，后续检查不得再向其中写入文件。

交付游戏地址、游戏 ID、图标和源码归档路径，单独说明清理结果。清理失败时说明原因和剩余事项，重试清理即可，无需重新发布。

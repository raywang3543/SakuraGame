# 动态分轨配乐

在 `apidemo/` 运行 `flutter run -d web-server -t lib/adaptiveMusic/main.dart`。打开终端给出的网址，点「高速飞行」，再点「战斗高潮」。前三条分轨淡出，后三条淡入，白色播放线持续前进。点击任意波形可跳到同一位置，拖动推子可调整单轨音量。

## 从按钮到混音

1. 六个按钮共用 `main.dart` 中的 `_select(MusicState state)`。点击「高速飞行」会调用 `MusicDirector.select(MusicState.flight)`。自动演示通过 `MusicDirector.update()` 每 4 小节切换一次状态。手动选场景或拖动推子会关闭自动演示。
2. `score.dart` 中的枚举属性 `MusicState.gains` 给出六条轨道的目标增益。以高速飞行切到战斗高潮为例，目标从 `[0.86, 0.90, 0.93, 0, 0, 0]` 变为 `[0, 0, 0, 0.81, 0.84, 0.94]`。
3. [`player.dart`](player.dart) 将六个轨名注册为一个 `AdaptiveMusicCue`，通过 `loadAsset` 读取演示目录的 MP3。Web 和原生端共用 [GameAudio 母版](../../../../../../project/packages/GameAudio/README.zh-CN.md)。`playMusic` 让 SoLoud 声音组同步起播，`setStemMix` 从各轨当前音量过渡到新目标。场景切换耗时 420 毫秒，手动推子耗时 28 毫秒，静音轨仍跟随播放进度。
4. 波形通过 `musicPosition` 和 `stemGain` 刷新。点击波形调用 `seekStems` 同步跳转。切换场景无需重新播放，暂停后可从原位置继续。

原游戏的 `MusicDirector` 负责根据机动和战斗条件选择场景。演示版 `music_director.dart` 保留状态控制结构，使用按钮或定时轮播选择场景，便于重复试听同一段过渡。

## 音频来源

《越过钟楼》和《城墙之下》均为《进击的体素巨人》北钟城区的项目原创配乐。六条 MP3 原样取自仓库内 `Products/north-bell-patrol/audios/`，混音参数取自同项目的 `game/lib/music.dart`。演示直接使用本目录的音频资源。

`audio/peaks.bin` 按 city、roof、flight、threat、assault、crest 排列。每轨将解码后的 48 kHz 双声道音频等分为 1024 段，每段记录左右声道绝对峰值的最大值，按该轨峰值归一化至 0–255。波形用于定位乐句，右侧推子表示当前相对增益。

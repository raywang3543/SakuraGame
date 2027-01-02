# GameAudio

[English](README.md)

Flutter 跨平台音乐和音效播放器。一个游戏会话创建一个 `GameAudio` 实例，Flame、Flutter Scene 和 HUD 可以共享。Web、Android、iOS、macOS、Windows 和 Linux 共用 `flutter_soloud` 播放后端，由 SoLoud 解码 MP3、PCM WAV 等音频文件。

## 接入

模板使用 `resolution: workspace`。先在工程根 `pubspec.yaml` 的 `workspace` 列出应用、`packages/GameAudio` 和 `packages/GameAsset`，再在应用的 `pubspec.yaml` 中为 `game_audio` 和 `game_asset` 添加本地路径依赖。将音频文件放在 GameAsset 的 `assets/shared/audio/` 下，在 **GameAsset** 的 `flutter.assets` 登记对应文件或目录。接入 Flutter Web 时，请在应用的 `web/index.html` 的 Flutter 启动脚本前加入以下标签。相对路径随页面的 base href 解析，SoLoud 的 JS 和 WASM 资源由 Flutter 打包。

```html
<script src="assets/packages/flutter_soloud/web/init_soloud.js" defer></script>
```

```dart
import 'package:game_asset/game_asset.dart';
import 'package:game_audio/game_audio.dart';

final audio = GameAudio(
  catalog: AudioCatalog(
    music: {
      'menu': MusicCue(AssetRef(AssetCategory.audio, 'music/menu.mp3')),
      'level': MusicCue(AssetRef(AssetCategory.audio, 'music/level.mp3')),
    },
    sounds: {'jump': SoundCue(AssetRef(AssetCategory.audio, 'sfx/jump.wav'))},
  ),
);

Future<void> enterGame() async {
  await audio.initialize();
}

// 绑定到真实点击或触摸。先启用声音，再加载素材。
Future<void> onEnablePressed() async {
  await audio.enableOutput();
  await audio.preload(['level', 'jump']);
  await audio.playMusic('level');
}

Future<MusicPlayResult> onMenu() =>
    audio.playMusic('menu', crossfade: const Duration(milliseconds: 300));

Future<SoundPlayback?> onJump() => audio.playSound('jump', gain: 0.8);
```

- 音乐默认整段循环。`pauseMusic()` 保留位置，`resumeMusic()` 续播，`playMusic('level', restart: true)` 从头播放。`playSound('jump')` 返回的句柄支持 `stop()` 和 `done`。
- `setMix(audio.snapshot.mix.copyWith(music: 0.5))` 同时作用于正在播放和后续的实例。用 `changes` 更新 HUD。
- 同一音频文件按资源键共享缓存。关卡结束后可 `await audio.unload('level')`，最后一个使用者结束时释放。资源缺失或解码失败以 `AudioException` 报告，修复资源后可重试。
- 宿主通过 `WidgetsBindingObserver` 或 `AppLifecycleListener` 在进入后台时转发 `suspend()`，回前台时转发 `resume()`。若快照显示 `needsGesture`，在下一次点击中调用 `enableOutput()`。等待点击期间多次切换前后台，仍会保留原曲的续播请求。主动调用 `pauseMusic()` 或 `stopMusic()` 会取消该请求。退出会话时取消订阅并等待 `dispose()`。
- `maxVoices` 默认 16，只限制音效。达到上限时按优先级、再按开始顺序替换，优先级过低返回 `null`。

## 动态分轨配乐

在 `AudioCatalog.adaptiveMusic` 中为整组分轨注册一个 ID。各轨应从同一拍开始，采样率一致，解码后的时长相等。保留静音段，让所有轨道从头到尾对齐。游戏自行决定何时切换、各轨目标音量和过渡时间。

```dart
final score = AdaptiveMusicCue({
  'theme': AssetRef(AssetCategory.audio, 'music/theme.mp3'),
  'drums': AssetRef(AssetCategory.audio, 'music/drums.mp3'),
});
final session = GameAudio(
  catalog: AudioCatalog(adaptiveMusic: {'stage': score}),
);

Future<void> onStartPressed() async {
  await session.initialize();
  await session.enableOutput();
  await session.playMusic('stage', stemGains: {'theme': 0.8});
}

void onCombatChanged(bool active) {
  session.setStemMix({'theme': 0.8, 'drums': active ? 0.7 : 0.0});
}
```

每次传入完整的目标混音，省略的轨道会淡出并继续同步播放。相对增益范围为 0–1.25，默认过渡 420 毫秒。用 `musicPosition` 读取进度，`stemGain('drums')` 读取当前相对增益，`seekStems(position)` 同步跳转。暂停、续播、预加载和释放都作用于整组。参见[六轨示例](../../../style/catalog/briefs/apidemo/lib/adaptiveMusic/README.md)。

播放 API 见 [GameAudio 说明](../../../../Books/packages/GameAudio.md)。

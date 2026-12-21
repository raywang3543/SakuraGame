# GameAudio

[简体中文](README.zh-CN.md)

Cross-platform music and sound effects for Flutter. Create one `GameAudio` per game session and share it across Flame, Flutter Scene and the HUD. Web, Android, iOS, macOS, Windows and Linux use the `flutter_soloud` backend. SoLoud decodes MP3, PCM WAV and other audio files.

## Integration

The template uses `resolution: workspace`. In the root `pubspec.yaml`, set `workspace` to include the app, `packages/GameAudio` and `packages/GameAsset`. In the app's `pubspec.yaml`, add local path dependencies on `game_audio` and `game_asset`. Put audio in GameAsset's `assets/shared/audio/` and register files or directories under `flutter.assets` in **GameAsset**. The template web entry point includes the SoLoud loader. In other Flutter web apps, add this tag to `web/index.html` before Flutter's startup script. Relative paths resolve against the page's base href. Flutter bundles the SoLoud JS and WASM assets.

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

// Bind this to a real click or touch. Enable audio before loading assets.
Future<void> onEnablePressed() async {
  await audio.enableOutput();
  await audio.preload(['level', 'jump']);
  await audio.playMusic('level');
}

Future<MusicPlayResult> onMenu() =>
    audio.playMusic('menu', crossfade: const Duration(milliseconds: 300));

Future<SoundPlayback?> onJump() => audio.playSound('jump', gain: 0.8);
```

- Music loops in full by default. `pauseMusic()` keeps the current position, `resumeMusic()` continues playback and `playMusic('level', restart: true)` restarts the track. The handle returned by `playSound('jump')` supports `stop()` and `done`.
- `setMix(audio.snapshot.mix.copyWith(music: 0.5))` changes both active and future playback. Use `changes` to update the HUD.
- Cache audio files by asset key. At level end call `await audio.unload('level')` to release the file when its last user finishes. Missing files and decode failures raise `AudioException`. Retry after fixing the asset.
- Use `WidgetsBindingObserver` or `AppLifecycleListener` to forward `suspend()` when backgrounded and `resume()` when returning. If the snapshot reports `needsGesture`, call `enableOutput()` on the next click. Repeated background and foreground transitions preserve the pending music resume request. Explicit `pauseMusic()` or `stopMusic()` cancels it. Unsubscribe and await `dispose()` when ending a session.
- `maxVoices` defaults to 16 and limits effects only. At capacity, replace by priority then start time. Insufficient priority returns `null`.

See the [GameAudio guide](../../../../Books/packages/GameAudio.md) for the playback API.

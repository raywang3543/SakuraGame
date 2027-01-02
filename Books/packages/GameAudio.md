# GameAudio music and sound effects plugin

GameAudio manages background music, short effects, mix settings and cached sources for a game session. The `game_audio` package depends on Flutter, GameAsset and `flutter_soloud`. Flame, Flutter Scene and Flutter HUD can share a session.

The template uses `resolution: workspace`. In `project/pubspec.yaml`, set `workspace` to include `game`, `packages/GameAudio` and `packages/GameAsset`. Then go to `project/game/` and run `flutter pub get`.

## Features

### Playback and mixing

- **Background music.** Manage one logical cue, either a single recording or a group of synchronized stems. Catalog entries loop by default. Pause while retaining position, resume, stop or restart. A new track becomes current only after a successful switch. Use `crossfade` to fade the old track out as the new one fades in. Rapid switches first clean up the previous outgoing track.
- **Short effects.** Overlap instances of one source with independent handles. The default limit is 16 effects, separate from music. At capacity, once the new source loads, compare its priority with the current minimum. If eligible, replace the oldest effect at that priority. Otherwise return `null`.
- **Volume.** Master, music and effects each have volume and mute controls. Effective volume combines master and category levels, cue gain and any per-play gain or fade factor. Mix changes affect active and future playback. Muting preserves levels. Apps can persist settings.

### Adaptive music

Export at least two stems with the same start, sample rate and full loop length, including silent passages. GameAudio checks that decoded durations are equal and positive. The game chooses the stem names, presets, transition timing and rules for changing states. Use a single catalog ID for the whole score.

```dart
final audio = GameAudio(
  catalog: AudioCatalog(
    adaptiveMusic: {
      'level': AdaptiveMusicCue({
        'theme': AssetRef(AssetCategory.audio, 'music/theme.mp3'),
        'drums': AssetRef(AssetCategory.audio, 'music/drums.mp3'),
      }),
    },
  ),
);

Future<void> enterLevel() async {
  // Call after initialize() and gesture-driven enableOutput().
  await audio.playMusic('level', stemGains: {'theme': 0.8});
}

void onCombatChanged(bool inCombat) {
  audio.setStemMix({'theme': 0.8, 'drums': inCombat ? 0.7 : 0.0});
}
```

- Wait for playback to start before sending presets. Call `setStemMix` when the desired mix changes. Each call replaces the full set of targets. Omitted stems fade to zero and continue advancing. Relative levels must be finite in 0–1.25. Leave headroom when layering several loud stems. The cue, music and master gains still apply.
- The backend starts all paused voices together in a SoLoud voice group. Changing the mix preserves the playhead. A new transition starts from the current levels even during a fade. Use `Duration.zero` for an immediate change. Use `playMusic` with `crossfade` to switch to a different recording or score.
- Pause and suspension retain a common offset. Resume starts all stems at that offset with the latest target levels. While paused, seeking and changing the mix update the next resume. Poll `musicPosition` and `stemGain` for meters. The snapshot identifies the whole score.
- `preload` and `unload` apply to all stems in the cue. If decoding or group startup fails, the previous music keeps playing. A voice failure during playback stops the group and sets `MusicState.failed`. Retry with `playMusic`.
- The [six-stem demo](../../Templates/style/catalog/briefs/apidemo/lib/adaptiveMusic/README.md) supplies its own asset loader for files bundled with the gallery. Games normally use the default GameAsset bundle keys.

### Source formats and caching

SoLoud directly decodes MP3, PCM WAV and other audio files in GameAsset. For new music, use [audio-make](../../Skills/audio-make/SKILL.md) by default to score gameplay and scenes, then register the exported MP3 in GameAsset. `MusicCue.loop` controls full-track looping. When migrating projects, replace legacy `.json` scores with MP3 or WAV, register the new files in GameAsset and play by catalog ID.

Use string IDs from `AudioCatalog` to play, preload or unload sources. The cache shares underlying asset keys, loading a file only once across IDs. Failed entries can retry. `unload()` marks an asset for release when its last user finishes. [Playback control](../../Templates/project/packages/GameAudio/lib/src/game_audio.dart) · [Cache implementation](../../Templates/project/packages/GameAudio/lib/src/audio_source_cache.dart)

### Enable audio and manage sessions

Call `initialize()` before `enableOutput()`. On the web invoke the latter from a real click or touch callback so the backend starts the device and verifies that the audio clock advances. Playback requests fail before output is ready or while suspended. Suspension stops effects and pauses music. Resume can continue previously playing tracks. If another gesture is required, repeated suspend and resume cycles preserve the pending request. Music continues from the paused position after a successful tap to enable output. Explicit pause or stop cancels automatic resumption. Await asynchronous disposal at exit. [SoLoud backend](../../Templates/project/packages/GameAudio/lib/src/backend/soloud_backend.dart)

## Public API

Import `package:game_audio/game_audio.dart`. For asset declarations, also import `AssetRef` and `AssetCategory` from `package:game_asset/game_asset.dart`. [Public entry point](../../Templates/project/packages/GameAudio/lib/game_audio.dart)

### Assets and mix models

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `MusicCue` | `MusicCue(AssetRef asset, {bool loop = true, double gain = 1})`, `asset`, `loop`, `gain` | Declare music and looping behavior. |
| `AdaptiveMusicCue` | `AdaptiveMusicCue(Map<String, AssetRef> stems, {double gain = 1})` | Declare a looping group with named stems and a common gain in 0–1. |
| `SoundCue` | `SoundCue(AssetRef asset, {double gain = 1, int priority = 50})`, `asset`, `gain`, `priority` | Declare a short effect. Priority ranges from 0 to 100. Volume and gain must be finite and between 0 and 1. |
| `AudioCatalog` | `AudioCatalog({Map<String, MusicCue> music = const {}, Map<String, AdaptiveMusicCue> adaptiveMusic = const {}, Map<String, SoundCue> sounds = const {}})`, `music`, `adaptiveMusic`, `sounds` | Build a read-only catalog. IDs must be nonempty, unique across all groups and free of surrounding whitespace. |
| `AudioCatalog` | `musicFor(String id)`, `soundFor(String id)`, `assetFor(String id)`, `assetsFor(String id)` | Use `musicFor` for single tracks, `assetFor` for single assets and `assetsFor` for any ID including stem groups. Unknown IDs throw `ArgumentError`. |
| `AudioMix` | `const AudioMix({master = 1, music = 1, sfx = 1, masterMuted = false, musicMuted = false, sfxMuted = false})`, corresponding properties, `copyWith(...)` | Immutable mix settings. Change individual channels while copying. |
| `AudioMix` | `validate()`, `musicLevel`, `soundLevel` | Validate all three levels as finite values in 0–1 and read music or effects factors after master volume and muting. |

### Sessions and playback

| Member | Purpose |
| --- | --- |
| `GameAudio({required AudioCatalog catalog, int maxVoices = 16, AudioMix initialMix = const AudioMix(), Future<ByteData> Function(AssetRef)? loadAsset})`, `catalog`, `maxVoices` | Create a session with a positive integer effect limit. |
| `Future<void> initialize()`, `Future<void> enableOutput()` | Initialize and enable audio. Concurrent initializations coalesce. Retry failed initialization. Successful activation permits playback and preloading. |
| `Future<void> preload(Iterable<String> ids)`, `Future<void> unload(String id)` | Preload or request cache release by catalog ID. |
| `Future<MusicPlayResult> playMusic(String id, {Duration crossfade = Duration.zero, bool restart = false, Map<String, double>? stemGains, Duration offset = Duration.zero})` | Supply `stemGains` for adaptive cues only. Durations must be nonnegative. Playing the same ID retains its position, pause state and mix unless `restart` is true. |
| `void setStemMix(Map<String, double> gains, {Duration fade = const Duration(milliseconds: 420)})` | Set all targets on a playing or paused adaptive cue. Unknown names and negative durations throw `ArgumentError`. |
| `Duration musicPosition`, `double stemGain(String stem)`, `void seekStems(Duration position)` | Read the music playhead, read a relative stem level or seek the entire group. Stem operations require an active adaptive cue. |
| `Future<void> pauseMusic()`, `resumeMusic()`, `stopMusic()` | Pause in place, resume or clear the track. |
| `Future<SoundPlayback?> playSound(String id, {double gain = 1, int? priority})`, `Future<void> stopAllSounds()` | Play one effect or stop all effects. Per-play `gain` multiplies catalog gain. `priority` can override the default. |
| `Future<void> setMix(AudioMix mix)`, `AudioSnapshot snapshot`, `Stream<AudioSnapshot> changes` | Apply mix settings, read the current snapshot or subscribe to changes. |
| `Future<void> suspend()`, `resume()`, `dispose()` | Handle foreground, background and shutdown. Disposal cancels pending commands, ends effects, releases sources and closes the state stream. Subsequent calls return the same Future. |
| `SoundPlayback.cueId`, `Future<SoundEndReason> done`, `Future<void> stop()` | Stop an individual effect via its handle. `done` completes once when playback ends. |

### States and errors

| Type | Members and meaning |
| --- | --- |
| `AudioSnapshot` | `const AudioSnapshot(mix, output, isSuspended, musicId, musicState)` and corresponding read-only fields. With no current track, `musicId` is `null`. |
| `AudioOutputState` | `uninitialized`, `initializing`, `needsGesture`, `ready`, `disposed`. Output state is independent of `isSuspended`. |
| `MusicState` | `idle`, `playing`, `paused`, `failed`. |
| `MusicPlayResult` | `started` starts playback, `unchanged` keeps the current track and `superseded` indicates a later operation replaced the request. |
| `SoundEndReason` | `completed` ends naturally, `stopped` stops explicitly, `replaced` yields to a new effect and `interrupted` indicates suspension. Other outcomes include `disposed` and `failed`. |
| `AudioException`, `AudioErrorCode` | `const AudioException(code, {cueId, cause})` and corresponding fields. Codes include `initializationFailed`, `needsGesture`, `suspended`, `assetLoadFailed`, `playbackFailed` and `cancelled`. Incorrect call order or arguments can cause `StateError` or `ArgumentError`. |

## Integration example

Add local GameAudio and GameAsset dependencies to the generated project. Put finished audio in `project/packages/GameAsset/assets/shared/audio/` and declare files or directories in GameAsset's `flutter.assets`. For Flutter web, edit `web/index.html` to load SoLoud's `assets/packages/flutter_soloud/web/init_soloud.js` before the Flutter startup script. [Package integration guide](../../Templates/project/packages/GameAudio/README.md)

```dart
import 'package:game_asset/game_asset.dart';
import 'package:game_audio/game_audio.dart';

final audio = GameAudio(
  catalog: AudioCatalog(
    music: {'menu': MusicCue(AssetRef(AssetCategory.audio, 'music/menu.mp3'))},
    sounds: {'jump': SoundCue(AssetRef(AssetCategory.audio, 'sfx/jump.wav'))},
  ),
);

Future<void> setupAudio() => audio.initialize();

Future<void> onEnableAudioPressed() async {
  await audio.enableOutput();
  await audio.preload(['jump']);
  await audio.playMusic('menu');
}

Future<SoundPlayback?> onJump() => audio.playSound('jump');
```

## Directory structure

```text
Templates/project/packages/GameAudio/
├── README.md
├── analysis_options.yaml
├── lib/
│   ├── game_audio.dart
│   └── src/
│       ├── audio_catalog.dart
│       ├── audio_source_cache.dart
│       ├── audio_state.dart
│       ├── backend/
│       │   ├── backend.dart
│       │   └── soloud_backend.dart
│       └── game_audio.dart
├── pubspec.yaml
└── test/adaptive_music_test.dart
```

# GameAudio music and sound effects plugin

GameAudio manages background music, short effects, mix settings and cached sources for a game session. The `game_audio` package depends on Flutter, GameAsset and `flutter_soloud`. Flame, Flutter Scene and Flutter HUD can share a session.

The template uses `resolution: workspace`. In `project/pubspec.yaml`, set `workspace` to include `game`, `packages/GameAudio` and `packages/GameAsset`. Then go to `project/game/` and run `flutter pub get`.

## Features

### Playback and mixing

- **Background music.** Manage one logical track. Catalog entries loop by default. Pause while retaining position, resume, stop or restart. A new track becomes current only after a successful switch. Use `crossfade` to fade the old track out as the new one fades in. Rapid switches first clean up the previous outgoing track.
- **Short effects.** Overlap instances of one source with independent handles. The default limit is 16 effects, separate from music. At capacity, once the new source loads, compare its priority with the current minimum. If eligible, replace the oldest effect at that priority. Otherwise return `null`.
- **Volume.** Master, music and effects each have volume and mute controls. Effective volume combines master and category levels, cue gain and any per-play gain or fade factor. Mix changes affect active and future playback. Muting preserves levels. Apps can persist settings.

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
| `SoundCue` | `SoundCue(AssetRef asset, {double gain = 1, int priority = 50})`, `asset`, `gain`, `priority` | Declare a short effect. Priority ranges from 0 to 100. Volume and gain must be finite and between 0 and 1. |
| `AudioCatalog` | `AudioCatalog({Map<String, MusicCue> music = const {}, Map<String, SoundCue> sounds = const {}})`, `music`, `sounds` | Build a read-only catalog. IDs must be nonempty, unique across both groups and free of surrounding whitespace. |
| `AudioCatalog` | `musicFor(String id)`, `soundFor(String id)`, `assetFor(String id)` | Look up a declaration or asset by ID. Unknown IDs throw `ArgumentError`. |
| `AudioMix` | `const AudioMix({master = 1, music = 1, sfx = 1, masterMuted = false, musicMuted = false, sfxMuted = false})`, corresponding properties, `copyWith(...)` | Immutable mix settings. Change individual channels while copying. |
| `AudioMix` | `validate()`, `musicLevel`, `soundLevel` | Validate all three levels as finite values in 0–1 and read music or effects factors after master volume and muting. |

### Sessions and playback

| Member | Purpose |
| --- | --- |
| `GameAudio({required AudioCatalog catalog, int maxVoices = 16, AudioMix initialMix = const AudioMix()})`, `catalog`, `maxVoices` | Create a session with a positive integer effect limit. |
| `Future<void> initialize()`, `Future<void> enableOutput()` | Initialize and enable audio. Concurrent initializations coalesce. Retry failed initialization. Successful activation permits playback and preloading. |
| `Future<void> preload(Iterable<String> ids)`, `Future<void> unload(String id)` | Preload or request cache release by catalog ID. |
| `Future<MusicPlayResult> playMusic(String id, {Duration crossfade = Duration.zero, bool restart = false})` | Start, switch or replay music. Fade durations must be nonnegative. The same track retains position and pause state by default. |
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
└── pubspec.yaml
```

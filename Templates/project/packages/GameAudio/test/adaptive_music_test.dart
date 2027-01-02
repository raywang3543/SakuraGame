import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:game_asset/game_asset.dart';
import 'package:game_audio/game_audio.dart';
import 'package:game_audio/src/backend/backend.dart';

AssetRef asset(String name) => AssetRef(AssetCategory.audio, '$name.mp3');

void main() {
  late _Backend backend;
  late GameAudio audio;
  final score = AdaptiveMusicCue({
    'base': asset('base'),
    'drums': asset('drums'),
  }, gain: .8);
  const calm = {'base': 1.0};
  const intense = {'drums': 1.25};
  Future<MusicPlayResult> play() => audio.playMusic('score', stemGains: calm);

  setUp(() async {
    backend = _Backend();
    audio = GameAudio.withBackend(
      backend,
      catalog: AudioCatalog(
        music: {'menu': MusicCue(asset('menu'))},
        adaptiveMusic: {'score': score},
        sounds: {'hit': SoundCue(asset('hit'))},
      ),
    );
    await audio.initialize();
    await audio.enableOutput();
  });
  tearDown(() => audio.dispose());

  test(
    'invalid catalog and presets are rejected before playback changes',
    () async {
      expect(() => AdaptiveMusicCue({'solo': asset('a')}), throwsArgumentError);
      expect(
        () => AudioCatalog(
          music: {'x': MusicCue(asset('a'))},
          adaptiveMusic: {'x': score},
        ),
        throwsArgumentError,
      );
      await expectLater(audio.playMusic('score'), throwsArgumentError);
      await expectLater(
        audio.playMusic('menu', stemGains: calm),
        throwsArgumentError,
      );
      await play();
      for (final gain in [-.1, double.nan, double.infinity, 1.26]) {
        expect(() => audio.setStemMix({'base': gain}), throwsArgumentError);
      }
      expect(() => audio.setStemMix({'missing': 1}), throwsArgumentError);
      expect(
        () => audio.setStemMix(intense, fade: const Duration(seconds: -1)),
        throwsArgumentError,
      );
      expect(audio.stemGain('base'), 1);
    },
  );

  test(
    'one synchronized start after the last decode, no restart on remix',
    () async {
      final pending = backend.pending = Completer<Object>();
      final start = play();
      await Future<void>.delayed(Duration.zero);
      expect(backend.groups, isEmpty);
      pending.complete(_Buffer());
      await start;
      final voices = backend.groups.single;
      expect(voices.map((v) => v.fade), [1, 0]);
      voices.first.position = 12.5;
      audio.setStemMix(intense);
      expect(voices.map((v) => v.fade), [0, 1.25]);
      expect(voices.last.duration, const Duration(milliseconds: 420));
      audio.setStemMix(calm, fade: Duration.zero);
      expect(voices.last.duration, Duration.zero);
      expect(await play(), MusicPlayResult.unchanged);
      expect(backend.groups, hasLength(1));
      expect(audio.musicPosition.inMilliseconds, 12500);
      expect(voices.every((v) => !v.stopped), isTrue);
    },
  );

  test('mix, seek, suspend and pause operate on the entire score', () async {
    await play();
    final group = backend.groups.single;
    await audio.setMix(const AudioMix(musicMuted: true));
    expect(group.map((v) => v.gain), [0, 0]);
    await audio.setMix(const AudioMix(master: .5, music: .5));
    expect(group.map((v) => v.gain), [.2, .2]);
    audio.seekStems(const Duration(seconds: 6));
    expect(group.map((v) => v.position), [6, 6]);
    await audio.suspend();
    expect(group.every((v) => v.stopped), isTrue);
    expect(audio.musicPosition.inSeconds, 6);
    audio.setStemMix(intense);
    await audio.resume();
    expect(backend.groups.last.map((v) => v.position), [6, 6]);
    expect(backend.groups.last.map((v) => v.fade), [0, 1.25]);
    await audio.pauseMusic();
    audio.seekStems(const Duration(seconds: 2));
    await audio.resumeMusic();
    expect(backend.groups.last.map((v) => v.position), [2, 2]);
    group.first.failed();
    expect(audio.snapshot.musicState, MusicState.playing);
    backend.groups.last.first.failed();
    expect(audio.snapshot.musicState, MusicState.failed);
    expect(backend.groups.last.every((v) => v.stopped), isTrue);
  });

  test('preload, unload and disposal account for every stem', () async {
    await audio.preload(['score']);
    await play();
    expect(backend.buffers, hasLength(2));
    await audio.unload('score');
    expect(backend.buffers.every((b) => !b.released), isTrue);
    await audio.dispose();
    expect(backend.buffers.every((b) => b.released), isTrue);
    expect(backend.groups.single.every((v) => v.stopped), isTrue);
  });

  test('failed or superseded group leaves no partial playback', () async {
    await audio.playMusic('menu');
    final pending = backend.pending = Completer<Object>();
    final cancelled = play();
    await audio.playMusic('menu');
    expect(await cancelled, MusicPlayResult.superseded);
    final failure = expectLater(play(), throwsA(isA<AudioException>()));
    pending.completeError(StateError('decode'));
    await failure;
    expect(audio.snapshot.musicId, 'menu');
    expect(backend.groups, isEmpty);
    backend.pending = null;
    expect(await play(), MusicPlayResult.started);
    expect(backend.singles.single.stopped, isTrue);
  });

  testWidgets('crossfade retires every stem and leaves effects alone', (
    tester,
  ) async {
    await play();
    await audio.playSound('hit');
    final group = backend.groups.single;
    await audio.playMusic('menu', crossfade: const Duration(milliseconds: 300));
    expect(group.map((v) => v.fade), [0, 0]);
    expect(group.every((v) => !v.stopped), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(group.every((v) => v.stopped), isTrue);
    await audio.stopMusic();
    expect(backend.singles.first.stopped, isFalse);
    expect(backend.singles.last.stopped, isTrue);
  });
}

class _Buffer implements ReleasableAudioBuffer {
  bool released = false;
  @override
  void release() => released = true;
}

class _Voice implements AudioVoice {
  _Voice(this.position, this.gain, this.fade, this.failed);
  @override
  double position;
  double gain;
  @override
  double fade;
  final void Function() failed;
  bool stopped = false;
  Duration? duration;
  @override
  void ramp(double target, Duration duration) {
    this.duration = duration;
    fade = target;
  }

  @override
  void setGain(double gain) => this.gain = gain;
  @override
  void stop() => stopped = true;
}

class _Backend implements AudioBackend {
  final groups = <List<_Voice>>[];
  final singles = <_Voice>[];
  final buffers = <_Buffer>[];
  Completer<Object>? pending;
  @override
  bool get running => true;
  @override
  Future<void> initialize() async {}
  @override
  Future<void> enable() async {}
  @override
  Future<void> close() async {}
  @override
  Future<Object> load(AssetRef asset) async {
    if (asset.relativePath == 'drums.mp3' && pending != null) {
      return pending!.future;
    }
    final buffer = _Buffer();
    buffers.add(buffer);
    return buffer;
  }

  @override
  AudioVoice start(
    Object buffer, {
    required bool loop,
    required double offset,
    required double gain,
    required double fade,
    required void Function() ended,
    required void Function() failed,
  }) {
    final voice = _Voice(offset, gain, fade, failed);
    singles.add(voice);
    return voice;
  }

  @override
  List<AudioVoice> startGroup(
    List<Object> buffers, {
    required double offset,
    required double gain,
    required List<double> levels,
    required void Function() failed,
  }) {
    final group = [
      for (var i = 0; i < buffers.length; i++)
        _Voice(offset, gain, levels[i], failed),
    ];
    groups.add(group);
    return group;
  }

  @override
  void seekGroup(List<AudioVoice> voices, double offset) {
    for (final v in voices.cast<_Voice>()) {
      v.position = offset;
    }
  }
}

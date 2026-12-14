import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'trail.dart';

// Synthesize the forest in mono layers, then pan the brook relative to
// the listener. The melody uses the D pentatonic phrases in the reference.
Uint8List _wave(double seconds, double Function(double) sample) {
  const rate = 22050;
  final n = (seconds * rate).round(), pcm = ByteData(44 + 2 * n);
  final bytes = pcm.buffer.asUint8List();
  void word(int i, int v) => pcm.setUint32(i, v, Endian.little);
  void half(int i, int v) => pcm.setUint16(i, v, Endian.little);
  bytes.setAll(0, 'RIFF'.codeUnits);
  word(4, bytes.length - 8);
  bytes.setAll(8, 'WAVEfmt '.codeUnits);
  word(16, 16);
  half(20, 1);
  half(22, 1);
  word(24, rate);
  word(28, rate * 2);
  half(32, 2);
  half(34, 16);
  bytes.setAll(36, 'data'.codeUnits);
  word(40, n * 2);
  for (int i = 0; i < n; i++) {
    final gain = min(1.0, min(i, n - i) / 110);
    pcm.setInt16(
      44 + i * 2,
      (sample(i / rate) * gain * 32000).round().clamp(-32768, 32767),
      Endian.little,
    );
  }
  return bytes;
}

Map<String, Uint8List> _layers(int seed) {
  final random = Random(seed);
  double noise() => random.nextDouble() * 2 - 1;
  double bass = 0, mid = 0;
  final tracks = <String, Uint8List>{};
  tracks['brook'] = _wave(5, (t) {
    mid += .35 * (noise() - mid);
    bass += .053 * (mid - bass);
    return (mid - bass) *
            (.64 + .12 * sin(t * tau * .6) + .04 * sin(t * tau * 4.8)) +
        .21 * bass;
  });
  tracks['rain'] = _wave(4, (t) {
    mid += .64 * (noise() - mid);
    return .33 * mid + .07 * noise();
  });
  tracks['step'] = _wave(.3, (t) {
    bass += .09 * (noise() - bass);
    return (bass * 2 + .24 * noise() + .21 * sin(557 * t)) * exp(-22 * t);
  });
  tracks['bird'] = _wave(.91, (t) {
    final f = t % .265;
    return .32 *
        sin(tau * (f * 2170 + sin(f * 26) * 18)) *
        sin(pi * f / .265) *
        exp(-t * 1.35);
  });
  tracks['drop'] = _wave(
    .37,
    (t) => .47 * sin(tau * (t * 577 + 29 * exp(-14 * t))) * exp(-16 * t),
  );
  for (final key in [45, 47, 50, 52, 54, 57, 59, 62, 64, 66, 69, 71, 74]) {
    final hz = 440 * pow(2, (key - 69) / 12);
    tracks['n$key'] = _wave(4.8, (t) {
      final phase = t * tau * hz + .076 * sin(t * 29);
      return (.45 * sin(phase) +
              .12 * sin(phase * 2.003) +
              .073 * sin(phase * 3.001)) *
          smooth(0, key < 57 ? .49 : .025, t) *
          exp(-t * (key < 57 ? .61 : 1.14));
    });
  }
  return tracks;
}

class Soundscape {
  final engine = SoLoud.instance;
  final clips = <String, AudioSource>{};
  SoundHandle? brook, rain;
  bool _started = false, _disposed = false, _ready = false, muted = false;
  double _stride = 0, _next = 0, _birds = 4, _drip = 1, _mix = 0;
  int _note = 0;
  static const lines = [
    [(0, 50), (.5, 69), (2, 66), (4.5, 64), (6, 62), (10.5, 57), (12, 62)],
    [(0, 47), (1, 62), (4, 64), (5, 66), (8, 69), (12, 66)],
    [(0, 45), (.5, 64), (2.5, 69), (4, 71), (5.5, 69), (9, 64), (10.5, 62)],
    [(0, 50), (1, 66), (3.5, 64), (5, 62), (8.5, 57), (12, 62)],
    [(0, 47), (1, 59), (2.5, 62), (4, 66), (8, 69), (9.5, 71), (11, 74)],
    [(0, 52), (.5, 71), (4.5, 69), (6, 66), (8, 64), (12, 59)],
    [(0, 45), (1.5, 57), (3, 64), (5.5, 69), (9, 66), (10, 64), (12, 62)],
    [(0, 50), (.5, 66), (2, 64), (5, 62), (10.5, 57), (12, 50)],
  ];
  int _line = 0;
  Future<void> start() async {
    if (_started || _disposed) return;
    _started = true;
    try {
      final data = await compute(_layers, 1901);
      if (_disposed) return;
      await engine.init(bufferSize: 512);
      for (final entry in data.entries) {
        if (_disposed) break;
        clips[entry.key] = await engine.loadMem(
          'qingcheng_${entry.key}.wav',
          entry.value,
        );
      }
      if (_disposed) {
        engine.deinit();
        return;
      }
      engine.setGlobalVolume(muted ? 0 : 1);
      brook = engine.play(clips['brook']!, volume: 0, looping: true);
      rain = engine.play(clips['rain']!, volume: 0, looping: true);
      _ready = true;
    } catch (error) {
      debugPrint('Qingcheng audio unavailable: $error');
      if (engine.isInitialized) engine.deinit();
    }
  }

  void mute() {
    muted = !muted;
    if (_ready) engine.setGlobalVolume(muted ? 0 : 1);
  }

  void update(Walk w) {
    if (!_ready) return;
    final t = w.time;
    if (t < _mix - .2 || w.stride < _stride) {
      _next = _birds = _drip = _mix = 0;
      _stride = 0;
    }
    if (t >= _mix) {
      _mix = t + .08;
      final p = Trail(w.station);
      final side = p.creek - w.lateral;
      engine.setPan(brook!, (side * .12 * cos(w.yaw)).clamp(-.84, .84));
      final fall = Trail(w.station + 2).water - p.water;
      engine.setVolume(
        brook!,
        muted ? 0 : (.082 + .035 * fall + .09 / (1 + side.abs() * .44)),
      );
      engine.setVolume(rain!, muted ? 0 : .14 * w.climate.w);
    }
    if (muted) return;
    if (w.stride - _stride > .74) {
      engine.play(clips['step']!, volume: .14);
      _stride = w.stride;
    }
    if (t >= _birds) {
      engine.play(
        clips['bird']!,
        volume: .064 * (1 - w.climate.w * .9),
        pan: sin(t),
      );
      _birds = t + 10 + 4 * sin(t);
    }
    if (t >= _drip) {
      engine.play(clips['drop']!, volume: .095 * w.climate.z, pan: cos(t));
      _drip = t + 2.7 + sin(5 * t);
    }
    if (t >= _next) {
      final phrase = lines[_line];
      final (beat, key) = phrase[_note++];
      engine.play(clips['n$key']!, volume: .10, pan: .23 * sin(t));
      final nextBeat = _note == phrase.length ? 16 : phrase[_note].$1;
      _next = t + (nextBeat - beat) * 1.5;
      if (_note == phrase.length) {
        _line = (_line + 1) % lines.length;
        _note = 0;
      }
    }
  }

  void dispose() {
    _disposed = true;
    if (_ready) engine.deinit();
  }
}

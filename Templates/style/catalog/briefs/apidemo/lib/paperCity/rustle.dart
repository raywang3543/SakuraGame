import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

/// Synthesize dry paper friction and a shorter, lower snap at the creases.
/// No device is opened until the reader enables sound.
class Rustle {
  final _audio = SoLoud.instance;
  final _clock = Stopwatch()..start();
  late AudioSource _paper, _snap;
  SoundHandle? _voice;
  Timer? _fade;
  int _last = 0, _tap = -600;
  bool _ready = false, _disposed = false;

  bool get enabled => _voice != null;

  Future<void> toggle() async {
    if (enabled) {
      _fade?.cancel();
      final handle = _voice!;
      _voice = null;
      await _audio.stop(handle);
      return;
    }
    if (!_ready) {
      await _audio.init(bufferSize: 512);
      try {
        if (_disposed) return;
        _paper = await _audio.loadMem('paper.wav', _noise(false));
        if (_disposed) return;
        _snap = await _audio.loadMem('snap.wav', _noise(true));
        _ready = true;
      } finally {
        if (!_ready || _disposed) _audio.deinit();
      }
    }
    if (!_disposed) _voice = _audio.play(_paper, looping: true, volume: 0);
  }

  void move(double before, double after) {
    final voice = _voice;
    if (voice == null || before == after) return;
    final now = _clock.elapsedMilliseconds;
    final speed = ((after - before).abs() * 1000 / (now - _last).clamp(10, 90))
        .clamp(.0, 1.4);
    _last = now;
    _audio.setRelativePlaySpeed(voice, .68 + .91 * speed);
    _audio.fadeVolume(voice, .29 * speed, const Duration(milliseconds: 16));
    _fade?.cancel();
    _fade = Timer(const Duration(milliseconds: 45), () {
      _audio.fadeVolume(voice, 0, const Duration(milliseconds: 86));
    });
    final seated = after > before
        ? const [.60, .855, .985].any((p) => before < p && p <= after)
        : const [.31, .012].any((p) => after <= p && p < before);
    if (seated && now - _tap > 590) {
      _tap = now;
      _audio.play(_snap, volume: .35);
    }
  }

  void dispose() {
    _disposed = true;
    _fade?.cancel();
    if (_ready) _audio.deinit();
  }
}

// Mono 16-bit PCM. Two leaky integrators form the paper's noise band.
Uint8List _noise(bool tap) {
  const rate = 22050;
  final n = tap ? 2205 : 41895;
  final pcm = ByteData(44 + n * 2);
  void word(int i, int v) => pcm.setUint32(i, v, Endian.little);
  void half(int i, int v) => pcm.setInt16(i, v, Endian.little);
  final bytes = pcm.buffer.asUint8List();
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
  final rng = math.Random(71);
  double slow = 0, fast = 0;
  for (int i = 0; i < n; i++) {
    final white = rng.nextDouble() * 2 - 1;
    fast += (white - fast) * (tap ? .14 : .48);
    slow += (fast - slow) * (tap ? .057 : .24);
    final envelope = tap
        ? math.min(1, i / 90) * math.exp(-7 * i / n) * 3
        : math.min(1, math.min(i, n - i) / 120);
    half(
      44 + i * 2,
      ((fast - slow) * envelope * 32000).round().clamp(-32768, 32767),
    );
  }
  return bytes;
}

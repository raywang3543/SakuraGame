import 'dart:js_interop' show Float32ListToJSFloat32Array, JSPromiseToFuture;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'score.dart';

/// The browser only plays the PCM rendered by score.dart. No audio files,
/// script tags, DOM views, or external player are required.
class Output {
  web.AudioContext? _context;
  late web.GainNode _master;
  final _gains = <web.GainNode>[];
  final _clips = <web.AudioBuffer>[];
  Future<void> open(List<Float32List> data) async {
    final ctx = web.AudioContext();
    _context = ctx;
    _master = ctx.createGain();
    _master.connect(ctx.destination);
    final ready = ctx.resume().toDart;
    for (final pcm in data) {
      final buffer = ctx.createBuffer(1, pcm.length, rate.toDouble());
      buffer.copyToChannel(pcm.toJS, 0);
      _clips.add(buffer);
    }
    final t = ctx.currentTime + .038;
    for (int i = 0; i < 5; i++) {
      final gain = ctx.createGain();
      gain.gain.value = i == 0 ? 1 : 0;
      _gains.add(gain);
      gain.connect(_master);
      final voice = ctx.createBufferSource()
        ..buffer = _clips[i]
        ..loop = true;
      voice.connect(gain);
      voice.start(t);
    }
    await ready;
  }

  void mix(int stage, bool muted) {
    final ctx = _context;
    if (ctx == null) return;
    _master.gain.setTargetAtTime(muted ? 0 : .8, ctx.currentTime, .022);
    for (int i = 0; i < _gains.length; i++) {
      _gains[i].gain.setTargetAtTime(i <= stage ? 1 : 0, ctx.currentTime, .17);
    }
  }

  void play(int n) {
    final ctx = _context;
    if (ctx == null || _clips.length <= 5 + n) return;
    final v = ctx.createBufferSource()..buffer = _clips[n + 5];
    v.connect(_master);
    v.start();
  }

  void close() {
    _context?.close();
    _context = null;
  }
}

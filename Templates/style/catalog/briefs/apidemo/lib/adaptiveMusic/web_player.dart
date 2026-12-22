import 'dart:js_interop';

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'score.dart';

class Player {
  final ctx = web.AudioContext();
  late final _bus = ctx.createGain();
  late final _gate = ctx.createGain();
  final _sources = <web.AudioBufferSourceNode>[];
  final _levels = <web.GainNode>[];
  late final List<web.AudioBuffer> _buffers;
  double _start = 0, _offset = 0;
  bool _closed = false;
  double get position =>
      (_offset + (ctx.currentTime - _start).clamp(0.0, double.infinity)) % loop;
  double gain(int i) => _levels[i].gain.value;

  Future<void> start(List<double> mix, double volume, double offset) async {
    await resume();
    _buffers = await Future.wait(
      tracks.map((track) async {
        final bytes = await rootBundle.load('$folder/${track.$1}.mp3');
        final copy = Uint8List.fromList(Uint8List.sublistView(bytes));
        final buffer = await ctx.decodeAudioData(copy.buffer.toJS).toDart;
        if (buffer.length < (buffer.sampleRate * loop).round()) {
          throw StateError('分轨时长不足 ${track.$1}');
        }
        return buffer;
      }),
    );
    if (_closed) return;
    final compressor = ctx.createDynamicsCompressor();
    compressor.threshold.value = -6;
    compressor.knee.value = 6;
    _bus.gain.value = volume;
    _bus.connect(_gate);
    _gate.connect(compressor);
    compressor.connect(ctx.destination);
    for (final level in mix) {
      final node = ctx.createGain()..gain.value = level;
      node.connect(_bus);
      _levels.add(node);
    }
    seek(offset);
  }

  // Only an explicit seek replaces the sources. Inaudible stems keep playing.
  void seek(double offset) {
    final now = ctx.currentTime;
    final when = now + .025;
    // Smooth only the discontinuity of a user-initiated jump.
    if (_sources.isNotEmpty) {
      final gate = _gate.gain;
      final current = gate.value;
      gate.cancelScheduledValues(now);
      gate.setValueAtTime(current, now);
      gate.linearRampToValueAtTime(0, when);
      gate.linearRampToValueAtTime(1, when + .012);
    }
    for (final s in _sources) {
      s.stop(when);
    }
    _sources.clear();
    _start = when;
    _offset = offset;
    for (int i = 0; i < tracks.length; i++) {
      final source = ctx.createBufferSource()
        ..buffer = _buffers[i]
        ..loop = true
        ..loopEnd = loop;
      source.connect(_levels[i]);
      source.start(when, offset);
      _sources.add(source);
    }
  }

  void mix(List<double> targets, int duration) {
    final t = ctx.currentTime;
    for (int i = 0; i < targets.length; i++) {
      final param = _levels[i].gain;
      final current = param.value;
      param.cancelScheduledValues(t);
      param.setValueAtTime(current, t);
      if (duration == 0) {
        param.setValueAtTime(targets[i], t);
      } else {
        param.linearRampToValueAtTime(targets[i], t + duration / 1000);
      }
    }
  }

  void volume(double v) => _bus.gain.setTargetAtTime(v, ctx.currentTime, .01);
  Future<void> pause() async {
    await ctx.suspend().toDart;
  }

  Future<void> resume() async {
    await ctx.resume().toDart.timeout(const Duration(seconds: 4));
  }

  void dispose() {
    _closed = true;
    ctx.close();
  }
}

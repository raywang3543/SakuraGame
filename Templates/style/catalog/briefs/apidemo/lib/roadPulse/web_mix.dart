import 'dart:typed_data';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:web/web.dart' as web;

import 'hrtf.dart';
import 'score.dart';

// All four eight-bar cues share one clock. Only two are audible during a blend.
class Mixer {
  final ctx = web.AudioContext();
  late final _volume = ctx.createGain(),
      _wet = ctx.createGain(),
      _dry = ctx.createGain();
  final _levels = <web.AudioParam>[];
  late final _stage = HeadphoneStage(ctx, _wet);
  final _wind = <web.AudioParam>[];
  late List<web.AudioBuffer> _buffers;
  double _zero = 0;
  bool _closed = false;
  web.AudioBufferSourceNode? _jet;
  double get position => math.max(0, ctx.currentTime - _zero);
  Future<void> start(Score s, double volume, bool spatial) async {
    await resume();
    _buffers = await Future.wait(
      clips.map((id) async {
        final bytes = await rootBundle.load('$folder/$id.mp3');
        return ctx
            .decodeAudioData(
              Uint8List.fromList(Uint8List.sublistView(bytes)).buffer.toJS,
            )
            .toDart;
      }),
    );
    if (_closed) return;
    _volume.gain.value = volume;
    _wet.gain.value = spatial ? 1 : 0;
    _dry.gain.value = spatial ? 0 : 1;
    _wet.connect(_volume);
    _dry.connect(_volume);
    final limiter = ctx.createDynamicsCompressor();
    limiter.threshold.value = -5;
    limiter.knee.value = 4;
    _volume.connect(limiter);
    limiter.connect(ctx.destination);
    final sources = <web.AudioBufferSourceNode>[];
    final breeze = ctx.createBufferSource()
      ..buffer = _buffers[4]
      ..loop = true
      ..loopEnd = loop;
    sources.add(breeze);
    for (int i = 0; i < 4; i++) {
      final source = ctx.createBufferSource()
        ..buffer = _buffers[i]
        ..loop = true
        ..loopEnd = loop;
      sources.add(source);
      final gain = ctx.createGain()..gain.value = s.gain(i);
      source.connect(gain);
      _levels.add(gain.gain);
      gain.connect(_dry);
      final filter = ctx.createBiquadFilter()..type = 'lowpass';
      filter.frequency.value = cutoff[i];
      filter.Q.value = -3;
      gain.connect(filter);
      _wind.add(_stage.scene(i, filter, breeze, s.gain(i)));
      // Stereo reflection clusters for concrete, longer diffuse decay above the clouds.
      final tail = ctx.createConvolver()..buffer = _impulse(i);
      final send = ctx.createGain()..gain.value = reverb[i];
      filter.connect(send);
      send.connect(tail);
      tail.connect(_wet);
    }
    _zero = ctx.currentTime + .045;
    _stage.start(_zero);
    for (final source in sources) {
      source.start(_zero);
    }
    _jet = _stage.pass(s.to, _buffers.last, _zero);
  }

  web.AudioBuffer _impulse(int i) {
    final hz = ctx.sampleRate;
    final length = (hz * const [.38, 1.55, 2.65, .5][i]).round();
    final ir = ctx.createBuffer(2, length, hz);
    final random = math.Random(368 + i);
    for (int side = 0; side < 2; side++) {
      final samples = Float32List(length);
      for (int k = (hz * (.018 + side * .006)).round(); k < length; k++) {
        samples[k] = (2 * random.nextDouble() - 1) * math.exp(-6 * k / length);
      }
      if (i == 1) {
        for (int j = 1; j <= 4; j++) {
          samples[(hz * (j * .115 + side * .012)).round()] = 30 / j;
        }
      }
      ir.copyToChannel(samples.toJS, side);
    }
    return ir;
  }

  // Schedule on the audio thread, independent of frame time. Replace only future curves.
  void queue(Score s) {
    final at = _zero + s.next;
    if (_scheduled != null && _scheduled! > ctx.currentTime) {
      for (final p in _levels) {
        p.cancelScheduledValues(_scheduled!);
      }
      for (final p in _wind) {
        p.cancelScheduledValues(_scheduled!);
      }
      _jet?.stop();
      _scheduled = null;
    }
    if (!s.next.isFinite) return;
    _scheduled = at;
    final old = s.to, next = s.destination;
    for (int j = 0; j <= 64; j++) {
      final u = ease(j / 64);
      final t = at + bar * j / 64;
      void point(web.AudioParam param, double v) {
        if (j == 0) {
          param.setValueAtTime(v, t);
        } else {
          param.linearRampToValueAtTime(v, t);
        }
      }

      final outgoing = math.cos(u * math.pi / 2);
      final incoming = math.sin(u * math.pi / 2);
      point(_levels[old], outgoing);
      point(_levels[next], incoming);
      point(_wind[old], outgoing);
      point(_wind[next], incoming);
    }
    _jet = _stage.pass(next, _buffers.last, at);
  }

  double? _scheduled;
  void update(Score s) {}
  void space(bool on) {
    _wet.gain.setTargetAtTime(on ? 1 : 0, ctx.currentTime, .035);
    _dry.gain.setTargetAtTime(on ? 0 : 1, ctx.currentTime, .035);
  }

  void volume(double v) =>
      _volume.gain.setTargetAtTime(v, ctx.currentTime, .015);
  Future<void> pause() async {
    await ctx.suspend().toDart;
  }

  Future<void> resume() async {
    await ctx.resume().toDart.timeout(const Duration(seconds: 5));
  }

  void dispose() {
    _closed = true;
    ctx.close();
  }
}

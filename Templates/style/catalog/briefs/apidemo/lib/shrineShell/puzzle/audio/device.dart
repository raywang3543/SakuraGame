import 'dart:typed_data';

import 'package:flutter_soloud/flutter_soloud.dart';

import 'score.dart';

Uint8List _wave(Float32List data) {
  final out = ByteData(44 + data.length * 2);
  void tag(int at, String s) {
    for (int i = 0; i < s.length; i++) {
      out.setUint8(at + i, s.codeUnitAt(i));
    }
  }

  void word(int at, int x) => out.setUint32(at, x, Endian.little);
  tag(0, 'RIFF');
  word(4, out.lengthInBytes - 8);
  tag(8, 'WAVEfmt ');
  word(16, 16);
  word(20, 0x00010001);
  word(24, rate);
  word(28, rate * 2);
  word(32, 0x00100002);
  tag(36, 'data');
  word(40, data.length * 2);
  for (int i = 0; i < data.length; i++) {
    out.setInt16(
      44 + i * 2,
      (data[i].clamp(-1.0, 1.0) * 32767).round(),
      Endian.little,
    );
  }
  return out.buffer.asUint8List();
}

class Output {
  final _engine = SoLoud.instance;
  final _clips = <AudioSource>[];
  final _loops = <SoundHandle>[];
  bool _closed = false, _owned = false;
  Future<void> open(List<Float32List> data) async {
    if (!_engine.isInitialized) {
      await _engine.init(bufferSize: 512);
      _owned = true;
    }
    if (_closed) {
      close();
      return;
    }
    for (int i = 0; i < data.length; i++) {
      final clip = await _engine.loadMem(
        'shrine_${identityHashCode(this)}_$i.wav',
        _wave(data[i]),
      );
      _clips.add(clip);
      if (_closed) {
        close();
        return;
      }
    }
    final group = _engine.createVoiceGroup();
    for (int i = 0; i < 5; i++) {
      final v = _engine.play(
        _clips[i],
        paused: true,
        looping: true,
        volume: i == 0 ? .8 : 0,
      );
      _loops.add(v);
      _engine.setInaudibleBehavior(v, true, false);
      _engine.addVoicesToGroup(group, [v]);
    }
    _engine.setPause(group, false);
    _engine.destroyVoiceGroup(group);
  }

  void mix(int stage, bool muted) {
    for (int i = 0; i < _loops.length; i++) {
      _engine.fadeVolume(
        _loops[i],
        !muted && i <= stage ? .8 : 0,
        Duration(milliseconds: muted ? 40 : 400),
      );
    }
  }

  void play(int n) {
    if (_loops.isNotEmpty) _engine.play(_clips[n + 5], volume: .8);
  }

  void close() {
    _closed = true;
    if (!_engine.isInitialized) return;
    if (_owned) {
      _engine.deinit();
    } else {
      for (final s in _clips) {
        _engine.disposeSource(s);
      }
    }
    _clips.clear();
    _loops.clear();
  }
}

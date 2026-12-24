import 'package:flutter/foundation.dart';

import 'device.dart' if (dart.library.js_interop) 'browser.dart';
import 'score.dart';

class Soundscape {
  final _output = Output();
  final _score = Score();
  final _clips = <Float32List>[];
  bool started = false, muted = false, closed = false, failed = false;
  int stage = 0;
  String get label => failed
      ? '声音不可用'
      : muted
      ? '已静音'
      : !started
      ? '开启声音'
      : labels[stage];

  Future<void> prepare() async {
    for (int i = 0; i < 15 && !closed; i++) {
      _clips.add(i < 5 ? _score.stem(i) : _score.effect(i - 5));
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<void> start() async {
    if (started || closed) return;
    started = true;
    try {
      await _output.open(_clips);
      if (!closed) _output.mix(stage, muted);
    } catch (e) {
      failed = true;
      debugPrint('Audio initialization failed: $e');
    }
  }

  void toggle() {
    if (!started) {
      start();
      return;
    }
    muted = !muted;
    _output.mix(stage, muted);
  }

  void progress(int count, {bool chime = false}) {
    stage = stageFor(count);
    _output.mix(stage, muted);
    if (chime && !muted) _output.play(count);
  }

  void pick() {
    if (!muted) _output.play(0);
  }

  void close() {
    closed = true;
    _output.close();
  }
}

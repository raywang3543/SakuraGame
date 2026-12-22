import 'package:flutter_soloud/flutter_soloud.dart';

import 'score.dart';

class Player {
  final _engine = SoLoud.instance;
  final _handles = <SoundHandle>[];
  late final SoundHandle _group;
  bool _closed = false, _paused = false;
  double get position =>
      _engine.getPosition(_handles.first).inMicroseconds / 1e6 % loop;
  double gain(int i) => _engine.getVolume(_handles[i]);

  Future<void> start(List<double> mix, double volume, double offset) async {
    await _engine.init(bufferSize: 512);
    if (_closed) {
      _engine.deinit();
      return;
    }
    _group = _engine.createVoiceGroup();
    for (int i = 0; i < tracks.length; i++) {
      final clip = await _engine.loadAsset('$folder/${tracks[i].$1}.mp3');
      if (_closed) return;
      final voice = _engine.play(
        clip,
        volume: mix[i],
        paused: true,
        looping: true,
      );
      _engine.setInaudibleBehavior(voice, true, false);
      _handles.add(voice);
    }
    _engine.addVoicesToGroup(_group, _handles);
    _engine.setGlobalVolume(volume);
    seek(offset);
  }

  void seek(double offset) {
    _engine.setPause(_group, true);
    for (final handle in _handles) {
      _engine.seek(handle, Duration(microseconds: (offset * 1e6).round()));
    }
    if (!_paused) _engine.setPause(_group, false);
  }

  void mix(List<double> targets, int duration) {
    for (int i = 0; i < targets.length; i++) {
      if (duration == 0) {
        _engine.setVolume(_handles[i], targets[i]);
      } else {
        _engine.fadeVolume(
          _handles[i],
          targets[i],
          Duration(milliseconds: duration),
        );
      }
    }
  }

  void volume(double v) => _engine.setGlobalVolume(v);
  Future<void> pause() async => _engine.setPause(_group, _paused = true);
  Future<void> resume() async => _engine.setPause(_group, _paused = false);
  void dispose() {
    _closed = true;
    if (_engine.isInitialized) _engine.deinit();
  }
}

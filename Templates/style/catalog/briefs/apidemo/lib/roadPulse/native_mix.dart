import 'package:flutter_soloud/flutter_soloud.dart';

import 'score.dart';

class Mixer {
  final _audio = SoLoud.instance;
  final _nodes = <SoundHandle>[];
  late final SoundHandle _group;
  late AudioSource _jet;
  bool _closed = false, _space = true;
  int _last = 0;
  double get position =>
      _audio.getStreamTime(_nodes.first).inMicroseconds / 1e6;
  Future<void> start(Score s, double volume, bool spatial) async {
    await _audio.init(bufferSize: 512);
    if (_closed) {
      _audio.deinit();
      return;
    }
    _group = _audio.createVoiceGroup();
    for (final id in clips) {
      final clip = await _audio.loadAsset('$folder/$id.mp3');
      if (_closed) return;
      if (id == clips.last) {
        _jet = clip;
        break;
      }
      final node = _audio.play(clip, volume: 0, paused: true, looping: true);
      _audio.setInaudibleBehavior(node, true, false);
      _nodes.add(node);
    }
    _audio.addVoicesToGroup(_group, _nodes);
    _audio.filters.biquadResonantFilter.activate();
    _audio.filters.biquadResonantFilter.resonance.value = .71;
    _audio.filters.freeverbFilter.activate();
    _last = s.to;
    _space = spatial;
    _audio.setGlobalVolume(volume);
    update(s);
    await resume();
  }

  void queue(Score s) {}
  void update(Score s) {
    for (int i = 0; i < 4; i++) {
      _audio.setVolume(_nodes[i], s.gain(i));
    }
    _audio.setVolume(_nodes.last, _space ? s.value(wind) : 0);
    _audio.filters.biquadResonantFilter.frequency.value = s.value(cutoff);
    _audio.filters.biquadResonantFilter.wet.value = _space ? 1 : 0;
    _audio.filters.freeverbFilter.wet.value = _space ? s.value(reverb) : 0;
    if (_last != s.to && _space) {
      _audio.addVoicesToGroup(_group, [_audio.play(_jet, volume: .68)]);
    }
    _last = s.to;
  }

  void volume(double v) => _audio.setGlobalVolume(v);
  void space(bool on) => _space = on;
  Future<void> pause() async {
    _audio.setPause(_group, true);
  }

  Future<void> resume() async {
    _audio.setPause(_group, false);
  }

  void dispose() {
    _closed = true;
    if (_audio.isInitialized) _audio.deinit();
  }
}

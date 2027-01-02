import 'dart:async';

import 'package:flutter/services.dart';
import 'package:game_asset/game_asset.dart';
import 'package:game_audio/game_audio.dart';

import 'score.dart';

/// The demo bundles its own stems. Games normally use GameAsset directly.
class Player {
  final _audio = GameAudio(
    catalog: AudioCatalog(
      adaptiveMusic: {
        'district': AdaptiveMusicCue({
          for (final track in tracks)
            track.$1: AssetRef(AssetCategory.audio, '${track.$1}.mp3'),
        }),
      },
    ),
    loadAsset: (asset) => rootBundle.load('$folder/${asset.relativePath}'),
  );

  Map<String, double> _levels(List<double> mix) =>
      Map.fromIterables(tracks.map((t) => t.$1), mix);
  Duration _time(double seconds) =>
      Duration(microseconds: (seconds * 1e6).round());
  double get position => _audio.musicPosition.inMicroseconds / 1e6 % loop;
  double gain(int i) => _audio.stemGain(tracks[i].$1);

  Future<void> start(List<double> mix, double volume, double offset) async {
    await _audio.initialize();
    await _audio.enableOutput();
    await _audio.setMix(AudioMix(music: volume));
    await _audio.playMusic(
      'district',
      stemGains: _levels(mix),
      offset: _time(offset),
    );
  }

  void seek(double offset) => _audio.seekStems(_time(offset));
  void mix(List<double> targets, int duration) => _audio.setStemMix(
    _levels(targets),
    fade: Duration(milliseconds: duration),
  );
  void volume(double value) => unawaited(_audio.setMix(AudioMix(music: value)));
  Future<void> pause() => _audio.pauseMusic();
  Future<void> resume() => _audio.resumeMusic();
  void dispose() => unawaited(_audio.dispose());
}

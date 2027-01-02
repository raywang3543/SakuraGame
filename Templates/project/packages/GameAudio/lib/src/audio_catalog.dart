import 'package:game_asset/game_asset.dart';

import 'audio_state.dart';

void checkPriority(int value) {
  if (value < 0 || value > 100) throw ArgumentError.value(value, 'priority');
}

void _checkAsset(AssetRef asset) {
  if (asset.category != AssetCategory.audio) {
    throw ArgumentError.value(asset, 'asset', 'Expected audio asset');
  }
  if (asset.relativePath.toLowerCase().endsWith('.json')) {
    throw ArgumentError.value(
      asset.relativePath,
      'asset',
      'Expected an audio file such as MP3, WAV or OGG',
    );
  }
}

final class MusicCue {
  MusicCue(this.asset, {this.loop = true, this.gain = 1}) {
    _checkAsset(asset);
    checkGain(gain, 'gain');
  }
  final AssetRef asset;
  final bool loop;
  final double gain;
}

/// Full-length, time-aligned stems of a single looping score.
final class AdaptiveMusicCue {
  AdaptiveMusicCue(Map<String, AssetRef> stems, {this.gain = 1})
    : stems = Map.unmodifiable(stems) {
    if (stems.length < 2) throw ArgumentError.value(stems, 'stems');
    for (final stem in stems.entries) {
      if (stem.key.isEmpty || stem.key.trim() != stem.key) {
        throw ArgumentError.value(stem.key, 'stem');
      }
      _checkAsset(stem.value);
    }
    checkGain(gain, 'gain');
  }
  final Map<String, AssetRef> stems;
  late final List<String> _names = stems.keys.toList(growable: false);

  int indexOf(String stem) {
    final index = _names.indexOf(stem);
    if (index < 0) throw ArgumentError.value(stem, 'stem');
    return index;
  }

  final double gain;

  // A preset replaces the whole mix. Omitted stems stay in sync at zero.
  List<double> levels(Map<String, double> gains) {
    for (final entry in gains.entries) {
      if (!stems.containsKey(entry.key)) {
        throw ArgumentError.value(entry.key, 'stem');
      }
      if (!entry.value.isFinite || entry.value < 0 || entry.value > 1.25) {
        throw ArgumentError.value(entry.value, entry.key);
      }
    }
    return [for (final key in stems.keys) gains[key] ?? 0];
  }
}

final class SoundCue {
  SoundCue(this.asset, {this.gain = 1, this.priority = 50}) {
    _checkAsset(asset);
    checkGain(gain, 'gain');
    checkPriority(priority);
  }
  final AssetRef asset;
  final double gain;
  final int priority;
}

final class AudioCatalog {
  AudioCatalog({
    Map<String, MusicCue> music = const {},
    Map<String, AdaptiveMusicCue> adaptiveMusic = const {},
    Map<String, SoundCue> sounds = const {},
  }) : music = Map.unmodifiable(music),
       adaptiveMusic = Map.unmodifiable(adaptiveMusic),
       sounds = Map.unmodifiable(sounds) {
    final ids = <String>{};
    for (final id in [...music.keys, ...adaptiveMusic.keys, ...sounds.keys]) {
      if (id.isEmpty || id.trim() != id || !ids.add(id)) {
        throw ArgumentError.value(id, 'id');
      }
    }
  }
  final Map<String, MusicCue> music;
  final Map<String, AdaptiveMusicCue> adaptiveMusic;
  final Map<String, SoundCue> sounds;

  Iterable<AssetRef> assetsFor(String id) =>
      adaptiveMusic[id]?.stems.values ?? [assetFor(id)];
  MusicCue musicFor(String id) =>
      music[id] ?? (throw ArgumentError.value(id, 'music'));
  SoundCue soundFor(String id) =>
      sounds[id] ?? (throw ArgumentError.value(id, 'sound'));
  AssetRef assetFor(String id) =>
      music[id]?.asset ??
      sounds[id]?.asset ??
      (throw ArgumentError.value(id, 'id'));
}

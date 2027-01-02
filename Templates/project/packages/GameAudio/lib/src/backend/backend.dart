import 'package:game_asset/game_asset.dart';

abstract interface class AudioBackend {
  Future<void> initialize();
  Future<void> enable();
  bool get running;
  Future<Object> load(AssetRef asset);
  AudioVoice start(
    Object buffer, {
    required bool loop,
    required double offset,
    required double gain,
    required double fade,
    required void Function() ended,
    required void Function() failed,
  });

  /// Start every stem on one audio clock, or leave no voices running.
  List<AudioVoice> startGroup(
    List<Object> buffers, {
    required double offset,
    required double gain,
    required List<double> levels,
    required void Function() failed,
  });
  void seekGroup(List<AudioVoice> voices, double offset);
  Future<void> close();
}

abstract interface class AudioVoice {
  double get position;
  double get fade;
  void setGain(double gain);
  void ramp(double target, Duration duration);
  void stop();
}

abstract interface class ReleasableAudioBuffer {
  void release();
}

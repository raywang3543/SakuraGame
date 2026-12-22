import 'score.dart';

/// Decides which mix to request. The player owns the audio clock and fades.
class MusicDirector {
  MusicState _state = MusicState.city;
  MusicState get state => _state;

  bool _automatic = false;
  bool get automatic => _automatic;
  double _since = 0;
  static const interval = loop * 4 / 64; // Four bars at 150 BPM.

  List<double>? _override;
  bool get custom => _override != null;
  List<double> get gains => _override ?? state.gains;

  /// A scene button takes control from the automatic tour, even when
  /// re-selecting the same state to restore its preset after a fader edit.
  void select(MusicState next) {
    _automatic = false;
    _apply(next);
  }

  void _apply(MusicState next) {
    _state = next;
    _override = null;
  }

  void adjust(int track, double value) {
    _automatic = false;
    _override = [...gains]..[track] = value.clamp(0, 1.25);
  }

  void startTour(double position) {
    _automatic = true;
    _override = null;
    seek(position);
  }

  void stopTour() => _automatic = false;

  void seek(double position) => _since = position;

  /// True only when the player needs a new fade. Position wraps with the score.
  bool update(double position) {
    if (!_automatic) return false;
    final elapsed = (position - _since) % loop;
    if (elapsed < interval) return false;
    final steps = (elapsed / interval).floor();
    const states = MusicState.values;
    _apply(states[(state.index + steps) % states.length]);
    _since = (_since + steps * interval) % loop;
    return true;
  }
}

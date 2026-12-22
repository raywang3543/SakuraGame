part of 'graph.dart';

/// A marker fires when the clock crosses its phase in (0, 1].
typedef MotionMarker3D = ({double phase, String name});

class MotionState3D {
  MotionState3D(
    this.sample, {
    required this.duration,
    this.loop = true,
    Iterable<MotionMarker3D> markers = const [],
  }) : markers = List.unmodifiable(
         markers.toList()..sort((a, b) => a.phase.compareTo(b.phase)),
       ) {
    if (_seconds(duration) == 0) throw ArgumentError.value(duration);
    for (final m in this.markers) {
      if (!(m.phase > 0 && m.phase <= 1)) throw ArgumentError.value(m);
    }
  }
  final Motion3D sample;
  final double duration;
  final bool loop;
  final List<MotionMarker3D> markers;
}

/// First matching rule wins. Use null for a transition from any state.
class Transition3D {
  const Transition3D(
    this.from,
    this.to,
    this.when, {
    this.fade = .15,
    this.syncPhase = false,
  });
  final String? from;
  final String to;
  final bool Function(MotionPlayer3D player) when;
  final double fade;
  final bool syncPhase;
}

/// One state machine per layer. Normal fades sample both motions.
/// An interruption fades from the last blended pose. Only the incoming
/// state emits markers, including on visually skipped frames.
class MotionPlayer3D {
  MotionPlayer3D(
    Map<String, MotionState3D> states, {
    required String initial,
    Iterable<Transition3D> transitions = const [],
    this.onMarker,
  }) : _states = Map.unmodifiable(states),
       _current = initial,
       _rules = List.unmodifiable(transitions) {
    _require(initial);
    for (final rule in _rules) {
      if (rule.from != null) _require(rule.from!);
      _require(rule.to);
      _seconds(rule.fade);
    }
  }

  final Map<String, MotionState3D> _states;
  final List<Transition3D> _rules;
  final void Function(String state, String marker)? onMarker;
  String _current;
  double _time = 0, _fade = 0, _elapsed = 0;
  Pose3D? _last, _from;
  MotionState3D? _outgoing;
  double _outgoingTime = 0;
  double speed = 1;
  bool paused = false;

  String get current => _current;
  MotionState3D get _state => _states[current]!;
  double get phase => _time / _state.duration;
  bool get finished => !_state.loop && _time >= _state.duration;
  bool get transitioning => _elapsed < _fade;

  void _require(String name) {
    if (!_states.containsKey(name)) throw ArgumentError('Unknown state: $name');
  }

  /// Replaying the current state deliberately restarts its timeline.
  void play(String name, {double fade = 0, bool syncPhase = false}) {
    _require(name);
    _seconds(fade);
    final start = syncPhase ? phase : 0.0;
    _outgoing = fade > 0 && _last != null && !transitioning ? _state : null;
    _outgoingTime = _time;
    _current = name;
    _time = (_state.loop ? start % 1.0 : start) * _state.duration;
    _elapsed = 0;
    _fade = _last == null ? 0 : fade;
    if (_fade > 0) {
      _from ??= _last!.copy();
      if (_outgoing == null) _from!.setFrom(_last!);
    }
  }

  void _advance(double dt) {
    if (paused) return;
    _seconds(speed);
    for (final rule in _rules) {
      if ((rule.from == null || rule.from == current) &&
          rule.to != current &&
          rule.when(this)) {
        play(rule.to, fade: rule.fade, syncPhase: rule.syncPhase);
        break;
      }
    }
    _elapsed += dt;
    if (transitioning) {
      _outgoingTime += dt * speed;
    } else {
      _outgoing = null;
    }
    final state = _state, name = current, before = _time;
    final after = before + dt * speed;
    final duration = state.duration;
    if (!after.isFinite) throw ArgumentError.value(after);
    // 30 ticks at 60 Hz can sum to 0.49999999999999994. Use the same
    // tolerance for phase wrap, completion and marker crossings.
    final epsilon = duration * 1e-12;
    final cycles = state.loop ? ((after + epsilon) / duration).floor() : 0;
    _time = state.loop
        ? math.max(0.0, after - cycles * duration)
        : (after + epsilon >= duration ? duration : after);
    if (onMarker == null || state.markers.isEmpty || after == before) return;
    for (var i = 0; i <= cycles; i++) {
      for (final m in state.markers) {
        final at = (i + m.phase) * duration;
        if (before + epsilon < at && at <= after + epsilon) {
          onMarker!(name, m.name);
        }
      }
    }
  }

  void _sample(Pose3D output) {
    final source = _outgoing;
    if (source != null) {
      final phase = _outgoingTime / source.duration;
      _from!.setFrom(output);
      source.sample(source.loop ? phase % 1.0 : _unit(phase), _from!);
    }
    _state.sample(phase, output);
    if (transitioning) {
      final t = _elapsed / _fade;
      output._blend(_from!, 1 - t * t * (3 - 2 * t));
    }
    (_last ??= output.copy()).setFrom(output);
  }
}

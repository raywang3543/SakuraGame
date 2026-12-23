/// Pure Dart graph. All times are seconds except normalized motion phases.
library;

import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

part 'pose.dart';
part 'motion.dart';
part 'state.dart';
part 'ik.dart';
part 'skeleton.dart';
part 'constraints.dart';
part 'dynamics.dart';

double _unit(double value) {
  if (!value.isFinite) throw ArgumentError.value(value);
  return value.clamp(0.0, 1.0);
}

double _seconds(double value) {
  if (!value.isFinite || value < 0) throw ArgumentError.value(value);
  return value;
}

/// Weights are read on evaluation. The graph owns its layer clocks.
class MotionLayer3D {
  MotionLayer3D(
    this.player, {
    this.weight = 1,
    Set<String>? mask,
    this.additive = false,
    this.reference,
  }) : mask = mask == null ? null : Set.unmodifiable(mask);

  final MotionPlayer3D player;
  final Set<String>? mask;
  double weight;
  final bool additive;

  /// Optional additive reference pose. Defaults to the rig's rest pose.
  final Pose3D? reference;
}

typedef PoseModifier3D = void Function(Pose3D pose);

/// Receives elapsed simulation time including visually skipped steps.
typedef TimedPoseModifier3D = void Function(Pose3D pose, double seconds);

/// One graph per actor. Calling advance always advances clocks and markers,
/// even when visual sampling is throttled for distant actors.
class AnimationGraph3D {
  AnimationGraph3D(
    Pose3D rest,
    Iterable<MotionLayer3D> layers, {
    Iterable<PoseModifier3D> modifiers = const [],
    Iterable<TimedPoseModifier3D> timedModifiers = const [],
  }) : _rest = rest.copy(),
       _output = rest.copy(),
       _scratch = rest.copy(),
       layers = List.unmodifiable(layers),
       timedModifiers = List.unmodifiable(timedModifiers),
       modifiers = List.unmodifiable(modifiers) {
    final players = <MotionPlayer3D>{};
    for (final layer in this.layers) {
      if (!players.add(layer.player)) {
        throw ArgumentError('Use a separate player per layer');
      }
      for (final name in layer.mask ?? const <String>{}) {
        _rest[name];
      }
      if (layer.reference != null) _rest._checkLayout(layer.reference!);
    }
  }

  final List<MotionLayer3D> layers;
  final List<PoseModifier3D> modifiers;
  final List<TimedPoseModifier3D> timedModifiers;
  double _pendingTime = 0;
  final Pose3D _rest, _output, _scratch;
  double _sinceSample = 0;
  bool _sampled = false;

  /// Minimum time between pose evaluations. Zero renders every tick.
  double sampleInterval = 0;

  /// Returns a borrowed pose, or null on a skipped visual frame.
  Pose3D? advance(double dt, {bool force = false}) {
    _seconds(dt);
    _seconds(sampleInterval);
    for (final layer in layers) {
      layer.player._advance(dt);
    }
    _pendingTime += dt;
    _sinceSample += dt;
    if (_sampled && !force && _sinceSample + 1e-12 < sampleInterval) {
      return null;
    }
    _sinceSample = sampleInterval == 0 || !_sampled || force
        ? 0
        : math.max(
            0.0,
            _sinceSample -
                ((_sinceSample + 1e-12) / sampleInterval).floor() *
                    sampleInterval,
          );
    _sampled = true;
    _output.setFrom(_rest);
    for (final layer in layers) {
      final weight = _unit(layer.weight);
      if (weight == 0) continue;
      if (weight == 1 && !layer.additive && layer.mask == null) {
        layer.player._sample(_output);
        continue;
      }
      final reference = layer.additive ? (layer.reference ?? _rest) : null;
      _scratch.setFrom(reference ?? _output);
      layer.player._sample(_scratch);
      _output._blend(_scratch, weight, mask: layer.mask, reference: reference);
    }
    for (final modify in modifiers) {
      modify(_output);
    }
    for (final modify in timedModifiers) {
      modify(_output, _pendingTime);
    }
    _pendingTime = 0;
    return _output;
  }
}

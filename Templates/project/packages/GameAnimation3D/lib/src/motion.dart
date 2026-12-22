part of 'graph.dart';

/// Write to a local pose at normalized phase 0..1. Nested motions receive
/// the same phase, so clips of different lengths can share foot contacts.
typedef Motion3D = void Function(double phase, Pose3D pose);

/// Direct, 1D and Cartesian 2D mixers. Keep one instance per graph node.
/// Children sample against the same input pose, including unkeyed channels.
class MotionMixer3D {
  MotionMixer3D._(this._inputs, this._weights);

  factory MotionMixer3D.direct(List<Motion3D> inputs, List<double> weights) {
    if (inputs.isEmpty || inputs.length != weights.length) {
      throw ArgumentError('Supply one mutable weight per motion');
    }
    return MotionMixer3D._(List.unmodifiable(inputs), () => weights);
  }

  factory MotionMixer3D.axis(
    Map<double, Motion3D> points,
    double Function() read,
  ) {
    final keys = points.keys.toList()..sort();
    if (keys.isEmpty || keys.any((x) => !x.isFinite)) {
      throw ArgumentError('Invalid 1D points');
    }
    final weights = List.filled(keys.length, 0.0);
    return MotionMixer3D._([for (final k in keys) points[k]!], () {
      final x = read();
      if (!x.isFinite) throw ArgumentError.value(x);
      weights.fillRange(0, keys.length, 0);
      final i = keys.indexWhere((k) => k >= x);
      if (i <= 0) {
        weights[i == 0 ? 0 : keys.length - 1] = 1;
      } else {
        weights[i] = (x - keys[i - 1]) / (keys[i] - keys[i - 1]);
        weights[i - 1] = 1 - weights[i];
      }
      return weights;
    });
  }

  /// Cartesian gradient bands. Keep both dimensions in comparable units.
  factory MotionMixer3D.plane(
    Map<(double, double), Motion3D> points,
    (double, double) Function() read,
  ) {
    final keys = points.keys.toList();
    if (keys.isEmpty || keys.any((k) => !k.$1.isFinite || !k.$2.isFinite)) {
      throw ArgumentError('Invalid 2D points');
    }
    final weights = List.filled(keys.length, 0.0);
    return MotionMixer3D._(points.values.toList(), () {
      final (x, y) = read();
      for (var i = 0; i < keys.length; i++) {
        final (a, b) = keys[i];
        var w = 1.0;
        for (var j = 0; j < keys.length && w > 0; j++) {
          if (i == j) continue;
          final dx = keys[j].$1 - a, dy = keys[j].$2 - b;
          w = math.min(
            w,
            1 - ((x - a) * dx + (y - b) * dy) / (dx * dx + dy * dy),
          );
        }
        weights[i] = _unit(w);
      }
      return weights;
    });
  }

  final List<Motion3D> _inputs;
  final List<double> Function() _weights;
  Pose3D? _base, _sample;

  /// Weights are relative. All zero leaves the incoming pose unchanged.
  void sample(double phase, Pose3D output) {
    final weights = _weights();
    if (weights.length != _inputs.length) {
      throw StateError('Weight count changed');
    }
    final base = _base ??= output.copy();
    final scratch = _sample ??= output.copy();
    base.setFrom(output);
    var sum = 0.0;
    for (var i = 0; i < _inputs.length; i++) {
      final w = weights[i];
      if (!w.isFinite || w < 0) throw ArgumentError.value(w);
      if (w == 0) continue;
      scratch.setFrom(base);
      _inputs[i](phase, scratch);
      sum += w;
      output._blend(scratch, w / sum);
    }
  }
}

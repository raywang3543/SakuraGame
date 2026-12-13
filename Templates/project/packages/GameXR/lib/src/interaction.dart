import 'package:kinetic_engine_3d/engine_3d.dart';
import 'package:vector_math/vector_math.dart';

import 'frame.dart';

/// Select once per uninterrupted gaze. Missing tracking counts as a miss.
final class XRDwell<T extends Object> {
  XRDwell({this.seconds = .8}) {
    if (!seconds.isFinite || seconds <= 0) throw ArgumentError.value(seconds);
  }

  final double seconds;
  T? _target;
  double _elapsed = 0;
  double get progress => _elapsed / seconds;

  void reset() {
    _target = null;
    _elapsed = 0;
  }

  T? update(T? target, double dt) {
    if (!dt.isFinite || dt < 0) throw ArgumentError.value(dt, 'dt');
    if (target == null || _target != target) reset();
    if (target == null || _elapsed >= seconds) return null;
    _target = target;
    _elapsed = (_elapsed + dt).clamp(0, seconds);
    return _elapsed >= seconds ? target : null;
  }
}

/// Pick visible render geometry using the centre gaze or a controller ray.
SceneRaycastHit? xrPick(
  Scene scene,
  XRPose aim, {
  double maxDistance = double.infinity,
  bool Function(Node node)? where,
}) => scene.raycast(aim.ray, maxDistance: maxDistance, where: where);

/// A bounded plane in local XZ, for app-supplied surfaces and placement.
final class XRPlane {
  XRPlane(this.pose, {required this.width, required this.depth}) {
    if (!(width > 0 && depth > 0 && width.isFinite && depth.isFinite)) {
      throw ArgumentError('Plane dimensions must be positive and finite.');
    }
  }
  final XRPose pose;
  final double width;
  final double depth;

  XRPose? hit(Ray ray) {
    final normal = pose.up;
    final denominator = normal.dot(ray.direction);
    if (denominator.abs() < 1e-6) return null;
    final t = normal.dot(pose.position - ray.origin) / denominator;
    if (!t.isFinite || t < 0) return null;
    final point = ray.origin + ray.direction * t;
    final offset = point - pose.position;
    if (offset.dot(pose.right).abs() > width / 2 ||
        offset.dot(pose.forward).abs() > depth / 2) {
      return null;
    }
    return XRPose(position: point, rotation: pose.rotation);
  }
}

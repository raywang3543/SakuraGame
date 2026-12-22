part of 'graph.dart';

/// Rotates a direct, unit-scale two-bone chain. Target and pole are points
/// in the local space of the parent of [upper]. The tip keeps its local TRS.
class TwoBoneIK3D {
  TwoBoneIK3D({
    required this.upper,
    required this.lower,
    required this.tip,
    required this.target,
    required this.pole,
    this.weight = 1,
  });
  final String upper, lower, tip;
  final Vector3 target, pole;
  double weight;

  void solve(Pose3D pose) {
    final w = _unit(weight);
    if (w == 0) return;
    final a = pose[upper], b = pose[lower], c = pose[tip];
    final l1 = b.position.length, l2 = c.position.length;
    if (l1 < 1e-6 ||
        l2 < 1e-6 ||
        upper == lower ||
        upper == tip ||
        lower == tip) {
      throw ArgumentError('Expected two distinct nonzero bones');
    }
    for (final joint in [a, b]) {
      if (joint.scale.distanceToSquared(Vector3.all(1)) > 1e-10) {
        throw ArgumentError('IK requires unit scale on both bones');
      }
    }
    final arm = a.rotation.asRotationMatrix().transformed(b.position);
    final axis = target - a.position;
    final distance = axis.normalize();
    if (distance < 1e-6) axis.setFrom(arm.normalized());
    final d = distance
        .clamp(math.max(1e-6, (l1 - l2).abs()), l1 + l2)
        .toDouble();
    final bend = pole - a.position;
    bend.sub(axis * bend.dot(axis));
    if (bend.length2 < 1e-10) {
      bend.setFrom(arm - axis * arm.dot(axis));
      if (bend.length2 < 1e-10) bend.setFrom(_perpendicular(axis));
    }
    final along = (l1 * l1 - l2 * l2 + d * d) / (2 * d);
    final elbow =
        axis * along +
        bend.normalized() * math.sqrt(math.max(0, l1 * l1 - along * along));
    final upperRotation = _between(arm, elbow) * a.rotation;
    final worldLower = upperRotation * b.rotation;
    final forearm = worldLower.asRotationMatrix().transformed(c.position);
    final delta = _between(forearm, axis * d - elbow);
    final lowerRotation = upperRotation.conjugated() * delta * worldLower;
    _slerp(a.rotation, upperRotation, w);
    _slerp(b.rotation, lowerRotation, w);
  }

  static Vector3 _perpendicular(Vector3 v) =>
      v.cross(v.x.abs() < .8 ? Vector3(1, 0, 0) : Vector3(0, 1, 0));

  static Quaternion _between(Vector3 a, Vector3 b) {
    final u = a.normalized(), v = b.normalized();
    final axis = u.cross(v);
    if (axis.length2 < 1e-14) {
      return u.dot(v) < 0
          ? Quaternion.axisAngle(_perpendicular(u), math.pi)
          : Quaternion.identity();
    }
    return Quaternion.axisAngle(axis, math.atan2(axis.length, u.dot(v)));
  }
}

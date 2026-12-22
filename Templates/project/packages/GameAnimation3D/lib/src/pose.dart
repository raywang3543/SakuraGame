part of 'graph.dart';

/// Parent-local translation, orientation and scale. Use unit quaternions.
class Joint3D {
  Joint3D({Vector3? position, Quaternion? rotation, Vector3? scale})
    : position = position?.clone() ?? Vector3.zero(),
      rotation = rotation?.normalized() ?? Quaternion.identity(),
      scale = scale?.clone() ?? Vector3.all(1);

  final Vector3 position;
  final Quaternion rotation;
  final Vector3 scale;

  void setFrom(Joint3D other) {
    position.setFrom(other.position);
    rotation.setFrom(other.rotation);
    scale.setFrom(other.scale);
  }

  void _mix(Joint3D target, double w, Joint3D? ref) {
    if (ref == null && w == 1) {
      setFrom(target);
      return;
    }
    for (var i = 0; i < 3; i++) {
      position[i] += (target.position[i] - (ref ?? this).position[i]) * w;
      scale[i] += (target.scale[i] - (ref ?? this).scale[i]) * w;
    }
    final end = ref == null
        ? target.rotation
        : rotation * (ref.rotation.conjugated() * target.rotation);
    _slerp(rotation, end, w);
  }
}

// Shortest arc. Antipodal quaternions represent the same orientation.
void _slerp(Quaternion from, Quaternion to, double amount) {
  final dot = from.x * to.x + from.y * to.y + from.z * to.z + from.w * to.w;
  final sign = dot < 0 ? -1.0 : 1.0;
  var a = 1 - amount, b = amount;
  if (dot.abs() < .9995) {
    final angle = math.acos(dot.abs());
    a = math.sin(a * angle) / math.sin(angle);
    b = math.sin(b * angle) / math.sin(angle);
  }
  b *= sign;
  from
    ..setValues(
      from.x * a + to.x * b,
      from.y * a + to.y * b,
      from.z * a + to.z * b,
      from.w * a + to.w * b,
    )
    ..normalize();
}

/// Reusable, fixed-layout buffer. Motions change only channels they own.
class Pose3D {
  Pose3D(Map<String, Joint3D> joints)
    : _joints = {
        for (final e in joints.entries) e.key: Joint3D()..setFrom(e.value),
      };
  final Map<String, Joint3D> _joints;
  Iterable<String> get names => _joints.keys;
  Joint3D operator [](String name) =>
      _joints[name] ?? (throw ArgumentError('Unknown joint: $name'));
  Pose3D copy() => Pose3D(_joints);
  void _checkLayout(Pose3D other) {
    if (other._joints.length != _joints.length ||
        !names.every(other._joints.containsKey)) {
      throw ArgumentError('Pose layouts differ');
    }
  }

  void setFrom(Pose3D other) {
    if (_joints.length != other._joints.length) {
      throw ArgumentError('Pose layouts differ');
    }
    for (final name in names) {
      this[name].setFrom(other[name]);
    }
  }

  void _blend(
    Pose3D pose,
    double weight, {
    Set<String>? mask,
    Pose3D? reference,
  }) {
    for (final name in mask ?? names) {
      this[name]._mix(pose[name], weight, reference?[name]);
    }
  }
}

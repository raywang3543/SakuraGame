part of 'graph.dart';

const _eps = 1e-6;
Vector3 _turn(Quaternion q, Vector3 v) => q.asRotationMatrix().transformed(v);
Vector3 _inverse(Quaternion q, Vector3 v) => _turn(q.conjugated(), v);
Vector3 _direction(Vector3 v, Vector3 fallback) =>
    v.length2 < 1e-12 ? fallback.normalized() : v.normalized();

void _finite(Vector3 v) {
  if (!v.length2.isFinite) throw ArgumentError.value(v, 'vector');
}

double _positive(double value) {
  if (!value.isFinite || value <= 0) throw ArgumentError.value(value);
  return value;
}

double _angle(double a) {
  if (!a.isFinite || a < 0 || a > math.pi) {
    throw ArgumentError.value(a, 'angle');
  }
  return a;
}

Quaternion _limited(Quaternion base, Quaternion q, double max) {
  if (max >= math.pi) return q;
  final delta = base.conjugated() * q;
  final angle = 2 * math.acos(delta.w.abs().clamp(0.0, 1.0));
  if (angle <= max) return q;
  final result = base.clone();
  _slerp(result, q, max / angle);
  return result;
}

/// Explicit parent-local hierarchy. A skeleton belongs to one actor.
class Skeleton3D {
  Skeleton3D(Map<String, String?> hierarchy)
    : parents = Map.unmodifiable(hierarchy) {
    if (parents.isEmpty) throw ArgumentError('Empty skeleton');
    final order = <String>[];
    final seen = <String>{};
    final visiting = <String>{};
    void visit(String name) {
      if (seen.contains(name)) return;
      if (name.isEmpty || !parents.containsKey(name) || !visiting.add(name)) {
        throw ArgumentError('Invalid or cyclic parent chain at $name');
      }
      final p = parents[name];
      if (p != null) {
        visit(p);
        (_children[p] ??= []).add(name);
      }
      visiting.remove(name);
      seen.add(name);
      order.add(name);
    }

    parents.keys.forEach(visit);
    joints = List.unmodifiable(order);
  }

  final Map<String, String?> parents;
  final Map<String, List<String>> _children = {};
  late final List<String> joints;
  final Vector3 origin = Vector3.zero();
  final Quaternion orientation = Quaternion.identity();

  List<String> _chain(Iterable<String> names) {
    final chain = List<String>.unmodifiable(names);
    if (chain.length < 2 || !parents.containsKey(chain.first)) {
      throw ArgumentError('Expected at least two joints');
    }
    for (var i = 1; i < chain.length; i++) {
      if (parents[chain[i]] != chain[i - 1]) {
        throw ArgumentError('Expected direct link to ${chain[i]}');
      }
    }
    return chain;
  }

  List<String> _branch(String root) {
    if (!parents.containsKey(root)) throw ArgumentError.value(root);
    final selected = <String>{root};
    for (final name in joints) {
      if (selected.contains(parents[name])) selected.add(name);
    }
    return selected.toList();
  }

  WorldPose3D world(Pose3D pose) => WorldPose3D._(this, pose);
}

/// Snapshot of resolved positions and orientations in the actor's world frame.
class WorldPose3D {
  WorldPose3D._(this._s, this._pose, {bool rigSpace = false})
    : _origin = rigSpace ? Vector3.zero() : _s.origin.clone(),
      _rotation = rigSpace ? Quaternion.identity() : _s.orientation.clone() {
    _finite(_origin);
    _checkRotation(_rotation);
    for (final n in _s.joints) {
      final j = _pose[n];
      _finite(j.position);
      _checkRotation(j.rotation);
      if (!(j.scale.distanceToSquared(_one) <= 1e-10)) {
        throw ArgumentError('Bake scale before solving joint $n');
      }
      _update(n);
    }
  }
  static final _one = Vector3.all(1);
  static void _checkRotation(Quaternion q) {
    if (!((q.length2 - 1).abs() <= .0001)) {
      throw ArgumentError('Expected unit quaternion');
    }
  }

  final Skeleton3D _s;
  final Pose3D _pose;
  final Vector3 _origin;
  final Quaternion _rotation;
  final Map<String, Vector3> _p = {};
  final Map<String, Quaternion> _q = {};
  Vector3 position(String n) =>
      _p[n]?.clone() ?? (throw ArgumentError.value(n));
  Quaternion rotation(String n) =>
      _q[n]?.clone() ?? (throw ArgumentError.value(n));
  Vector3 _parentPoint(String n) => _p[_s.parents[n]] ?? _origin;
  Quaternion _parentRotation(String n) => _q[_s.parents[n]] ?? _rotation;
  Vector3 _local(String n, Vector3 p) =>
      _inverse(_parentRotation(n), p - _parentPoint(n));

  void _update(String n, {bool descendants = false}) {
    final j = _pose[n], q = _parentRotation(n);
    _p[n] = _parentPoint(n) + _turn(q, j.position);
    _q[n] = (q * j.rotation)..normalize();
    if (descendants) {
      for (final child in _s._children[n] ?? const <String>[]) {
        _update(child, descendants: true);
      }
    }
  }

  void _rotate(
    String n,
    Quaternion delta,
    Quaternion base,
    double limit, [
    double weight = 1,
  ]) {
    final local = _parentRotation(n).conjugated() * delta * _q[n]!;
    _slerp(
      _pose[n].rotation,
      _limited(base, local.normalized(), limit),
      weight,
    );
    _update(n, descendants: true);
  }

  void _align(
    String n,
    Vector3 from,
    Vector3 to,
    Quaternion base,
    double limit, [
    double weight = 1,
  ]) {
    if (from.length2 < 1e-12 || to.length2 < 1e-12) return;
    _rotate(n, TwoBoneIK3D._between(from, to), base, limit, weight);
  }
}

/// Transfer rig-space orientation changes between named bind poses.
/// The map keys are target joints, the values are source joints.
class Retarget3D {
  Retarget3D(
    this.source,
    this.target,
    Pose3D sourceRest,
    Pose3D targetRest,
    Map<String, String> mapping, {
    this.rootScale = 0,
  }) : mapping = Map.unmodifiable(mapping),
       _src = WorldPose3D._(source, sourceRest.copy(), rigSpace: true),
       _dst = WorldPose3D._(target, targetRest.copy(), rigSpace: true) {
    _seconds(rootScale);
    if (mapping.isEmpty) throw ArgumentError('Empty retarget map');
    for (final e in mapping.entries) {
      _src.rotation(e.value);
      _dst.rotation(e.key);
    }
  }
  final Skeleton3D source, target;
  final Map<String, String> mapping;
  final WorldPose3D _src, _dst;
  final double rootScale;

  void apply(Pose3D sourcePose, Pose3D output) {
    final input = WorldPose3D._(source, sourcePose, rigSpace: true);
    final result = WorldPose3D._(target, output, rigSpace: true);
    for (final n in target.joints) {
      final src = mapping[n];
      if (src != null) {
        final change = input._q[src]! * _src._q[src]!.conjugated();
        output[n].rotation.setFrom(
          (result._parentRotation(n).conjugated() * change * _dst._q[n]!)
              .normalized(),
        );
        if (rootScale > 0 &&
            target.parents[n] == null &&
            source.parents[src] == null) {
          output[n].position.setFrom(
            _dst._p[n]! + (input._p[src]! - _src._p[src]!) * rootScale,
          );
        }
      }
      result._update(n);
    }
  }

  Motion3D motion(Motion3D clip) {
    final scratch = _src._pose.copy();
    return (phase, output) {
      scratch.setFrom(_src._pose);
      clip(phase, scratch);
      apply(scratch, output);
    };
  }
}

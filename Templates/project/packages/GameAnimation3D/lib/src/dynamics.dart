part of 'graph.dart';

/// Collision proxies are in world space or in the named animated joint's frame.
/// The plane normal points toward the free half-space.
class BoneCollider3D {
  BoneCollider3D.sphere(Vector3 center, double radius, {String? joint})
    : this.capsule(center, center, radius, joint: joint);

  BoneCollider3D.capsule(
    Vector3 start,
    Vector3 end,
    double radius, {
    this.joint,
  }) : _a = start.clone(),
       _b = end.clone(),
       _radius = _positive(radius),
       _plane = false {
    _finite(start);
    _finite(end);
  }

  BoneCollider3D.plane(Vector3 point, Vector3 normal, {this.joint})
    : _a = point.clone(),
      _b = normal.normalized(),
      _radius = 0,
      _plane = true {
    _finite(point);
    if (!(_b.length2 > .99)) throw ArgumentError('Invalid plane normal');
  }

  final String? joint;
  final Vector3 _a, _b;
  final double _radius;
  final bool _plane;

  BoneCollider3D _resolve(WorldPose3D w) {
    final n = joint;
    if (n == null) return this;
    final pos = w.position(n), rot = w.rotation(n);
    final start = pos + _turn(rot, _a);
    final end = _turn(rot, _b);
    return _plane
        ? BoneCollider3D.plane(start, end)
        : BoneCollider3D.capsule(start, pos + end, _radius);
  }

  // Return the translation to the nearest point outside the inflated shape.
  Vector3? _push(Vector3 p, double radius) {
    if (_plane) {
      final gap = (p - _a).dot(_b) - radius;
      return gap < 0 ? _b * -gap : null;
    }
    final axis = _b - _a;
    final t = axis.length2 < 1e-12
        ? 0.0
        : (axis.dot(p - _a) / axis.length2).clamp(0.0, 1.0);
    final offset = p - (_a + axis * t);
    final depth = _radius + radius - offset.length;
    if (depth <= 0) return null;
    if (offset.length2 < 1e-12) {
      final dir = axis.length2 < 1e-12
          ? Vector3(0, 1, 0)
          : TwoBoneIK3D._perpendicular(axis.normalized());
      return dir.normalized() * depth;
    }
    return offset.normalized() * depth;
  }
}

/// Semi-implicit particle integration, followed by position constraints.
/// Carry the fractional step across frames and cap work after a suspension.
class _Particles {
  _Particles(
    this.gravity,
    this.damping,
    this.radius,
    this.dt,
    this.maxSteps,
    Iterable<BoneCollider3D> shapes,
  ) : colliders = List.unmodifiable(shapes) {
    _finite(gravity);
    _seconds(damping);
    _seconds(radius);
    if (_positive(dt) > .1 || maxSteps < 1 || maxSteps > 120) {
      throw ArgumentError('Invalid simulation step budget');
    }
  }
  final Vector3 gravity;
  final double damping, radius, dt;
  final int maxSteps;
  final List<BoneCollider3D> colliders;
  final p = <String, Vector3>{};
  final v = <String, Vector3>{};
  double _remainder = 0;
  List<BoneCollider3D> surfaces = const [];

  void clear() {
    p.clear();
    v.clear();
    _remainder = 0;
  }

  int prepare(WorldPose3D frame, Iterable<String> names, double elapsed) {
    if (p.isEmpty) {
      for (final n in names) {
        p[n] = frame.position(n);
        v[n] = Vector3.zero();
      }
    }
    surfaces = [for (final c in colliders) c._resolve(frame)];
    _remainder += math.min(_seconds(elapsed), dt * maxSteps);
    final count = math.min(maxSteps, ((_remainder / dt) + 1e-9).floor());
    _remainder = math.max(0, _remainder - count * dt);
    return count;
  }

  Vector3 integrate(String n, [Vector3? acceleration]) {
    final old = p[n]!.clone();
    final speed = v[n]!;
    speed.scale(math.exp(-damping * dt));
    speed.addScaled(gravity, dt);
    if (acceleration != null) speed.addScaled(acceleration, dt);
    p[n]!.addScaled(speed, dt);
    return old;
  }

  bool collide(Vector3 point) {
    var hit = false;
    for (final shape in surfaces) {
      final push = shape._push(point, radius);
      if (push == null) continue;
      point.add(push);
      hit = true;
    }
    return hit;
  }

  void finish(String n, Vector3 old, bool contact) {
    v[n]!.setFrom((p[n]! - old) * ((contact ? .72 : 1.0) / dt));
  }
}

Vector3 _cone(Vector3 forward, Vector3 delta, double angle) {
  final dir = _direction(delta, forward);
  if (angle >= math.pi || dir.dot(forward) >= math.cos(angle)) return dir;
  final q = TwoBoneIK3D._between(forward, dir);
  return _turn(_limited(Quaternion.identity(), q, angle), forward);
}

/// A dynamic bone chain anchored to the animated first joint. Feed the fresh
/// blended pose to step each tick. Tail motion is stored independently.
class SpringBone3D {
  SpringBone3D(
    this.skeleton, {
    required Iterable<String> chain,
    this.stiffness = 90,
    double damping = 9,
    Vector3? gravity,
    double radius = .025,
    this.maxAngle = math.pi / 2,
    this.weight = 1,
    double fixedStep = 1 / 120,
    int maxSubsteps = 12,
    Iterable<BoneCollider3D> colliders = const [],
  }) : chain = skeleton._chain(chain),
       _sim = _Particles(
         gravity ?? Vector3(0, -9.81, 0),
         damping,
         radius,
         fixedStep,
         maxSubsteps,
         colliders,
       ) {
    _angle(maxAngle);
    if (_seconds(stiffness) * fixedStep * fixedStep >= 2) {
      throw ArgumentError('Reduce stiffness or the integration step');
    }
  }
  final Skeleton3D skeleton;
  final List<String> chain;
  final double stiffness, maxAngle;
  double weight;
  final _Particles _sim;

  void reset() => _sim.clear();

  void step(Pose3D pose, double seconds) {
    _seconds(seconds);
    final w = _unit(weight);
    if (w == 0) {
      reset();
      return;
    }
    final frame = skeleton.world(pose);
    final steps = _sim.prepare(frame, chain, seconds);
    final anchor = _sim.p[chain.first]!.clone();
    final lengths = {
      for (final n in chain.skip(1)) n: _positive(pose[n].position.length),
    };
    for (var k = 1; k <= steps; k++) {
      Vector3.mix(
        anchor,
        frame._p[chain.first]!,
        k / steps,
        _sim.p[chain.first]!,
      );
      for (var i = 1; i < chain.length; i++) {
        final n = chain[i], parent = chain[i - 1];
        final point = _sim.p[n]!, origin = _sim.p[parent]!;
        final rest = frame._p[n]! - frame._p[parent]!;
        final goal = origin + rest;
        final old = _sim.integrate(n, (goal - point) * stiffness);
        var hit = false;
        final axis = rest.normalized();
        // Alternate surface and length constraints. The attachment never moves.
        for (var pass = 0; pass < 8; pass++) {
          point.setFrom(
            origin + _cone(axis, point - origin, maxAngle) * lengths[n]!,
          );
          if (!_sim.collide(point)) break;
          hit = true;
        }
        _sim.finish(n, old, hit);
      }
    }
    for (var i = 1; i < chain.length; i++) {
      final n = chain[i], parent = chain[i - 1];
      frame._align(
        parent,
        frame._p[n]! - frame._p[parent]!,
        _sim.p[n]! - _sim.p[parent]!,
        pose[parent].rotation,
        maxAngle,
        w,
      );
    }
  }
}

typedef DynamicBone3D = SpringBone3D;

/// Particle ragdoll for a connected subtree. Each joint carries a point mass.
/// Bone and sibling constraints preserve limb lengths and branching shape.
/// The caller retains ownership of the actor's world node.
class Ragdoll3D {
  Ragdoll3D(
    this.skeleton, {
    required this.root,
    Map<String, double> masses = const {},
    Map<String, double> limits = const {},
    Vector3? gravity,
    double damping = 1.5,
    double radius = .06,
    this.iterations = 8,
    this.weight = 1,
    double fixedStep = 1 / 120,
    int maxSubsteps = 12,
    Iterable<BoneCollider3D> colliders = const [],
  }) : _names = skeleton._branch(root),
       _sim = _Particles(
         gravity ?? Vector3(0, -9.81, 0),
         damping,
         radius,
         fixedStep,
         maxSubsteps,
         colliders,
       ) {
    if (_names.length < 2 || iterations < 1 || iterations > 64) {
      throw ArgumentError('Invalid ragdoll hierarchy or iteration budget');
    }
    for (final n in masses.keys) {
      if (!_names.contains(n)) throw ArgumentError.value(n);
    }
    _mass = {for (final n in _names) n: _positive(masses[n] ?? 1)};
    this.limits = _limits(_names, limits);
  }

  final Skeleton3D skeleton;
  final String root;
  final int iterations;
  final List<String> _names;
  final _Particles _sim;
  late final Map<String, double> _mass, limits;
  final _impulses = <String, Vector3>{};
  final _links = <(String, String, double)>[];
  Pose3D? _initial;
  double weight;

  /// Queue a world-space impulse in kg m/s for the next nonzero step.
  void impulse(String joint, Vector3 value) {
    if (!_mass.containsKey(joint)) throw ArgumentError.value(joint);
    _finite(value);
    _impulses.putIfAbsent(joint, Vector3.zero).add(value);
  }

  void reset() {
    _sim.clear();
    _initial = null;
    _links.clear();
    _impulses.clear();
  }

  void _capture(Pose3D pose, WorldPose3D frame) {
    for (final name in _names.skip(1)) {
      _positive(pose[name].position.length);
    }
    _initial = pose.copy();
    for (final n in _names) {
      final children = skeleton._children[n] ?? const <String>[];
      for (var i = 0; i < children.length; i++) {
        final a = children[i];
        _links.add((n, a, pose[a].position.length));
        for (final b in children.skip(i + 1)) {
          _links.add((a, b, frame._p[a]!.distanceTo(frame._p[b]!)));
        }
      }
    }
  }

  void _distance(String a, String b, double length) {
    final delta = _sim.p[b]! - _sim.p[a]!;
    final d = delta.length;
    if (d < _eps) return;
    final fraction = _mass[a]! / (_mass[a]! + _mass[b]!);
    delta.scale((d - length) / d);
    _sim.p[a]!.addScaled(delta, 1 - fraction);
    _sim.p[b]!.addScaled(delta, -fraction);
  }

  // Reconstruct rotations in parent order. At a branch align the first
  // child then resolve twist with the second non-collinear direction.
  void _fit(WorldPose3D frame) {
    final pose = frame._pose;
    pose[root].position.setFrom(frame._local(root, _sim.p[root]!));
    for (final n in _names) {
      final base = _initial![n];
      final j = pose[n];
      if (n != root) j.position.setFrom(base.position);
      j.rotation.setFrom(base.rotation);
      final children = skeleton._children[n];
      if (children != null) {
        final q = frame._parentRotation(n) * base.rotation;
        final first = children.first;
        final from = _turn(q, _initial![first].position);
        final axis = _direction(_sim.p[first]! - _sim.p[n]!, from);
        var delta = TwoBoneIK3D._between(from, axis);
        for (final other in children.skip(1)) {
          final src = _turn(delta * q, _initial![other].position);
          final dst = _sim.p[other]! - _sim.p[n]!;
          final a = src - axis * src.dot(axis), b = dst - axis * dst.dot(axis);
          if (a.length2 < 1e-10 || b.length2 < 1e-10) continue;
          final twist = math.atan2(axis.dot(a.cross(b)), a.dot(b));
          delta = Quaternion.axisAngle(axis, twist) * delta;
          break;
        }
        final local = frame._parentRotation(n).conjugated() * delta * q;
        j.rotation.setFrom(
          _limited(base.rotation, local.normalized(), limits[n] ?? math.pi),
        );
      }
      frame._update(n);
    }
  }

  void step(Pose3D pose, double seconds) {
    _seconds(seconds);
    final w = _unit(weight);
    if (w == 0) {
      reset();
      return;
    }
    final frame = skeleton.world(pose);
    if (_initial == null) _capture(pose, frame);
    final incoming = w < 1 ? pose.copy() : null;
    final steps = _sim.prepare(frame, _names, seconds);
    for (var k = 0; k < steps; k++) {
      for (final entry in _impulses.entries) {
        _sim.v[entry.key]!.addScaled(entry.value, 1 / _mass[entry.key]!);
      }
      _impulses.clear();
      final old = {for (final n in _names) n: _sim.integrate(n)};
      final hits = <String>{};
      for (var pass = 0; pass < iterations; pass++) {
        for (final (a, b, length) in _links) {
          _distance(a, b, length);
        }
        for (final n in _names) {
          if (_sim.collide(_sim.p[n]!)) hits.add(n);
        }
      }
      _fit(frame);
      // Feed angular limits back into the particles and move the whole
      // fitted rig out of any remaining floor penetration.
      final shift = Vector3.zero();
      for (final shape in _sim.surfaces.where((s) => s._plane)) {
        for (final n in _names) {
          final push = shape._push(frame._p[n]! + shift, _sim.radius);
          if (push != null) {
            shift.add(push);
            hits.add(n);
          }
        }
      }
      for (final n in _names) {
        _sim.p[n]!.setFrom(frame._p[n]! + shift);
        _sim.finish(n, old[n]!, hits.contains(n));
      }
    }
    _fit(frame);
    if (incoming != null) {
      for (final n in _names) {
        pose[n]._mix(incoming[n], 1 - w, null);
      }
    }
  }
}

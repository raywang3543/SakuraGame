part of 'graph.dart';

/// Aim a local axis toward a world-space target, relative to the current pose.
class LookAtIK3D {
  LookAtIK3D(
    this.skeleton, {
    required this.joint,
    required this.target,
    Vector3? forward,
    this.maxAngle = math.pi / 2,
    this.weight = 1,
  }) : forward = (forward ?? Vector3(0, 0, 1)).normalized() {
    _angle(maxAngle);
    if (!skeleton.parents.containsKey(joint) || !(this.forward.length2 > .99)) {
      throw ArgumentError('Invalid aim joint or forward axis');
    }
  }

  final Skeleton3D skeleton;
  final String joint;
  final Vector3 target, forward;
  final double maxAngle;
  double weight;

  void solve(Pose3D pose) {
    final w = _unit(weight);
    if (w == 0) return;
    _finite(target);
    final world = skeleton.world(pose);
    world._align(
      joint,
      _turn(world._q[joint]!, forward),
      target - world._p[joint]!,
      pose[joint].rotation,
      maxAngle,
      w,
    );
  }
}

class GroundHit3D {
  GroundHit3D(this.height, Vector3 normal) : normal = normal.normalized() {
    if (!height.isFinite || !(this.normal.length2 > .99)) {
      throw ArgumentError('Invalid ground hit');
    }
  }
  final double height;
  final Vector3 normal;
}

typedef GroundQuery3D = GroundHit3D? Function(double x, double z);

/// One instance per leg. Drive weight from the gait and planted from support.
class FootIK3D {
  FootIK3D(
    this.skeleton, {
    required this.upper,
    required this.lower,
    required this.tip,
    required this.pole,
    required this.ground,
    this.soleOffset = 0,
    this.maxCorrection = .55,
    this.maxSlope = math.pi / 3,
    Vector3? soleUp,
    this.planted = false,
    this.weight = 1,
  }) : soleUp = (soleUp ?? Vector3(0, 1, 0)).normalized() {
    skeleton._chain([upper, lower, tip]);
    _seconds(soleOffset);
    _positive(maxCorrection);
    if (_angle(maxSlope) > math.pi / 2 || !(this.soleUp.length2 > .99)) {
      throw ArgumentError('Invalid slope or sole axis');
    }
  }
  final Skeleton3D skeleton;
  final String upper, lower, tip;
  final Vector3 pole, soleUp;
  final GroundQuery3D ground;
  final double soleOffset, maxCorrection, maxSlope;
  double weight;
  bool planted;
  Vector3? _lock;
  bool get locked => _lock != null;
  void reset() => _lock = null;

  void solve(Pose3D pose) {
    final world = skeleton.world(pose);
    final contact = _query(world);
    if (contact != null) _apply(world, contact);
  }

  _FootContact? _query(WorldPose3D world) {
    final w = _unit(weight);
    if (!planted || w == 0) reset();
    if (w == 0) return null;
    _finite(pole);
    final ankle = world._p[tip]!;
    final contact = _lock ?? ankle;
    final hit = ground(contact.x, contact.z);
    if (hit == null || hit.normal.y < math.cos(maxSlope)) {
      reset();
      return null;
    }
    final target = Vector3(contact.x, hit.height + soleOffset, contact.z);
    if (target.distanceTo(ankle) > maxCorrection) {
      reset();
      return null;
    }
    if (planted) _lock = target;
    return (target: target, normal: hit.normal, weight: w);
  }

  void _apply(WorldPose3D world, _FootContact contact) {
    final pose = world._pose, target = contact.target, w = contact.weight;
    TwoBoneIK3D(
      upper: upper,
      lower: lower,
      tip: tip,
      target: world._local(upper, target),
      pole: world._local(upper, pole),
      weight: w,
    ).solve(pose);
    world._update(upper, descendants: true);
    world._align(
      tip,
      _turn(world._q[tip]!, soleUp),
      contact.normal,
      pose[tip].rotation,
      math.pi,
      w,
    );
  }
}

typedef _FootContact = ({Vector3 target, Vector3 normal, double weight});

/// Solve all supporting legs from one snapshot. A bounded pelvis drop
/// compensates for the longest reach, without stretching a leg on a step.
class FootPlacement3D {
  FootPlacement3D(
    this.skeleton, {
    required this.pelvis,
    required Iterable<FootIK3D> feet,
    this.maxDrop = .25,
  }) : feet = List.unmodifiable(feet) {
    _seconds(maxDrop);
    final branch = skeleton._branch(pelvis);
    final driven = <String>{pelvis};
    if (this.feet.isEmpty) throw ArgumentError('Expected supporting legs');
    for (final foot in this.feet) {
      if (foot.skeleton != skeleton ||
          !branch.contains(foot.upper) ||
          !driven.add(foot.upper) ||
          !driven.add(foot.lower) ||
          !driven.add(foot.tip)) {
        throw ArgumentError('Feed distinct legs below the same pelvis');
      }
    }
  }
  final Skeleton3D skeleton;
  final String pelvis;
  final List<FootIK3D> feet;
  final double maxDrop;

  void reset() {
    for (final foot in feet) {
      foot.reset();
    }
  }

  void solve(Pose3D pose) {
    final world = skeleton.world(pose);
    final contacts = <FootIK3D, _FootContact>{};
    var drop = 0.0;
    for (final foot in feet) {
      final hit = foot._query(world);
      if (hit == null) continue;
      contacts[foot] = hit;
      final length =
          pose[foot.lower].position.length + pose[foot.tip].position.length;
      final d = world._p[foot.upper]! - hit.target;
      final vertical2 = length * length - d.x * d.x - d.z * d.z;
      if (vertical2 > 0) {
        drop = math.max(drop, (d.y - math.sqrt(vertical2)) * hit.weight);
      }
    }
    if (drop > 0) {
      final p = world.position(pelvis);
      p.y -= math.min(maxDrop, drop);
      pose[pelvis].position.setFrom(world._local(pelvis, p));
      world._update(pelvis, descendants: true);
    }
    for (final e in contacts.entries) {
      e.key._apply(world, e.value);
    }
  }
}

enum IKMethod3D { fabrik, ccd }

Map<String, double> _limits(
  Iterable<String> joints,
  Map<String, double> limits,
) {
  for (final e in limits.entries) {
    if (!joints.contains(e.key)) throw ArgumentError.value(e.key, 'limit');
    _angle(e.value);
  }
  return Map.unmodifiable(limits);
}

void _checkIterations(int iterations, double tolerance) {
  if (iterations < 1 || iterations > 256) throw ArgumentError.value(iterations);
  _positive(tolerance);
}

/// Direct chain including the tip. All targets and bend hints are world points.
class ChainIK3D {
  ChainIK3D(
    this.skeleton, {
    required Iterable<String> chain,
    required this.target,
    this.method = IKMethod3D.fabrik,
    this.pole,
    this.iterations = 20,
    this.tolerance = .001,
    this.weight = 1,
    Map<String, double> limits = const {},
  }) : chain = skeleton._chain(chain) {
    _checkIterations(iterations, tolerance);
    this.limits = _limits(this.chain, limits);
  }
  final Skeleton3D skeleton;
  final List<String> chain;
  final Vector3 target;
  final Vector3? pole;
  final IKMethod3D method;
  final int iterations;
  final double tolerance;
  late final Map<String, double> limits;
  double weight;

  void solve(Pose3D pose) {
    final w = _unit(weight);
    if (w == 0) return;
    _finite(target);
    if (pole != null) _finite(pole!);
    final world = skeleton.world(pose);
    final base = {for (final n in chain) n: pose[n].rotation.clone()};
    final points = [for (final n in chain) world.position(n)];
    final lengths = [
      for (final n in chain.skip(1)) _positive(pose[n].position.length),
    ];
    final end = chain.length - 1;
    final start = points.first.clone();
    final axis = _direction(target - start, points[1] - start);
    final reach = lengths.reduce((a, b) => a + b);
    void align(int i, Vector3 from, Vector3 to) {
      final n = chain[i];
      world._align(n, from, to, base[n]!, limits[n] ?? math.pi);
    }

    // A perfectly straight, compressed chain needs a non-collinear seed.
    if (end > 1 &&
        target.distanceTo(start) < reach - tolerance &&
        points.skip(1).every((p) => (p - start).cross(axis).length2 < 1e-10)) {
      final hint = pole == null
          ? TwoBoneIK3D._perpendicular(axis)
          : pole! - start;
      final bend = _direction(
        hint - axis * hint.dot(axis),
        TwoBoneIK3D._perpendicular(axis),
      );
      points[1].addScaled(bend, lengths.first * .2);
      align(0, world._p[chain[1]]! - start, points[1] - start);
    }
    for (var pass = 0; pass < iterations; pass++) {
      if (method == IKMethod3D.fabrik) {
        if (target.distanceTo(start) >= reach) {
          for (var i = 1; i <= end; i++) {
            points[i] = points[i - 1] + axis * lengths[i - 1];
          }
        } else {
          points[end] = target.clone();
          for (var i = end - 1; i >= 0; i--) {
            points[i] =
                points[i + 1] +
                _direction(points[i] - points[i + 1], -axis) * lengths[i];
          }
          points[0] = start;
          for (var i = 1; i <= end; i++) {
            points[i] =
                points[i - 1] +
                _direction(points[i] - points[i - 1], axis) * lengths[i - 1];
          }
        }
        for (var i = 0; i < end; i++) {
          final root = world._p[chain[i]]!;
          align(i, world._p[chain[i + 1]]! - root, points[i + 1] - root);
        }
      } else {
        for (var i = end - 1; i >= 0; i--) {
          final pivot = world._p[chain[i]]!;
          align(i, world._p[chain.last]! - pivot, target - pivot);
        }
      }
      if (world._p[chain.last]!.distanceTo(target) <= tolerance) break;
    }
    // Swing the entire solved chain about its start-to-tip axis. The tip stays put.
    if (pole != null && end > 1) {
      final line = (world._p[chain.last]! - start).normalized();
      Vector3 planar(Vector3 p) => p - start - line * (p - start).dot(line);
      final elbow = planar(world._p[chain[1]]!), hint = planar(pole!);
      if (line.length2 > .99 && elbow.length2 > 1e-10 && hint.length2 > 1e-10) {
        final angle = math.atan2(line.dot(elbow.cross(hint)), elbow.dot(hint));
        world._rotate(
          chain.first,
          Quaternion.axisAngle(line, angle),
          base[chain.first]!,
          limits[chain.first] ?? math.pi,
        );
      }
    }
    if (w < 1) {
      for (final n in chain) {
        _slerp(pose[n].rotation, base[n]!, 1 - w);
      }
    }
  }
}

class IKGoal3D {
  IKGoal3D(this.joint, this.target, {this.weight = 1, this.pole});
  final Vector3? pole;
  final String joint;
  final Vector3 target;
  double weight;
}

/// Weighted multi-effector CCD. Each joint receives one shared rotation
/// computed from all downstream goals, avoiding last-writer limb overrides.
class FullBodyIK3D {
  FullBodyIK3D(
    this.skeleton, {
    required this.root,
    required Iterable<IKGoal3D> goals,
    this.iterations = 20,
    this.tolerance = .001,
    this.maxRootShift = 0,
    this.weight = 1,
    Map<String, double> limits = const {},
  }) : goals = List.unmodifiable(goals) {
    _checkIterations(iterations, tolerance);
    _seconds(maxRootShift);
    final branch = skeleton._branch(root);
    this.limits = _limits(branch, limits);
    if (this.goals.isEmpty) throw ArgumentError('No effectors');
    for (final goal in this.goals) {
      if (!branch.contains(goal.joint)) throw ArgumentError.value(goal.joint);
      var n = goal.joint;
      while (n != root) {
        n = skeleton.parents[n]!;
        (_affected[n] ??= []).add(goal);
      }
    }
    _order = branch.reversed.where(_affected.containsKey).toList();
  }

  final Skeleton3D skeleton;
  final String root;
  final List<IKGoal3D> goals;
  final int iterations;
  final double tolerance, maxRootShift;
  double weight;
  late final Map<String, double> limits;
  final Map<String, List<IKGoal3D>> _affected = {};
  late final List<String> _order;

  void solve(Pose3D pose) {
    final w = _unit(weight);
    if (w == 0) return;
    final world = skeleton.world(pose);
    final original = pose[root].position.clone();
    final start = world.position(root);
    final base = {for (final n in _order) n: pose[n].rotation.clone()};
    final active = <IKGoal3D>[];
    var total = 0.0;
    for (final g in goals) {
      _finite(g.target);
      if (_seconds(g.weight) > 0) {
        active.add(g);
        total += g.weight;
      }
    }
    if (active.isEmpty) return;
    // At a straight limb, a goal directly back along the limb produces
    // zero angular gradient. Seed a bend on its final two links, retaining
    // the configured cone limits before the joint multi-goal passes.
    for (final g in active) {
      if (g.pole != null) _finite(g.pole!);
      if (g.joint == root) continue;
      final lower = skeleton.parents[g.joint]!;
      if (lower == root) continue;
      final upper = skeleton.parents[lower]!;
      final origin = world._p[upper]!;
      final arm = world._p[lower]! - origin;
      final reach = world._p[g.joint]! - origin;
      final desired = g.target - origin;
      if (arm.length2 < 1e-12 ||
          pose[g.joint].position.length2 < 1e-12 ||
          desired.length >= reach.length - tolerance ||
          reach.cross(arm).length2 > 1e-10 ||
          reach.cross(desired).length2 > 1e-10) {
        continue;
      }
      final pole =
          g.pole ?? origin + TwoBoneIK3D._perpendicular(arm.normalized());
      TwoBoneIK3D(
        upper: upper,
        lower: lower,
        tip: g.joint,
        target: world._local(upper, g.target),
        pole: world._local(upper, pole),
      ).solve(pose);
      for (final n in [upper, lower]) {
        pose[n].rotation.setFrom(
          _limited(base[n]!, pose[n].rotation, limits[n] ?? math.pi),
        );
      }
      world._update(upper, descendants: true);
    }
    for (var pass = 0; pass < iterations; pass++) {
      if (active.every(
        (g) => world._p[g.joint]!.distanceTo(g.target) <= tolerance,
      )) {
        break;
      }
      if (maxRootShift > 0) {
        final next = world.position(root);
        for (final g in active) {
          next.addScaled(g.target - world._p[g.joint]!, g.weight / total);
        }
        final shift = next - start;
        if (shift.length > maxRootShift) {
          shift.scale(maxRootShift / shift.length);
        }
        pose[root].position.setFrom(world._local(root, start + shift));
        world._update(root, descendants: true);
      }
      for (final n in _order) {
        final pivot = world._p[n]!;
        final sum = Vector3.zero();
        var mass = 0.0;
        for (final g in _affected[n]!) {
          if (g.weight == 0) continue;
          final from = world._p[g.joint]! - pivot, toward = g.target - pivot;
          if (from.length2 < 1e-12 || toward.length2 < 1e-12) continue;
          final q = TwoBoneIK3D._between(from, toward);
          final axis = Vector3(q.x, q.y, q.z);
          final importance = g.weight * from.length2;
          final angle = 2 * math.atan2(axis.length, q.w);
          sum.addScaled(axis.normalized(), angle * importance);
          mass += importance;
        }
        if (mass > 0 && sum.length > 1e-8) {
          world._rotate(
            n,
            Quaternion.axisAngle(sum.normalized(), sum.length / mass),
            base[n]!,
            limits[n] ?? math.pi,
          );
        }
      }
    }
    if (w < 1) {
      Vector3.mix(original, pose[root].position, w, pose[root].position);
      for (final n in _order) {
        _slerp(pose[n].rotation, base[n]!, 1 - w);
      }
    }
  }
}

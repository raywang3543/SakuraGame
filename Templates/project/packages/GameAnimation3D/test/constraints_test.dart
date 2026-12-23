import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:game_animation_3d/game_animation_3d.dart';
import 'package:kinetic_engine_3d/engine_3d.dart' show Node, VegetationTerrain;
import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

Joint3D joint(double x, double y, [double z = 0]) =>
    Joint3D(position: Vector3(x, y, z));
void near(Vector3 a, Vector3 b, [double eps = .001]) {
  expect(a.distanceTo(b), lessThan(eps), reason: '$a vs $b');
}

void main() {
  late Skeleton3D s;
  late Pose3D pose;
  setUp(() {
    s = Skeleton3D({'tip': 'mid', 'root': null, 'mid': 'root'});
    pose = Pose3D({
      'root': joint(0, 0),
      'mid': joint(1, 0),
      'tip': joint(1, 0),
    });
  });
  test(
    'resolves node hierarchy and rejects gaps, cycles and invalid scales',
    () {
      final a = Node(name: 'a'), b = Node(name: 'b'), c = Node(name: 'c');
      a.add(b);
      b.add(c);
      final rig = SceneRig3D.bind(a, ['a', 'b', 'c']);
      expect(rig.skeleton().parents, {'a': null, 'b': 'a', 'c': 'b'});
      expect(
        () => SceneRig3D.bind(a, ['a', 'c']).skeleton(),
        throwsArgumentError,
      );
      expect(() => Skeleton3D({'a': 'b', 'b': 'a'}), throwsArgumentError);
      expect(() => Skeleton3D({'a': 'bad'}), throwsArgumentError);
      expect(
        () => ChainIK3D(s, chain: ['root', 'tip'], target: Vector3.zero()),
        throwsArgumentError,
      );
      pose['root'].scale.x = 2;
      expect(() => s.world(pose), throwsArgumentError);
    },
  );
  test(
    'look at rotates relative to a moving actor and respects angle and weight',
    () {
      s.origin.setValues(4, 0, 2);
      s.orientation.setFrom(
        Quaternion.axisAngle(Vector3(0, 1, 0), math.pi / 2),
      );
      final look = LookAtIK3D(
        s,
        joint: 'root',
        target: Vector3(4, 2, 2),
        maxAngle: math.pi / 3,
        weight: .5,
      );
      look.solve(pose);
      near(
        s
            .world(pose)
            .rotation('root')
            .asRotationMatrix()
            .transformed(Vector3(0, 0, 1)),
        Vector3(math.sqrt(.75), .5, 0),
      );
      look.target.setFrom(s.origin);
      look.solve(pose);
      expect(pose['root'].rotation.length, closeTo(1, 1e-5));
    },
  );
  for (final method in IKMethod3D.values) {
    test(
      '$method world reach, pole, offsets, unreachable and limited poses',
      () {
        s.origin.setValues(3, 2, 1);
        s.orientation.setFrom(
          Quaternion.axisAngle(Vector3(0, 0, 1), math.pi / 2),
        );
        final target = Vector3(4, 3, 1);
        final solver = ChainIK3D(
          s,
          chain: s.joints,
          target: target,
          method: method,
          pole: Vector3(4, 2, 1),
          iterations: 60,
        );
        solver.solve(pose);
        near(s.world(pose).position('tip'), target, .002);
        near(s.world(pose).position('mid'), Vector3(4, 2, 1), .003);
        target.setValues(10, 2, 1);
        solver.solve(pose);
        near(s.world(pose).position('tip'), Vector3(5, 2, 1), .004);
        final q = pose['root'].rotation.clone();
        ChainIK3D(
          s,
          chain: s.joints,
          target: s.origin,
          method: method,
          limits: {'root': 0},
        ).solve(pose);
        expect(pose['root'].rotation.x, closeTo(q.x, .00001));
        expect(pose['root'].rotation.z, closeTo(q.z, .00001));
        expect(s.world(pose).position('tip').length.isFinite, isTrue);
      },
    );
    test('$method four-link chain and compressed target', () {
      final skeleton = Skeleton3D({
        'a': null,
        'b': 'a',
        'c': 'b',
        'd': 'c',
        'e': 'd',
      });
      final p = Pose3D({
        for (final n in skeleton.joints) n: joint(n == 'a' ? 0 : 1, 0),
      });
      final t = Vector3(2, .8, -.4);
      final chain = ChainIK3D(
        skeleton,
        chain: skeleton.joints,
        target: t,
        method: method,
        iterations: 60,
      );
      chain.solve(p);
      near(skeleton.world(p).position('e'), t, .002);
      for (final n in skeleton.joints.skip(1)) {
        expect(p[n].position.length, 1);
      }
    });
  }
  test('full body solves competing effectors and caps translation', () {
    final sk = Skeleton3D({
      'hips': null,
      'left': 'hips',
      'right': 'hips',
      'handL': 'left',
      'handR': 'right',
    });
    final p = Pose3D({
      'hips': joint(0, 0),
      'left': joint(-1, 0),
      'right': joint(1, 0),
      'handL': joint(-1, 0),
      'handR': joint(1, 0),
    });
    final goals = [
      IKGoal3D('handL', Vector3(-1, 1, 0)),
      IKGoal3D('handR', Vector3(1, 1, 0)),
    ];
    FullBodyIK3D(sk, root: 'hips', goals: goals).solve(p);
    for (final g in goals) {
      near(sk.world(p).position(g.joint), g.target, .002);
    }
    FullBodyIK3D(
      sk,
      root: 'hips',
      goals: [IKGoal3D('hips', Vector3(0, 2, 0))],
      maxRootShift: .3,
    ).solve(p);
    near(p['hips'].position, Vector3(0, .3, 0));
  });
  test('retarget transfers rest-relative orientation and optional travel without stretching', () {
    final dst = Skeleton3D({'a': null, 'b': 'a'});
    final out = Pose3D({'a': joint(0, 1), 'b': joint(2, 0)});
    out['a'].rotation.setFrom(
      Quaternion.axisAngle(Vector3(0, 0, 1), math.pi / 2),
    );
    final r = Retarget3D(s, dst, pose, out, {
      'a': 'root',
      'b': 'mid',
    }, rootScale: 2);
    final clip = r.motion((t, source) {
      source['root'].position.x = t;
      source['root'].rotation.setFrom(
        Quaternion.axisAngle(Vector3(0, 0, 1), math.pi * t),
      );
    });
    clip(.5, out);
    near(dst.world(out).position('b'), Vector3(-1, 1, 0));
    near(out['b'].position, Vector3(2, 0, 0));
    expect(out['b'].rotation.w, closeTo(1, 1e-5));
    clip(0, out);
    near(dst.world(out).position('b'), Vector3(0, 3, 0));
  });
  test(
    'foot locks to terrain, aligns normal and releases on swing, miss or slope',
    () {
      final terrain = VegetationTerrain.fromJson(
        jsonEncode({
          'version': 1,
          'size': 4,
          'resolution': 2,
          'heightsMm': [-200, 600, -200, 600],
        }),
      );
      final leg = Pose3D({
        'root': joint(0, 1.9),
        'mid': joint(0, -1),
        'tip': joint(0, -1),
      });
      final foot = FootIK3D(
        s,
        upper: 'root',
        lower: 'mid',
        tip: 'tip',
        pole: Vector3(0, 1, 2),
        ground: terrainGround3D(terrain),
        planted: true,
        soleOffset: .05,
      );
      final p = leg.copy();
      foot.solve(p);
      near(s.world(p).position('tip'), Vector3(0, .25, 0));
      near(
        s
            .world(p)
            .rotation('tip')
            .asRotationMatrix()
            .transformed(Vector3(0, 1, 0)),
        terrain.normalAt(0, 0)!,
      );
      s.origin.x = .2;
      p.setFrom(leg);
      foot.solve(p);
      near(s.world(p).position('tip'), Vector3(0, .25, 0));
      foot.planted = false;
      foot.solve(leg.copy());
      expect(foot.locked, isFalse);
      s.origin.x = 3;
      foot.planted = true;
      foot.solve(leg.copy());
      expect(foot.locked, isFalse);
      s.origin.x = 0;
      final steep = FootIK3D(
        s,
        upper: 'root',
        lower: 'mid',
        tip: 'tip',
        pole: foot.pole,
        ground: foot.ground,
        maxSlope: .01,
        planted: true,
      );
      steep.solve(leg);
      expect(steep.locked, isFalse);
      near(s.world(leg).position('tip'), Vector3(0, -.1, 0));
    },
  );

  for (final method in IKMethod3D.values) {
    test('$method solves straight compressed and fully folded reach', () {
      for (final x in [1.0, .5, 0.0, 1.5]) {
        final p = pose.copy();
        final goal = Vector3(x, 0, 0);
        ChainIK3D(
          s,
          chain: s.joints,
          target: goal,
          pole: Vector3(0, 1, 0),
          method: method,
          iterations: 80,
        ).solve(p);
        near(s.world(p).position('tip'), goal, .003);
        expect(s.world(p).position('mid').y, greaterThanOrEqualTo(-.001));
      }
    });
  }
  test('full body reaches inward from a fully extended straight pose', () {
    final goal = Vector3(1.5, 0, 0);
    FullBodyIK3D(
      s,
      root: 'root',
      goals: [IKGoal3D('tip', goal, pole: Vector3(0, 1, 0))],
      iterations: 50,
    ).solve(pose);
    near(s.world(pose).position('tip'), goal, .003);
    expect(s.world(pose).position('mid').y, greaterThan(.5));
  });
  test('full body favours higher weights at a shared pivot', () {
    final p = pose.copy();
    FullBodyIK3D(
      s,
      root: 'root',
      goals: [
        IKGoal3D('mid', Vector3(0, 1, 0), weight: 4),
        IKGoal3D('mid', Vector3(1, 0, 0), weight: 1),
      ],
    ).solve(p);
    expect(s.world(p).position('mid').y, greaterThan(.9));
  });

  test('four simultaneous goals preserve both straight support legs', () {
    final parents = <String, String?>{'hips': null, 'spine': 'hips'};
    final joints = {'hips': joint(0, 2), 'spine': joint(0, 1)};
    final goals = <IKGoal3D>[];
    for (final side in [-1.0, 1.0]) {
      parents.addAll({
        'arm$side': 'spine',
        'elbow$side': 'arm$side',
        'hand$side': 'elbow$side',
        'leg$side': 'hips',
        'knee$side': 'leg$side',
        'foot$side': 'knee$side',
      });
      joints.addAll({
        'arm$side': joint(side * .3, 0),
        'elbow$side': joint(side, 0),
        'hand$side': joint(side, 0),
        'leg$side': joint(side * .25, 0),
        'knee$side': joint(0, -1),
        'foot$side': joint(0, -1),
      });
      goals.add(
        IKGoal3D(
          'hand$side',
          Vector3(1.3 * side, 3, 0),
          pole: Vector3(side, 2, 0),
        ),
      );
      goals.add(IKGoal3D('foot$side', Vector3(.25 * side, 0, 0), weight: 4));
    }
    final sk = Skeleton3D(parents);
    final p = Pose3D(joints);
    FullBodyIK3D(sk, root: 'hips', goals: goals, maxRootShift: .15).solve(p);
    for (final g in goals) {
      near(sk.world(p).position(g.joint), g.target, .002);
    }
  });

  test(
    'shared pelvis drops to the lower step and probes each foot exactly once',
    () {
      final rig = Skeleton3D({
        'hip': null,
        'l': 'hip',
        'lk': 'l',
        'lf': 'lk',
        'r': 'hip',
        'rk': 'r',
        'rf': 'rk',
      });
      final p = Pose3D({
        'hip': joint(0, 2),
        'l': joint(-.2, 0),
        'r': joint(.2, 0),
        'lk': joint(0, -1),
        'rk': joint(0, -1),
        'lf': joint(0, -1),
        'rf': joint(0, -1),
      });
      var probes = 0;
      final feet = FootPlacement3D(
        rig,
        pelvis: 'hip',
        feet: [
          for (final n in ['l', 'r'])
            FootIK3D(
              rig,
              upper: n,
              lower: '${n}k',
              tip: '${n}f',
              pole: Vector3(0, 1, 1),
              planted: true,
              ground: (x, z) {
                probes++;
                return GroundHit3D(x < 0 ? -.2 : .15, Vector3(0, 1, 0));
              },
            ),
        ],
      );
      feet.solve(p);
      expect(probes, 2);
      final w = rig.world(p);
      near(w.position('hip'), Vector3(0, 1.8, 0));
      near(w.position('lf'), Vector3(-.2, -.2, 0));
      near(w.position('rf'), Vector3(.2, .15, 0));
      feet.reset();
      expect(feet.feet.any((f) => f.locked), isFalse);
    },
  );
}

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:game_animation_3d/game_animation_3d.dart';
import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

Joint3D joint(double x, double y) => Joint3D(position: Vector3(x, y, 0));
final floor = BoneCollider3D.plane(Vector3.zero(), Vector3(0, 1, 0));

void main() {
  late Skeleton3D s;
  late Pose3D rest;
  setUp(() {
    s = Skeleton3D({'a': null, 'b': 'a', 'c': 'b'});
    rest = Pose3D({'a': joint(0, 2), 'b': joint(1, 0), 'c': joint(1, 0)});
  });
  test('timed modifiers run after masks and IK with actual elapsed time', () {
    final times = <double>[];
    final graph = AnimationGraph3D(
      rest,
      [],
      modifiers: [
        (p) {
          p['a'].position.x = 5;
        },
      ],
      timedModifiers: [
        (p, dt) {
          times.add(dt);
          p['a'].position.x += 2;
        },
      ],
    )..sampleInterval = .1;
    expect(graph.advance(.01)!['a'].position.x, 7);
    expect(graph.advance(.03), isNull);
    expect(graph.advance(.04), isNull);
    expect(graph.advance(.05)!['a'].position.x, 7);
    graph.advance(.02, force: true);
    expect(times.length, 3);
    expect(times[1], closeTo(.12, 1e-8));
    expect(times[2], closeTo(.02, 1e-8));
  });
  test('spring responds to movement, preserves links, settles and resets', () {
    final spring = DynamicBone3D(
      s,
      chain: s.joints,
      gravity: Vector3.zero(),
      maxAngle: .45,
    );
    final graph = AnimationGraph3D(rest, [], timedModifiers: [spring.step]);
    Vector3 tip(double dt) => s.world(graph.advance(dt)!).position('c');
    final start = tip(0);
    s.origin.y = 1;
    final lag = tip(1 / 60);
    expect(lag.y, lessThan(start.y + .9));
    expect(lag.y, greaterThanOrEqualTo(3 - 2 * math.sin(.45) - .001));
    expect(tip(0).distanceTo(lag), lessThan(.0001));
    for (var i = 0; i < 200; i++) {
      final w = s.world(graph.advance(1 / 60)!);
      expect(w.position('b').distanceTo(w.position('c')), closeTo(1, 1e-5));
    }
    expect(tip(0).y, closeTo(3, .002));
    s.origin.y = 50;
    spring.reset();
    expect(tip(0).y, closeTo(52, .0001));
    expect(tip(5).length.isFinite, isTrue);
  });
  test(
    'gravity, attached sphere, capsule and floor produce bounded contact',
    () {
      s.origin.setValues(5, 0, 0);
      final shapes = [
        BoneCollider3D.sphere(Vector3(1, -.16, 0), .24, joint: 'a'),
        BoneCollider3D.capsule(
          Vector3(1, -.16, -1),
          Vector3(1, -.16, 1),
          .24,
          joint: 'a',
        ),
        BoneCollider3D.plane(Vector3(0, .05, 0), Vector3(0, 1, 0), joint: 'a'),
      ];
      for (final shape in shapes) {
        final spring = SpringBone3D(
          s,
          chain: ['a', 'b'],
          radius: .05,
          colliders: [shape],
        );
        final graph = AnimationGraph3D(rest, [], timedModifiers: [spring.step]);
        for (var i = 0; i < 60; i++) {
          final w = s.world(graph.advance(1 / 60)!);
          final b = w.position('b');
          expect(b.y, greaterThanOrEqualTo(2.099));
          expect(b.distanceTo(w.position('a')), closeTo(1, 1e-5));
        }
      }
    },
  );
  test('ragdoll falls, honours floor and joint limits, then blends out', () {
    final rag = Ragdoll3D(
      s,
      root: 'a',
      colliders: [floor],
      radius: .08,
      limits: {'b': .4},
    );
    rag.impulse('c', Vector3(0, -2, 1));
    final graph = AnimationGraph3D(rest, [], timedModifiers: [rag.step]);
    expect(s.world(graph.advance(.1)!).position('c').z, greaterThan(.04));
    for (var i = 0; i < 120; i++) {
      final p = graph.advance(1 / 60)!;
      final w = s.world(p);
      for (final n in s.joints) {
        expect(w.position(n).y, greaterThanOrEqualTo(.0799));
      }
      expect(w.position('a').distanceTo(w.position('b')), closeTo(1, 1e-5));
      expect(w.position('c').distanceTo(w.position('b')), closeTo(1, 1e-5));
      expect(
        p['b'].rotation.w.abs(),
        greaterThanOrEqualTo(math.cos(.2) - .0001),
      );
    }
    final y = graph.advance(0)!['a'].position.y;
    expect(y, lessThan(.3));
    rag.weight = .5;
    expect(graph.advance(0)!['a'].position.y, closeTo((y + 2) / 2, 1e-5));
    rag.weight = 0;
    expect(graph.advance(0)!['a'].position.y, 2);
    rag.weight = 1;
    expect(graph.advance(0)!['c'].rotation.w, 1);
    expect(graph.advance(0)!['a'].position.y, 2);
  });
  test('30, 60 and 120 Hz produce the same fixed-step motion', () {
    for (final ragdoll in [false, true]) {
      Vector3 run(int hz) {
        final modifier = ragdoll
            ? Ragdoll3D(s, root: 'a', colliders: [floor]).step
            : SpringBone3D(s, chain: s.joints).step;
        final graph = AnimationGraph3D(rest, [], timedModifiers: [modifier]);
        for (var i = 0; i < hz; i++) {
          graph.advance(1 / hz);
        }
        return s.world(graph.advance(0)!).position('c');
      }

      final ref = run(120);
      expect(ref.y, lessThan(1.98));
      expect(run(30).distanceTo(ref), lessThan(.001));
      expect(run(60).distanceTo(ref), lessThan(.001));
    }
  });
  test('impulses use world coordinates, masses and independent state', () {
    final p = rest.copy();
    s.orientation.setFrom(Quaternion.axisAngle(Vector3(0, 0, 1), math.pi / 2));
    final initial = s.world(rest).position('a');
    final rag = Ragdoll3D(
      s,
      root: 'a',
      gravity: Vector3.zero(),
      damping: 0,
      masses: {'a': 2},
    );
    rag.impulse('a', Vector3(2, 0, 0));
    rag.impulse('b', Vector3(1, 0, 0));
    rag.impulse('c', Vector3(1, 0, 0));
    rag.step(p, .1);
    expect(s.world(p).position('a').x, closeTo(initial.x + .1, .0001));
    final other = rest.copy();
    Ragdoll3D(s, root: 'a', gravity: Vector3.zero()).step(other, .1);
    expect(s.world(other).position('a').distanceTo(initial), lessThan(.0001));
    rag.reset();
    rag.step(other, 0);
    expect(s.world(other).position('a').distanceTo(initial), lessThan(.0001));
  });
  test('invalid inputs are rejected without advancing simulation', () {
    expect(
      () => Ragdoll3D(s, root: 'a', masses: {'a': 0}),
      throwsArgumentError,
    );
    expect(
      () => SpringBone3D(s, chain: s.joints, stiffness: double.infinity),
      throwsArgumentError,
    );
    expect(
      () => BoneCollider3D.plane(Vector3.zero(), Vector3.zero()),
      throwsArgumentError,
    );
    expect(
      () => SpringBone3D(s, chain: s.joints).step(rest, -.1),
      throwsArgumentError,
    );
    expect(
      () => Ragdoll3D(s, root: 'a').impulse('unknown', Vector3.zero()),
      throwsArgumentError,
    );
  });
}

import 'dart:math';
import 'dart:ui';

import 'package:apidemo/shrineShell/models/hakurei_shrine/model.dart';
import 'package:apidemo/shrineShell/puzzle/audio/score.dart';
import 'package:apidemo/shrineShell/puzzle/board.dart';
import 'package:apidemo/shrineShell/puzzle/cut.dart';
import 'package:apidemo/shrineShell/puzzle/geometry.dart';
import 'package:flutter_test/flutter_test.dart';

double area(Face f) => (f.b.p - f.a.p).cross(f.c.p - f.a.p).length / 2;
void main() {
  final model = HakureiShrine();
  test(
    'real shrine: ten nonempty pieces, exact seams and arbitrary merges',
    () {
      final source = model.generate();
      final pieces = SurfaceCutter(model.field).run(source);
      expect(pieces.parts, hasLength(10));
      expect(pieces.parts.every((p) => p.faces.isNotEmpty), isTrue);
      expect(
        pieces.links.map((s) => (s.a, s.b)).toSet().length,
        pieces.links.length,
      );
      final surfaceArea = source.fold<double>(0, (a, f) => a + area(f));
      final outputArea = pieces.parts
          .expand((e) => e.faces)
          .fold<double>(0, (a, f) => a + area(f));
      expect(outputArea, closeTo(surfaceArea, .025));
      expect(pieces.parts[0].low.y, greaterThan(2));
      expect(pieces.parts[1].low.y, greaterThan(2));
      final board = Board(pieces), random = Random(922);
      const size = Size(1360, 840);
      for (int i = 0; i < 10; i++) {
        for (int j = 0; j < 10; j++) {
          if (i == j) continue;
          board.scatter(size, random);
          final g = board.groups.firstWhere((g) => g.ids.first == i);
          final t = board.groups.firstWhere((g) => g.ids.first == j);
          for (final k in board.groups) {
            k.pose.at = Offset(k.ids.first * 50, 0);
          }
          g.pose.at = t.pose.project(g.pose.pivot);
          final allowed = pieces.links.any(
            (s) => s.a == i && s.b == j || s.a == j && s.b == i,
          );
          final choice = board.nearest(g)!;
          expect(
            choice.target == t && choice.distance < .0001,
            allowed,
            reason: '$i → $j',
          );
        }
      }
      for (int k = 0; k < 100; k++) {
        board.scatter(size, random);
        for (int n = 1; n <= 9; n++) {
          final moving = board.groups[random.nextInt(board.groups.length)];
          final snap = board.nearest(moving)!;
          final joined = board.merge(snap, moving.pose);
          expect(board.joins, n);
          for (final p in pieces.parts) {
            expect(
              (snap.target.pose.project(p.center) -
                      joined.pose.project(p.center))
                  .distance,
              lessThan(.0001),
            );
          }
          joined.pose
            ..yaw += random.nextDouble() * 5
            ..pitch -= random.nextDouble() * 2
            ..at += const Offset(35, -16);
        }
        expect(board.groups.single.ids.toSet(), hasLength(10));
        for (int i = 8; i >= 0; i--) {
          board.undo();
          expect(board.joins, i);
          expect(board.groups, hasLength(10 - i));
          expect(board.groups.expand((e) => e.ids).toSet(), hasLength(10));
        }
      }
    },
  );
  test(
    'cuts preserve material coordinates and produce no caps on a single sheet',
    () {
      final flat = Builder3D()..plane(0, .12, 0, 18, 18, 0xffffff, Ink.moss);
      final pieces = SurfaceCutter(
        (p) => [(p.x + 3) * (p.x + 3), (p.x - 3) * (p.x - 3)],
      ).run(flat.faces);
      for (final f in pieces.parts.expand((e) => e.faces)) {
        for (final v in [f.a, f.b, f.c]) {
          if ((v.u - (.008 + .984 * (v.p.z / 18 + .5)) / 3).abs() > .00001 ||
              (v.p.y - .12).abs() > .000001) {
            fail('UV or height changed');
          }
        }
      }
    },
  );
  test('layer thresholds, unmuted stems and nine connector sounds', () {
    expect(List.generate(10, stageFor), [0, 0, 1, 1, 2, 2, 2, 3, 3, 4]);
    final score = Score();
    for (int i = 0; i < 5; i++) {
      final buffer = score.stem(i);
      expect(buffer.length, Score.samples);
      expect(buffer.reduce(max), inInclusiveRange(.02, .9));
    }
    for (int i = 0; i <= 9; i++) {
      expect(score.effect(i).reduce(max), greaterThan(.02));
    }
  });
}

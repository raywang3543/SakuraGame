import 'dart:math';
import 'dart:ui';

import 'package:apidemo/shrineShell/models/autumn_treetop_bookstore/model.dart';
import 'package:apidemo/shrineShell/models/planetary_engine_diorama/model.dart';
import 'package:apidemo/shrineShell/models/north_pole_village/model.dart';
import 'package:apidemo/shrineShell/models/abbey_at_vespers/model.dart';
import 'package:apidemo/shrineShell/models/bakery_window_treats/model.dart';
import 'package:apidemo/shrineShell/models/the_last_carriage/model.dart';
import 'package:apidemo/shrineShell/models/haunted_victorian_mansion/model.dart';
import 'package:apidemo/shrineShell/models/resin_harbor/model.dart';
import 'package:apidemo/shrineShell/puzzle/board.dart';
import 'package:apidemo/shrineShell/puzzle/cut.dart';
import 'package:apidemo/shrineShell/puzzle/diorama.dart';
import 'package:apidemo/shrineShell/puzzle/pose.dart';
import 'package:flutter_test/flutter_test.dart';

double _area(Face f) => (f.b.p - f.a.p).cross(f.c.p - f.a.p).length * .5;

void main() {
  const models = <Diorama>[
    AutumnTreetopBookstore(),
    PlanetaryEngineDiorama(),
    NorthPoleVillage(),
    AbbeyAtVespers(),
    BakeryWindowTreats(),
    TheLastCarriage(),
    HauntedVictorianMansion(),
    ResinHarbor(),
  ];
  for (final model in models) {
    group(model.name, () {
      late List<Face> faces;
      setUpAll(() {
        faces = model.generate();
      });

      test('regenerates the same nondegenerate surfaces', () {
        final again = model.generate();
        expect(again, hasLength(faces.length));
        expect(
          faces.indexed.every((pair) {
            final (i, f) = pair;
            final g = again[i], a = _area(f);
            return a > 0 &&
                a.isFinite &&
                f.a.p == g.a.p &&
                f.b.p == g.b.p &&
                f.c.p == g.c.p &&
                f.foot == g.foot &&
                f.color == g.color;
          }),
          isTrue,
        );
      });
      test('preserves surface area and supports nine free joins and undos', () {
        final pieces = SurfaceCutter(model.field).run(faces);
        expect(pieces.parts, hasLength(10));
        expect(pieces.parts.every((p) => p.faces.isNotEmpty), isTrue);
        final before = faces.fold<double>(0, (sum, f) => sum + _area(f));
        final after = pieces.parts
            .expand((p) => p.faces)
            .fold<double>(0, (sum, f) => sum + _area(f));
        expect(after, closeTo(before, before * 1e-6));

        final board = Board(pieces), rng = Random(73);
        for (final viewport in const [Size(1360, 840), Size(390, 844)]) {
          for (int trial = 0; trial < 10; trial++) {
            board.scatter(viewport, rng);
            for (int i = 0; i < 9; i++) {
              final group = board.groups[rng.nextInt(board.groups.length)];
              final match = board.nearest(group);
              expect(match, isNotNull);
              board.merge(match!, group.pose);
            }
            expect(board.groups.single.ids.toSet(), hasLength(10));
            for (int i = 0; i < 9; i++) {
              board.undo();
            }
            expect(board.groups, hasLength(10));
            expect(board.groups.every((g) => g.ids.length == 1), isTrue);
          }
        }
      });
      test('all three reference frames contain every vertex', () {
        expect(model.cameras, hasLength(3));
        expect(
          model.cameras.map((a) => (a.yaw, a.pitch)).toSet(),
          hasLength(3),
        );
        for (final angle in model.cameras) {
          final pose = Pose(V(0, 2.14, 0), Offset.zero, angle.yaw, angle.pitch);
          final bounds = Rect.fromCenter(
            center: Offset.zero,
            width: angle.span * 1.4,
            height: angle.span,
          );
          expect(
            faces.every(
              (f) => [
                f.a,
                f.b,
                f.c,
              ].every((v) => bounds.contains(pose.project(v.p))),
            ),
            isTrue,
            reason: angle.label,
          );
        }
      });
    });
  }
}

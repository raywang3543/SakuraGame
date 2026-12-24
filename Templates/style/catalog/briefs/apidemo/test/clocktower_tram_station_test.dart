import 'dart:math';
import 'dart:ui';

import 'package:apidemo/shrineShell/models/clocktower_tram_station/model.dart';
import 'package:apidemo/shrineShell/puzzle/board.dart';
import 'package:apidemo/shrineShell/puzzle/cut.dart';
import 'package:apidemo/shrineShell/puzzle/geometry.dart';
import 'package:apidemo/shrineShell/puzzle/pose.dart';
import 'package:flutter_test/flutter_test.dart';

double _area(Face f) => (f.b.p - f.a.p).cross(f.c.p - f.a.p).length * .5;

void main() {
  test(
    'station uses the shared ten-piece cutter and connects at every stop',
    () {
      for (final t in [0.0, 12.0, 27.0]) {
        final model = ClocktowerTramStation(elapsedSeconds: t);
        final faces = model.generate();
        expect(faces.every((f) => _area(f) > 0 && _area(f).isFinite), isTrue);
        final pieces = SurfaceCutter(model.field).run(faces);
        expect(pieces.parts, hasLength(10));
        expect(pieces.parts.every((p) => p.faces.isNotEmpty), isTrue);
        final before = faces.fold<double>(0, (v, f) => v + _area(f));
        final after = pieces.parts
            .expand((p) => p.faces)
            .fold<double>(0, (v, f) => v + _area(f));
        expect(after, closeTo(before, before * 1e-6));

        // The tram has one shared pin at wheel level, even on the curve.
        final carPieces = pieces.parts.where(
          (p) => p.faces.any((f) => f.foot != null && f.color == 0xff6258),
        );
        expect(carPieces, hasLength(1));
        final board = Board(pieces), random = Random(73);
        for (int trial = 0; trial < 20; trial++) {
          board.scatter(const Size(1360, 840), random);
          while (board.groups.length > 1) {
            final group = board.groups[random.nextInt(board.groups.length)];
            final match = board.nearest(group);
            expect(match, isNotNull);
            board.merge(match!, group.pose);
          }
          expect(board.groups.single.ids.toSet(), hasLength(10));
          for (int i = 0; i < 9; i++) {
            board.undo();
          }
          expect(board.groups, hasLength(10));
        }
      }
    },
  );

  test('reference cameras contain the spire and every corner of the base', () {
    const model = ClocktowerTramStation();
    final faces = model.generate();
    expect(model.cameras.map((v) => v.label).toSet(), hasLength(3));
    for (final camera in model.cameras) {
      final pose = Pose(V(0, 2.14, 0), Offset.zero, camera.yaw, camera.pitch);
      final bounds = Rect.fromCenter(
        center: Offset.zero,
        width: camera.span * 1.4,
        height: camera.span,
      );
      expect(
        faces.every(
          (face) => [
            face.a,
            face.b,
            face.c,
          ].every((v) => bounds.contains(pose.project(v.p))),
        ),
        isTrue,
        reason: camera.label,
      );
    }
  });
}

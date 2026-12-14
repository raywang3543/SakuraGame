import 'package:apidemo/qingchengRain/geometry.dart';
import 'package:apidemo/qingchengRain/trail.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('A retreating stream leaves a low shoulder beside the bamboo walk', () {
    for (int i = 0; i < 260; i++) {
      final p = Trail(reach + i * .1);
      for (double d = 1; d < p.creek - p.radius; d += .1) {
        expect(p.ground(d) - p.y, lessThan(.45), reason: '${p.s} at $d');
      }
    }
  });
  test(
    'Banks, walk and river join on either side of a reach including wrap',
    () {
      for (int i = -2; i <= itinerary.length + 1; i++) {
        final left = Trail(i * reach - .000001), right = Trail(i * reach);
        expect(left.y, closeTo(right.y, .0001));
        expect(left.creek, closeTo(right.creek, .0001));
        expect(left.water, closeTo(right.water, .0001));
        expect(left.radius, closeTo(right.radius, .0001));
        for (final offset in [-6.0, -1.0, 0.0, 1.0, 6.0]) {
          expect(left.ground(offset), closeTo(right.ground(offset), .0001));
        }
      }
    },
  );
  test('The deck stays over water and above the ground along the walk', () {
    for (int i = 0; i < itinerary.length * 260; i++) {
      final p = Trail(i * .1);
      expect(p.y - p.water, greaterThan(.10), reason: '${p.kind} at ${p.s}');
      expect(p.y - p.ground(0), greaterThan(.1));
    }
  });
  test('Hold and tour can stop, turns and sidesteps stay bounded', () {
    final w = Walk()..hold = true;
    for (int i = 0; i < 60; i++) {
      w.tick(1 / 60);
    }
    expect(w.station, closeTo(start + 1.56, .001));
    w.hold = false;
    final stopped = w.station;
    w.tick(.1);
    expect(w.station, stopped);
    w.turn(0, 2);
    expect(w.pitch, lessThan(1.56));
    for (int i = 0; i < 60; i++) {
      w.tick(.1, sideways: 1);
    }
    expect(w.lateral.abs(), lessThan(Trail(w.station).half));
    w.auto = true;
    for (int i = 0; i < 2600; i++) {
      w.tick(.1);
    }
    expect(w.station, greaterThan(itinerary.length * reach));
    expect(w.sight.length, closeTo(1, .0001));
  });
  test(
    'Weather retargets from the displayed state and reaches each preset',
    () {
      final w = Walk()
        ..select(Weather.rain)
        ..tick(2);
      final partial = w.climate.w;
      expect(partial, inExclusiveRange(0, 1));
      w.select(Weather.fog);
      expect(w.climate.w, partial);
      for (final weather in Weather.values) {
        w.select(weather);
        for (int i = 0; i < 48; i++) {
          w.tick(.1);
        }
        expect(w.climate, weather.parameters);
      }
    },
  );
  test(
    'Mesh buffers agree on vertex counts and all triangle indices are valid',
    () {
      for (final i in [-1, 0, 2, 4, 7, 9, 10]) {
        for (final b in ReachBuilder(i).build()) {
          final n = b.pos.length ~/ 3;
          expect(b.norm.length, 3 * n);
          expect(b.uv.length, 2 * n);
          expect(b.attr.length, 2 * n);
          expect(b.rgb.length, 4 * n);
          expect(b.idx.length % 3, 0);
          expect(b.idx.every((k) => k < n), isTrue);
          expect(b.pos.every((x) => x.isFinite), isTrue);
          expect(b.norm.every((x) => x.isFinite), isTrue);
        }
      }
    },
  );
}

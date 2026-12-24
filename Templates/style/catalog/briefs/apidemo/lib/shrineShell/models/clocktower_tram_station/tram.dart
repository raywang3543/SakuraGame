part of 'model.dart';

extension _Tram on _Station {
  // Same stops, easing and 36-second round trip as the original scene.
  double _distance(double seconds) {
    final t = seconds % 36;
    double travel(double from, double to, double start, double duration) {
      final k = (t - start) / duration;
      return from + (to - from) * k * k * (3 - 2 * k);
    }

    if (t < 4.5) return 10.65;
    if (t < 11.5) return travel(10.65, 20.1, 4.5, 7);
    if (t < 14) return 20.1;
    if (t < 26.5) return travel(20.1, 4.2, 14, 12.5);
    if (t < 29) return 4.2;
    return travel(4.2, 10.65, 29, 7);
  }

  void tram(double seconds) {
    final d = _distance(seconds);
    final front = _rail(d + 1.12, 0, 0), back = _rail(d - 1.12, 0, 0);
    final mid = (front + back) * .5, axis = front - back;
    place(mid.x, 0, mid.z, math.atan2(axis.x, axis.z), () {
      for (final s in _both) {
        final z = s * 1.12;
        box(0, .339, z, 1.14, .215, .82, _iron);
        for (final sz in _both) {
          final y = z + sz * .255;
          rod(V(-.66, .25, y), V(.66, .25, y), .073, _iron);
          for (final side in _both) {
            rod(
              V(side * .5, .25, y),
              V(side * .64, .25, y),
              .219,
              _iron,
              sides: 12,
            );
            rod(V(side * .64, .25, y), V(side * .674, .25, y), .109, 0x837960);
          }
        }
      }
      box(0, .52, 0, 1.38, .14, 3.86, _iron);
      box(0, 1.01, 0, 1.54, .9, 3.36, _jade);
      box(0, .63, 0, 1.57, .11, 3.4, _red);
      box(0, 1.43, 0, 1.58, .055, 3.4, _gold);
      box(0, 1.35, 0, 1.575, .035, 3.4, _cream);
      for (final s in _both) {
        for (int i = -2; i <= 2; i++) {
          box(s * .782, 1, .62 * i, .025, .52, .52, _green);
          box(s * .724, 1.89, .672 * i, .052, .84, .623, 0x687970);
          box(s * .754, 2.112, .672 * i, .021, .298, .587, 0x94a598);
          box(s * .767, 2.101, .672 * i, .028, .045, .633, _wood);
        }
        for (int i = 0; i <= 5; i++) {
          box(s * .735, 1.92, -1.68 + .672 * i, .096, .92, .114, _cream);
        }
        box(s * .777, 1.51, 0, .05, .08, 3.38, _cream);
        box(s * .76, .37, s * 1.42, .18, .056, .62, _wood);
        place(0, 0, 0, s < 0 ? math.pi : 0, cab);
      }
      box(0, 2.31, 0, 1.55, .141, 3.4, _cream);
      box(0, 2.45, 0, 1.68, .14, 3.5, _cream);
      box(0, 2.55, 0, 1.71, .045, 3.49, _pine);
      box(0, 2.614, 0, 1.09, .19, 3.12, _green);
      box(0, 2.75, 0, 1.18, .1, 3.22, _cream);
      box(0, 2.81, 0, .94, .05, 2.94, _ivory);
      for (final s in _both) {
        post(0, 2.83, s * 1.24, .054, .072, .14, _gold);
        box(0, 2.98, s * 1.24, .2, .04, .17, _jade);
      }
      box(0, 2.93, 0, .68, .047, .76, _iron);
      for (final s in _both) {
        for (final k in _both) {
          beam(V(.218 * s, 2.97, 0), V(.218 * s, 3.4, .54 * k), .026, _iron);
          beam(V(.218 * s, 3.4, .54 * k), V(.218 * s, 3.83, 0), .022, _iron);
        }
      }
      box(0, 3.85, 0, 1.08, .036, .066, _iron);
    }, pin: true);
  }

  void cab() {
    void nose(double w, double depth, double y, double height, int color) {
      V point(int i, double h) => V(
        w * .5 * math.sin(i * math.pi / 12),
        h,
        1.68 + depth * math.cos(i * math.pi / 12),
      );
      for (int j = -6; j < 6; j++) {
        final a = point(j, y),
            b = point(j + 1, y),
            c = point(j + 1, y + height),
            d = point(j, y + height);
        quad(a, b, c, d, color);
        tri(V(0, y + height, 1.68), d, c, color);
        tri(V(0, y, 1.68), b, a, color);
      }
    }

    nose(1.54, .54, .56, .9, _jade);
    nose(1.6, .6, .56, .12, _red);
    nose(1.58, .57, 1.41, .055, _gold);
    nose(1.55, .55, 1.463, .067, _cream);
    nose(1.51, .51, 1.53, .7, 0x72847e);
    nose(1.57, .55, 2.23, .15, _cream);
    nose(1.68, .62, 2.38, .14, _cream);
    nose(1.69, .62, 2.52, .043, _green);
    for (final s in _both) {
      box(s * .24, 1.92, 2.15, .085, .92, .09, _cream);
      box(s * .677, 1.92, 1.864, .085, .92, .09, _cream);
      post(s * .805, .78, 1.63, .018, .018, .88, _gold, sides: 6);
      rod(V(.39 * s, 1.235, 2.11), V(.39 * s, 1.235, 2.175), .064, 0xff6258);
    }
    box(0, .26, 2.28, 1.12, .06, .24, _iron);
    for (int i = -4; i <= 4; i++) {
      box(i * .12, .36, 2.36, .03, .24, .03, _iron);
    }
    rod(V(0, 1.02, 2.205), V(0, 1.02, 2.303), .167, _gold, sides: 12);
    rod(V(0, 1.02, 2.303), V(0, 1.02, 2.346), .128, _amber, sides: 12);
    box(0, 2.66, 1.93, .53, .218, .084, _gold);
    panel(0, 2.66, 1.976, .482, .196, _pine);
    // Route 13
    panel(-.07, 2.66, 1.98, .024, .145, _cream);
    panel(.094, 2.66, 1.98, .021, .145, _cream);
    for (final h in [-.063, 0.0, .063]) {
      panel(.06, 2.66 + h, 1.982, .086, .018, _cream);
    }
  }
}

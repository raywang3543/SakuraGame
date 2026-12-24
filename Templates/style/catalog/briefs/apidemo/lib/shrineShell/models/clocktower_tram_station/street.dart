part of 'model.dart';

extension _Street on _Station {
  void street() {
    place(3.08, 0, -1.56, math.pi * .24, phoneBox, pin: true);
    place(3.92, 0, .44, math.pi * .26, () {
      post(0, 0, 0, .105, .067, .32, _pine);
      post(0, .3, 0, .044, .034, 2.27, _jade);
      rod(V(0, 2.46, -.04), V(0, 2.46, .056), .332, _gold, sides: 16);
      rod(V(0, 2.46, .056), V(0, 2.46, .072), .285, _green, sides: 16);
      panel(0, 2.48, .074, .275, .19, _cream);
      box(0, 1.36, 0, .426, .569, .101, _pine);
      panel(0, 1.36, .054, .368, .504, _cream);
      for (int j = 0; j < 6; j++) {
        panel(0, 1.2 + .06 * j, .063, .288, .022, _green);
      }
    }, pin: true);
    place(1.64, 0, -3.02, 0, () {
      for (final s in _both) {
        box(.57 * s, .22, 0, .067, .44, .34, _iron);
        box(.57 * s, .625, -.185, .05, .53, .05, _iron);
      }
      for (int j = 0; j < 3; j++) {
        box(0, .47, j * .13 - .13, 1.46, .064, .116, _wood);
        box(0, .586 + j * .132, -.18, 1.46, .11, .066, _wood);
      }
    }, pin: true);
    for (final (x, z, angle, twin) in const [
      (7.42, 1.55, -.08, true),
      (1.55, 7.42, .42, true),
      (-6.92, 4.52, 0.0, false),
      (4.52, -6.82, .5, false),
    ]) {
      place(x, 0, z, angle * math.pi, () => lamp(twin), pin: true);
    }
    for (final (x, z, a) in const [
      (-2.42, 1.28, 0.0),
      (-2.42, 2.86, .33),
      (-.78, 2.38, 1.2),
      (-5.18, 4.24, .6),
    ]) {
      place(x, 0, z, a, cafeTable, pin: true);
    }
    place(-3.32, 0, 3.8, .22 * math.pi, () {
      for (final s in _both) {
        beam(V(.265 * s, 0, .217), V(.265 * s, .94, 0), .032, _wood);
        beam(V(.265 * s, 0, -.217), V(.265 * s, .94, 0), .032, _wood);
      }
      box(0, .54, .09, .55, .73, .05, _wood);
      panel(0, .54, .121, .47, .64, _pine);
      for (int i = 0; i < 5; i++) {
        panel(0, .61 - i * .066, .13, .29, .017, _cream);
      }
      panel(0, .731, .13, .178, .045, _gold);
    }, pin: true);
    fence(10.62, 24, 66, .7);
    fence(7.7, 60, 87, .66);
    for (final (x, z, a, length) in const [
      (4.74, -3.55, _quarter, 2.55),
      (-7.52, 4.74, 0.0, 1.75),
    ]) {
      place(x, 0, z, a, () {
        for (final h in [.09, .59, .68]) {
          box(0, h, 0, length, .032, .032, _iron);
        }
        for (double u = -length / 2; u <= length / 2; u += .155) {
          box(u, .337, 0, .028, .665, .028, _iron);
        }
      });
    }
    for (final (x, z, scale, color, tall) in const [
      (.6, .6, 1.05, _stone, true),
      (-3.5, .44, .8, _stone, true),
      (.44, -3.5, .8, _stone, true),
      (-3.44, 2.1, .92, _ridge, false),
      (-3.44, 3.16, 1.0, _jade, true),
      (.94, 3.24, 1.05, _ridge, false),
      (-2.68, 4.34, .96, _jade, false),
      (2.38, -2.26, .95, _ridge, false),
      (3.92, -2.52, 1.05, _jade, true),
      (.64, -3.38, .92, _stone, false),
      (5.42, 6.72, 1.18, _ridge, false),
      (6.72, 5.02, 1.12, _jade, true),
      (7.05, 7.08, 1.25, _stone, true),
      (-6.92, 3.74, 1.0, _ridge, false),
      (3.74, -6.92, 1.0, _ridge, false),
    ]) {
      place(x, 0, z, x + z, () => planter(scale, color, tall), pin: true);
    }
    for (final (x, z) in const [
      (1.45, 4.18),
      (2.68, 3.12),
      (3.52, 2.02),
      (4.46, 6.72),
      (6.72, 4.12),
    ]) {
      post(x, 0, z, .096, .062, .45, _green);
      post(x, .45, z, .069, .054, .095, _gold);
    }
  }

  void phoneBox() {
    box(0, .05, 0, 1.1, .1, 1.1, _shadow);
    box(0, .356, 0, 1, .516, 1, _jade);
    for (int i = 0; i < 4; i++) {
      place(0, 0, 0, i * _quarter, () {
        box(.42, 1.24, .42, .12, 2.08, .12, _green);
        panel(0, 1.37, .42, .83, 1.53, 0x818d74);
        panel(0, 1.977, .425, .83, .254, 0xc7bc86);
        for (final x in [-.14, .14]) {
          box(x, 1.38, .445, .032, 1.55, .04, _jade);
        }
        for (int j = 0; j < 6; j++) {
          box(0, .624 + j * .305, .445, .86, .034, .04, _jade);
        }
        if (i == 0) {
          post(.306, 1, .5, .018, .018, .266, _gold);
        }
        box(0, 2.25, .45, .86, .21, .08, _green);
        panel(0, 2.25, .495, .68, .117, _amber);
      });
    }
    box(0, 2.4, 0, 1.07, .1, 1.07, _gold);
    box(0, 2.48, 0, 1.12, .1, 1.12, _pine);
    post(0, 2.53, 0, .77, .185, .235, _jade, sides: 4, angle: math.pi / 4);
    lump(0, 2.8, 0, .093, .107, .093, _gold);
  }

  void fence(double r, double start, double end, double h) {
    final n = ((end - start) * math.pi / 180 * r / .15).round();
    V at(int i, double y) {
      final a = (start + (end - start) * i / n) * math.pi / 180;
      return V(-3 + r * math.cos(a), y, -3 + r * math.sin(a));
    }

    for (int j = 0; j <= n; j++) {
      final main = j % 12 == 0 || j == n;
      beam(at(j, 0), at(j, h), main ? .038 : .015, _iron);
      if (main) {
        final p = at(j, h);
        lump(p.x, p.y, p.z, .051, .063, .051, _gold, n: 4);
      }
      if (j > 0) {
        for (final y in [.1, h - .102, h]) {
          beam(at(j - 1, y), at(j, y), .016, _iron);
        }
      }
    }
  }

  void lamp(bool twin) {
    post(0, 0, 0, .16, .113, .25, _iron);
    post(0, .25, 0, .11, .061, .62, _green);
    post(0, .87, 0, .059, .039, 2.55, _pine);
    post(0, 3.405, 0, .083, 0, .31, _gold);
    for (final x in twin ? _both : [1.0]) {
      beam(V(0, 2.85, 0), V(.442 * x, 3.39, 0), .032, _pine);
      box(.25 * x, 3.4, 0, .63, .052, .052, _iron);
      post(.46 * x, 2.97, 0, .102, .151, .305, _amber, sides: 6);
      post(.46 * x, 3.275, 0, .213, 0, .18, _green, sides: 6);
      post(.46 * x, 2.925, 0, .074, .139, .051, _gold);
    }
  }

  void cafeTable() {
    post(0, 0, 0, .155, .112, .056, _iron);
    post(0, .056, 0, .035, .042, .63, _iron);
    post(0, .671, 0, .387, .394, .06, _cream, sides: 16);
    for (final s in _both) {
      post(.17 * s, .73, 0, .042, .066, .088, _ivory);
      post(.62 * s, .397, 0, .166, .166, .067, _wood);
      for (final side in _both) {
        for (final d in _both) {
          beam(
            V(s * .62 + side * .124, 0, d * .124),
            V(s * .62 + side * .093, .414, d * .093),
            .02,
            _iron,
          );
        }
        beam(
          V(.754 * s, .414, .104 * side),
          V(.794 * s, .85, .134 * side),
          .021,
          _iron,
        );
      }
      box(.8 * s, .813, 0, .048, .103, .32, _wood);
    }
  }

  void planter(double s, int color, bool tall) {
    post(0, 0, 0, .156 * s, .235 * s, .39 * s, color);
    post(0, .365 * s, 0, .258 * s, .256 * s, .076 * s, color);
    post(0, .438 * s, 0, .216 * s, .215 * s, .012 * s, 0x503924);
    if (tall) {
      post(0, .44 * s, 0, .043, .037, .425 * s, _wood);
      lump(0, .913 * s, 0, .302 * s, .39 * s, .302 * s, 0x396c43);
    }
    for (int i = 0; i < 7; i++) {
      final a = i * _tau / 7;
      final x = .167 * s * math.sin(a), z = .167 * s * math.cos(a);
      final y = (tall ? .913 : .569) * s + math.sin(a * 2) * .084;
      lump(
        x,
        y,
        z,
        .146 * s,
        .18 * s,
        .154 * s,
        i.isEven ? 0x447d53 : 0x679d65,
        n: 5,
      );
      if (!tall || i.isEven) {
        lump(
          x * 1.26,
          y + .13 * s,
          z * 1.26,
          .086 * s,
          .09 * s,
          .086 * s,
          const [0xd34c44, 0xf1c25a, 0xfbf0d9][i % 3],
          n: 4,
        );
      }
    }
  }
}

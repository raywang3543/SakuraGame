part of 'model.dart';

double _height(double x, double z) {
  final f = max(0.0, x.abs() - 3.5),
      a = max(0.0, z - 2.4),
      back = max(0.0, -z - 2);
  final rough =
      (sin(x * 1.36 + z * .56) * .085 +
          cos(z * .83 - x * .51) * .11 +
          sin(x * .39 - z * .65) * .16) *
      min(1.0, (f + a + back) * .38);
  return .04 - .20 * f - .22 * a - .35 * back - .018 * f * f + rough;
}

void _yard(Workshop b) {
  V point(int i, int j) {
    final x = (i - 18) * .48, z = (j - 12) * .49;
    return V(x, _height(x, z), z);
  }

  for (int i = 0; i < 36; i++) {
    for (int j = 0; j < 25; j++) {
      final a = point(i, j);
      b.quad(
        a,
        point(i, j + 1),
        point(i + 1, j + 1),
        point(i + 1, j),
        (a.x - .4).abs() < 1.1 && j > 18 ? 0x655a4b : 0x334539,
        Ink.moss,
      );
    }
  }
  final rng = Random(93);
  // Broken gravestones, grasses and worn paving follow the original slope.
  for (int i = 0; i < 560; i++) {
    final x = rng.nextDouble() * 16.92 - 8.46,
        z = rng.nextDouble() * 11.9 - 5.7;
    if ((x.abs() < 3.46 && z < 3.05 && z > -2.25) ||
        ((x - .47).abs() < 1.14 && z > 3)) {
      continue;
    }
    final root = V(x, _height(x, z) - .035, z);
    if (i % 9 == 0) {
      b.lump(
        x,
        root.y + .057,
        z,
        .21,
        .148,
        .193,
        i.isEven ? 0x4b5945 : _stone,
        n: 5,
      );
    }
    for (int j = 0; j < 5; j++) {
      final a = root + radial(.104, .0, j * 1.26);
      b.tri(
        a,
        a + V(.063, 0, .034),
        a + V(rng.nextDouble() * .17 - .09, .12 + rng.nextDouble() * .28, .063),
        [0x596443, 0x2c3a30, 0x434c38][j % 3],
      );
    }
  }
  for (int i = 0; i < 6; i++) {
    final z = 4.43 + i * .324;
    for (final s in sides) {
      final x = .41 + s * .419 + .047 * sin(i * 1.46);
      b.box(x, _height(x, z) + .024, z, .77, .077, .30, 0x79726a, Ink.stone);
    }
  }
  for (final (x, z, k) in [
    (-6.4, .38, 1.18),
    (6.15, -.44, 1.08),
    (-7.6, -4.39, .77),
    (7.02, 2.74, .63),
  ]) {
    b.crookedTree(x, _height(x, z), z, k, x.round());
  }
  for (final x in [-7.82, -5.9, -4.91, -3.88, 3.82, 4.55, 5.61, 6.81, 7.84]) {
    for (int j = 0; j < 3; j++) {
      b.post(
        x,
        _height(x, -3.2) + j * .78,
        -3.2,
        .94 - .145 * j,
        3.41 - x.abs() * .083,
        _siding,
        n: 7,
        top: 0,
      );
    }
  }
  for (final (x, z, k) in [
    (-5.4, 3.83, 1.19),
    (-3.44, 3.85, .91),
    (-4.62, 2.54, 1.04),
    (-6.51, 2.10, .92),
    (-6.70, 3.74, 1.20),
    (-2.97, 2.88, .65),
    (5.41, 2.66, .92),
    (4.82, 1.61, .72),
  ]) {
    b.at(
      x,
      _height(x, z),
      z,
      x * .041,
      () {
        b.box(0, .07, 0, .88, .18, .44, _stone);
        b.box(0, .49, 0, .65, .94, .23, 0x78817e, Ink.stone);
        b.ball(0, .93, 0, .326, .28, .116, 0x78817e);
        b.box(0, .84, .131, .043, .3, .033, _ink);
        b.box(0, .88, .139, .19, .04, .028, _ink);
        for (int j = 0; j < 3; j++) {
          b.panel(0, .56 - j * .09, .131, .28 - j * .035, .03, _trim);
        }
      },
      size: k,
      pin: true,
    );
  }
  for (final (x, z, u, v, n) in [
    (-7.5, 4.52, -2.18, 4.92, 25),
    (2.64, 4.55, 6.95, 3.48, 20),
  ]) {
    V p(int i, double h) {
      final a = x + (u - x) * i / n, t = z + (v - z) * i / n;
      return V(a, _height(a, t) + h, t);
    }

    for (int i = 0; i <= n; i++) {
      final a = p(i, 0);
      if (i == 0 || i == n) {
        b.box(a.x, a.y + .54, a.z, .37, 1.07, .37, _stone, Ink.stone);
        b.ball(a.x, a.y + 1.16, a.z, .19, .19, .19, _trim);
      } else {
        b.post(a.x, a.y, a.z, .029, .92, _ink, n: 4);
        b.post(a.x, a.y + .85, a.z, .062, .21, _ink, n: 4, top: 0);
      }
      if (i < n) {
        for (final h in [.29, .74]) {
          b.beam(p(i, h), p(i + 1, h), .031, _ink);
        }
      }
    }
  }
  for (final (x, z, r) in [
    (-.58, 3.04, .35),
    (-1.08, 2.95, .225),
    (2.27, 3.13, .39),
    (1.56, 4.05, .29),
    (1.94, 3.99, .17),
  ]) {
    b.pumpkin(x, z < 3.2 ? .622 : _height(x, z), z, r, .22);
  }
  for (final (x, z) in [(-.62, 4.38), (2.16, 5.13)]) {
    final y = _height(x, z);
    b.post(x, y, z, .078, .89, _ink);
    b.post(x, y + .87, z, .141, .34, _light, n: 5);
    b.post(x, y + 1.21, z, .185, .17, _ink, n: 5, top: 0);
  }
  b.at(
    -4.47,
    6.10,
    .88,
    .18,
    () {
      const mint = 0xa3e3de;
      b.ball(0, .27, 0, .28, .31, .24, mint);
      b.lathe(0, 0, 0, [
        (0, -.52),
        (.33, -.42),
        (.206, -.14),
        (.21, .14),
        (0, .21),
      ], mint);
      for (final s in sides) {
        b.ball(s * .094, .261, .228, .043, .083, .041, _ink);
        b.beam(
          V(s * .15, .06, 0),
          V(s * .48, .13 + s * .19, 0),
          .068,
          mint,
          end: .11,
        );
      }
    },
    pin: true,
    size: 1.11,
  );
}

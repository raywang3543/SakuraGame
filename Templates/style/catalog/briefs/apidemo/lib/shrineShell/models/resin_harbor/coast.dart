part of 'model.dart';

const _shore = <(double, double)>[
  (-6.40, 1.46),
  (-6.03, 1.62),
  (-5.55, 1.35),
  (-5.04, 1.10),
  (-4.5, .67),
  (-4.02, .55),
  (-3.52, .27),
  (-3.02, .10),
  (-2.60, -.14),
  (-2.14, -.38),
  (-1.72, -.48),
  (-1.21, -.68),
  (-.66, -.72),
  (-.20, -.63),
  (.25, -.58),
  (.71, -.58),
  (1.08, -.27),
  (1.64, -.04),
  (2.14, .31),
  (2.65, .47),
  (3.15, .70),
  (3.62, 1.02),
  (4.10, 1.17),
  (4.54, 1.14),
  (4.91, 1.42),
  (5.36, 1.55),
  (5.77, 1.68),
  (6.13, 1.60),
  (6.39, 1.29),
];

double _shoreZ(double x) {
  for (int j = 1; j < _shore.length; j++) {
    final (a, z) = _shore[j - 1];
    final (u, v) = _shore[j];
    if (x <= u) return z + (v - z) * ((x - a) / (u - a)).clamp(0.0, 1.0);
  }
  return _shore.last.$2;
}

double _height(double x, double z) {
  final q = ((_shoreZ(x) - z) / 5.25).clamp(0.0, 1.0);
  final hill = .38 + .85 * exp(-pow((x + 1.8) / 3.3, 2));
  return 1.99 +
      hill * pow(q, .8) +
      .107 * sin(x * .86 + z * .95) +
      .052 * sin(x * 2.3 - z * 1.48);
}

void _coast(Workshop b) {
  final rng = Random(840);
  // Layer the cast block from the sandy bottom to the teal waterline.
  const band = [
    (.073, 0xe7d6a6),
    (.24, 0xbad4ba),
    (.61, 0x87c5b3),
    (1.02, 0x57b2a8),
    (1.45, 0x75c8be),
    (_sea, 0xb2e3d1),
  ];
  final loop = <V>[];
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j <= 8; j++) {
      final a = i * quarter + j * pi / 16;
      loop.add(
        V(
          6.41 * (i < 2 ? 1 : -1) + .29 * sin(a),
          0,
          4.36 * (i == 0 || i == 3 ? 1 : -1) + .29 * cos(a),
        ),
      );
    }
  }
  for (int i = 0; i < loop.length; i++) {
    final p = loop[i], q = loop[(i + 1) % loop.length];
    for (int j = 1; j < band.length; j++) {
      final low = V(0, band[j - 1].$1, 0), high = V(0, band[j].$1, 0);
      b.quad(p + low, q + low, q + high, p + high, band[j - 1].$2);
    }
    final low = V(0, .073, 0), top = V(0, _sea, 0);
    b.tri(low, q + low, p + low, 0xd7c596);
    b.tri(top, p + top, q + top, 0x90d3c6);
  }
  for (int i = 0; i < 38; i++) {
    V pt(int u, int v) {
      final x = 12.8 * u / 38 - 6.4, z = -4.44 + (_shoreZ(x) + 4.44) * v / 15;
      return V(x, _height(x, z), z);
    }

    void cliff(V a, V q) {
      b.quad(a, q, V(q.x, 1.68, q.z), V(a.x, 1.68, a.z), 0xb9a782, Ink.stone);
    }

    for (int j = 0; j < 15; j++) {
      final a = pt(i, j),
          q = pt(i + 1, j),
          c = pt(i + 1, j + 1),
          d = pt(i, j + 1);
      b.quad(a, d, c, q, 0xd2bc92, Ink.gravel);
      if (i == 0) {
        cliff(a, d);
      }
      if (i == 37) {
        cliff(q, c);
      }
      if (j == 0) {
        cliff(a, q);
      }
      if (j == 14) {
        cliff(d, c);
      }
    }
  }
  for (int i = 0; i < 122; i++) {
    final x = rng.nextDouble() * 12.34 - 6.17,
        z = _shoreZ(x) + rng.nextDouble() * .85;
    final r = .15 + .24 * rng.nextDouble();
    b.lump(
      x,
      _sea + .22 - (z - _shoreZ(x)) * .38,
      z,
      r * 1.32,
      r,
      r,
      [0xc1ad87, 0xe1cdab, 0xd9ba8a, 0x9e8b69][i % 4],
      n: 6,
    );
  }
  for (int i = 0; i < 340; i++) {
    final x = rng.nextDouble() * 12.97 - 6.49,
        z = rng.nextDouble() * 5.11 - .57;
    if (z < _shoreZ(x)) continue;
    final r = rng.nextDouble() * .18 + .037;
    b.plane(
      x,
      _sea + .003 + i * .00001,
      z,
      r * 2,
      r * .41,
      [0x7bc7b9, 0x65b5ae, 0xbbe7d4, 0x9bd5cc, 0xd8f0d8][i % 5],
    );
  }
  for (final (x, z, y, n, w, run, rise) in [
    (.05, -.61, 1.78, 5, .78, .135, .101),
    (-1.57, -1.63, 2.41, 4, .65, .12, .115),
  ]) {
    for (int j = 0; j < n; j++) {
      b.box(
        x,
        y + j * rise,
        z - j * run,
        w,
        rise + .1,
        run + .01,
        0xe4ceab,
        Ink.stone,
      );
    }
  }
  for (int j = 0; j < 51; j++) {
    final x = rng.nextDouble() * 12.2 - 6.1,
        z = _shoreZ(x) - .21 - rng.nextDouble() * .33;
    if (x.abs() < .48) continue;
    b.lump(
      x,
      _height(x, z) + .09,
      z,
      .16,
      .18,
      .15,
      j.isEven ? 0x6e803c : 0x8f9149,
      n: 5,
    );
  }
  for (final (x, z, size, yaw) in [
    (-5.66, -.13, 1.10, 1.4),
    (-3.64, -3.65, .91, 2.15),
    (5.59, -2.46, 1.22, .25),
    (3.22, .36, .86, .35),
  ]) {
    b.at(
      x,
      _height(x, z),
      z,
      yaw,
      () {
        b.post(0, -.08, 0, .062, 1.39, _wood, n: 6, top: .03);
        for (int i = 0; i < 9; i++) {
          final p = radial(
            .65 * rng.nextDouble(),
            1.33 + rng.nextDouble() * .41,
            i * 2.4,
          );
          b.beam(V(0, .77, 0), p, .034, _wood);
          b.lump(
            p.x,
            p.y,
            p.z,
            .41,
            .24,
            .32,
            [0x465d3e, 0x758741, 0x879544][i % 3],
            n: 7,
          );
        }
      },
      size: size,
      pin: true,
    );
  }
  for (final (x, z, k) in [
    (-3.21, -2.03, 1.06),
    (-5.75, -3.74, .94),
    (.17, -3.81, 1.02),
    (2.92, -2.82, .90),
    (5.71, -.97, .79),
  ]) {
    b.lathe(
      x,
      _height(x, z),
      z,
      [(0, 0), (.16, .21), (.25, .81), (.14, 1.78 * k), (0, 2.14 * k)],
      0x456138,
      n: 7,
    );
  }
}

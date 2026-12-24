part of 'model.dart';

void _woodland(Workshop b) {
  b.lathe(
    0,
    0,
    0,
    [
      (0, -1.79),
      (10.94, -1.79),
      (11.55, -1.73),
      (11.55, -1.45),
      (11.33, -1.37),
      (11.33, -.38),
      (11.43, -.22),
      (11.43, .21),
      (0, .21),
    ],
    0x55363b,
    n: 84,
    aspect: 8.56 / 11.44,
  );
  b.lathe(
    0,
    -1.47,
    0,
    [(11.34, 0), (11.62, 0), (11.62, .08), (11.34, .08)],
    _brass,
    n: 84,
    aspect: .749,
  );
  b.post(0, .21, 0, 11.42, .085, 0x684b44, n: 84, aspect: .748);
  final rng = Random(167);
  for (int i = 0; i < 68; i++) {
    final a = 1.82 + 2.17 * rng.nextDouble(),
        p = _track(a),
        h = .94 + 1.21 * rng.nextDouble();
    b.lump(
      p.x,
      h * .69,
      p.z,
      1.53,
      h,
      1.46,
      [0x655663, 0x56495a, 0x766564, 0x454452][i % 4],
      n: 6,
    );
  }
  for (final a in [1.83, 3.94]) {
    final p = _track(a);
    b.at(p.x, .28, p.z, _heading(a) + (a < 2 ? -quarter : quarter), () {
      b.disc(0, 1.21, .81, 1.15, 0x201b28);
      b.panel(0, .61, .81, 2.31, 1.22, 0x201b28);
      b.wheel(0, 1.21, .88, 1.28, .212, 0x9c7666, sweep: pi);
      for (final s in sides) {
        b.box(s * 1.27, .63, .88, .43, 1.26, .73, 0x967569, Ink.stone);
      }
    });
  }
  for (final (i, (x, z)) in [
    (-9.57, 1.61),
    (-7.09, -2.27),
    (-5.61, -4.26),
    (-2.73, -4.81),
    (-.84, -5.31),
    (6.81, -3.91),
    (7.22, .25),
    (9.74, -1.73),
    (6.47, 2.74),
  ].indexed) {
    b.crookedTree(
      x,
      .284,
      z,
      (i == 8 ? .53 : .86) + rng.nextDouble() * .23,
      31 + i,
      leaves: true,
    );
  }
  for (final (x, z, r) in [
    (-1.82, 7.16, .57),
    (-.16, 7.63, .76),
    (1.56, 7.14, .60),
    (-3.96, 3.54, .245),
    (-3.63, 3.94, .173),
    (1.51, 3.98, .215),
    (6.7, 3.17, .24),
    (-7.29, 1.51, .21),
  ]) {
    b.pumpkin(x, z < 4 && x < 0 && x > -5 ? .76 : .307, z, r, .31);
  }
  // Small pools of firelight along the platform, and leaves on the verge.
  for (final (x, z) in [
    (2.35, 4.15),
    (-4.88, 3.46),
    (7.02, 2.88),
    (-6.97, 2.01),
  ]) {
    b.post(x, .29, z, .051, 1.62, _ink, n: 6);
    b.post(x, 1.88, z, .17, .34, _glow, n: 6);
    b.post(x, 2.21, z, .228, .23, _ink, n: 6, top: 0);
    b.post(x, 1.83, z, .189, .069, _brass, n: 6);
  }
  for (int i = 0; i < 840; i++) {
    final a = rng.nextDouble() * tau, k = .51 + rng.nextDouble() * .47;
    final p = V(11.44 * k * sin(a), .302, 8.56 * k * cos(a));
    b.tri(
      p,
      p + V(.098, .005, .027),
      p + V(.043, .012, .062),
      [0xe57725, 0xb04721, 0xcb7237, 0x925427][i % 4],
    );
  }
  for (final x in [-6.62, 4.37]) {
    for (int i = 0; i < 17; i++) {
      b.post(x + i * .181, .27, 3.54, .038, .83, _ink, n: 4, top: .013);
    }
    for (final y in [.51, .89]) {
      b.box(x + 1.46, y, 3.54, 3.02, .052, .064, _ink);
    }
  }
}

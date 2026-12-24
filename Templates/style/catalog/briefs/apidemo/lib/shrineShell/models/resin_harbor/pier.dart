part of 'model.dart';

void _pier(Workshop b) {
  b.at(.052, 1.839, -.551, -.069, () {
    for (final (x, z, w, d) in [
      (0.0, 1.54, .92, 3.32),
      (1.065, 2.08, 1.28, .70),
    ]) {
      final n = (d / .113).ceil();
      for (int i = 0; i < n; i++) {
        final a = z - d / 2 + (i + .5) * d / n;
        b.box(
          x,
          .09,
          a,
          w,
          .073,
          d / n * .93,
          [0x935031, 0x8a4e2c, 0xb0673b][i % 3],
          Ink.cedar,
        );
        for (final s in sides) {
          b.box(x + (w / 2 - .08) * s, .128, a, .018, .009, .015, _wood);
        }
      }
      for (final s in sides) {
        b.box(x + w * .37 * s, .027, z, .11, .118, d + .05, _wood);
      }
    }
    for (final z in [.13, .92, 1.72, 2.54, 3.11]) {
      b.box(0, .017, z, 1.04, .11, .135, _wood);
      for (final s in sides) {
        b.post(s * .405, -.35, z, .065, .58, _wood, n: 8);
        b.post(s * .405, .23, z, .067, .032, 0xd7bca6, n: 8);
      }
    }
    for (final x in [.70, 1.62]) {
      for (final z in [1.80, 2.38]) {
        b.post(x, -.35, z, .061, .61, _wood, n: 8);
      }
    }
    for (final (x, z) in [(-.17, .79), (.14, .89), (1.04, 2.11)]) {
      b.box(x, .269, z, .28, .28, .29, 0x97522b, Ink.cedar);
      for (final s in sides) {
        b.box(x + s * .11, .269, z, .038, .31, .32, _wood);
      }
      b.beam(
        V(x - .13, .14, z + .15),
        V(x + .13, .39, z + .15),
        .023,
        0xdf9854,
      );
    }
    for (final z in [1.25, 2.88]) {
      b.post(.15, .13, z, .137, .32, 0x93562c);
      for (final h in [.166, .398]) {
        b.post(.15, h, z, .148, .036, 0x483e30);
      }
    }
  });
  _boat(b, -1.03, 1.41, 2.15, .735, -.097, true);
  _boat(b, 1.19, 2.93, 1.18, .464, .47, false);
  b.path(
    [V(-1.11, 1.98, 2.42), V(-.73, 1.81, 2.47), V(-.59, 2.06, 2.51)],
    .014,
    0xe9d5b1,
  );
  b.path(
    [V(.92, 1.89, 2.42), V(.73, 1.79, 2.37), V(.24, 2.06, 2.51)],
    .013,
    0xe9d5b1,
  );
}

void _boat(
  Workshop b,
  double x,
  double z,
  double length,
  double width,
  double yaw,
  bool cabin,
) {
  const ribs = [
    (-.50, .75, .044),
    (-.438, .93, .017),
    (-.323, 1.0, -.006),
    (-.141, .996, -.019),
    (.067, .931, -.021),
    (.238, .790, .002),
    (.364, .552, .047),
    (.462, .244, .111),
    (.50, .012, .144),
  ];
  const section = [
    (-.266, .08),
    (-.195, .56),
    (-.101, .82),
    (-.052, .898),
    (.054, .971),
    (.109, 1.0),
    (.139, 1.005),
  ];
  b.at(x, _sea + .057, z, yaw, () {
    V p(int i, int j, double s) {
      final (zz, k, lift) = ribs[i];
      final (h, spread) = section[j];
      return V(
        width * k * spread * s / 2,
        (h + lift) * width / .69,
        zz * length,
      );
    }

    for (int i = 0; i < ribs.length - 1; i++) {
      for (final s in sides) {
        for (int j = 0; j < 6; j++) {
          b.quad(
            p(i, j, s),
            p(i + 1, j, s),
            p(i + 1, j + 1, s),
            p(i, j + 1, s),
            j < 4 ? 0x326761 : 0xffebca,
          );
        }
        b.beam(p(i, 6, s), p(i + 1, 6, s), .024, _wood);
      }
      b.quad(
        p(i, 4, -1),
        p(i, 4, 1),
        p(i + 1, 4, 1),
        p(i + 1, 4, -1),
        0xb98655,
        Ink.cedar,
      );
    }
    for (int j = 0; j < 6; j++) {
      b.quad(
        p(0, j, -1),
        p(0, j, 1),
        p(0, j + 1, 1),
        p(0, j + 1, -1),
        0xf0dbc0,
      );
    }
    if (cabin) {
      b.box(0, .212, -.13, .51, .34, .72, 0xffefcc);
      b.box(0, .31, -.13, .54, .16, .75, 0x265a5b);
      b.box(0, .431, -.13, .61, .075, .84, 0xffedc7);
      for (final s in sides) {
        for (int i = -1; i <= 1; i++) {
          b.box(s * .267, .31, -.13 + .31 * i, .035, .21, .035, 0xffefcd);
        }
      }
      b.post(0, .46, -.11, .022, .56, _wood, n: 6);
      b.tri(V(0, 1, -.11), V(.23, .95, -.11), V(0, .88, -.11), 0xb74125);
    } else {
      for (final k in [-.32, -.11, .11]) {
        b.box(0, .104, k, .39, .04, .073, _wood);
      }
      b.beam(V(-.165, .174, -.43), V(.126, .155, .382), .014, 0xfad8ab);
    }
  }, pin: true);
}

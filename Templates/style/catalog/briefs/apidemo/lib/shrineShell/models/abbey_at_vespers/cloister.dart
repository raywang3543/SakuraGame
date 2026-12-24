part of 'model.dart';

void _cloister(Workshop b) {
  void gallery(double x, double z, double length, int n, double rot) {
    b.at(x, 0, z, rot, () {
      b.box(0, .095, 0, length + .12, .105, 1.27, _trim, Ink.stone);
      b.box(0, 1.80, 0, length + .09, .11, 1.14, _shade);
      for (final k in sides) {
        for (int i = 0; i <= n; i++) {
          final a = length * i / n - length / 2;
          b.post(a, .12, .47 * k, .091, 1.31, _trim, n: 6);
          b.box(a, 1.33, .47 * k, .26, .17, .26, _trim);
          if (i == n) continue;
          final r = length / n / 2;
          for (int j = 0; j < 8; j++) {
            V p(int l) => V(
              a + r - r * cos(pi * l / 8),
              1.36 + .39 * sin(pi * l / 8),
              k * .47,
            );
            final u = p(j), v = p(j + 1);
            b.quad(u, v, V(v.x, 1.80, v.z), V(u.x, 1.80, u.z), _stone);
          }
        }
      }
      b.at(0, 0, 0, quarter, () {
        b.gable(1.13, length, 1.84, .48, _stone, _slate);
      });
    });
  }

  gallery(.22, 6.13, 10.66, 9, 0);
  gallery(-5.11, 3.455, 5.35, 5, quarter);
  gallery(5.55, 3.455, 5.35, 5, quarter);
  gallery(-2.2375, .78, 5.745, 5, 0);
  gallery(4.5525, .78, 1.995, 2, 0);
  for (final s in sides) {
    for (final k in sides) {
      b.box(
        .22 + s * 2.26,
        .13,
        3.45 + k * 1.02,
        3.54,
        .14,
        1.42,
        0x526332,
        Ink.moss,
      );
    }
  }
  b.lathe(.22, .1, 3.45, [
    (0, 0),
    (1, 0),
    (.94, .27),
    (1, .31),
    (.83, .33),
    (.8, .21),
    (0, .21),
  ], _trim);
  b.post(.22, .32, 3.45, .8, .05, 0x71948c);
  b.lathe(.22, .34, 3.45, [
    (.22, 0),
    (.09, .53),
    (.51, .74),
    (.51, .81),
    (0, .81),
  ], _trim);
  for (final (x, z, d, w, h, r) in [
    (6.87, 2.78, 7.2, 2.48, 2.87, 1.26),
    (8.44, 5.21, 3.12, 2.03, 1.89, 1.02),
  ]) {
    b.at(x, 0, z, 0, () {
      b.box(0, h / 2, 0, w, h, d, _stone, Ink.stone);
      b.gable(w, d, h, r, _stone, _slate);
      for (final s in sides) {
        b.at(0, 0, 0, s * quarter, () {
          for (double t = .62; t < d; t += 1.3) {
            b.lancet(t - d / 2, .56, w / 2 + .02, .55, 1.24, _trim, _light);
          }
        });
        b.lancet(.5 * s, .61, d / 2 + .02, .55, 1.25, _trim, _light);
      }
      b.box(.6, h + r - .41, -.42, .37, 1.66, .39, _stone, Ink.stone);
    });
  }
}

part of 'model.dart';

void _pastries(Workshop b) {
  for (final (x, z) in [(-1.831, 1.25), (1.784, 1.174)]) {
    b.box(x, 1.505, z, 1.42, .048, 1.04, _brass);
    b.box(x, 1.54, z, 1.36, .045, .98, _cream);
  }
  for (final (x, y, z, r, color, tilt) in [
    (-1.914, 1.775, 1.45, .343, 0xeb7f9e, .88),
    (-2.129, 1.689, 1.144, .30, 0xf2b573, .11),
    (-1.673, 1.731, 1.031, .308, 0xbf96ce, -.47),
    (1.758, 1.684, 1.53, .317, 0xf6bb79, .08),
    (1.944, 1.781, 1.33, .339, 0xbb88ba, .44),
    (1.975, 1.745, .965, .302, 0xec708c, -.41),
  ]) {
    b.at(
      x,
      y,
      z,
      0,
      () {
        V p(int i, double h, double rad) {
          final a = tau * i / 18, k = rad * cos(a);
          return V(
            rad * sin(a),
            h * cos(tilt) - k * sin(tilt),
            h * sin(tilt) + k * cos(tilt),
          );
        }

        for (final s in sides) {
          for (int i = 0; i < 18; i++) {
            b.quad(
              p(i, 0, .89),
              p(i + 1, 0, .89),
              p(i + 1, s * .13, .91),
              p(i, s * .13, .91),
              _cream,
            );
            b.quad(
              p(i, .13 * s, 1),
              p(i + 1, .13 * s, 1),
              p(i + 1, .41 * s, .82),
              p(i, .41 * s, .82),
              color,
            );
            b.tri(
              p(i, .41 * s, .82),
              p(i + 1, .41 * s, .82),
              p(0, .5 * s, 0),
              color,
            );
          }
        }
      },
      size: r,
      pin: true,
    );
  }
  b.at(-.045, 1.474, 1.057, 0, () {
    b.lathe(
      0,
      0,
      0,
      [
        (0, 0),
        (.54, 0),
        (.54, .08),
        (.32, .13),
        (.19, .19),
        (.21, .28),
        (1.09, .39),
        (1.15, .46),
        (0, .48),
      ],
      _cream,
      n: 36,
    );
    for (final y in [.058, .413]) {
      b.post(0, y, 0, y < .1 ? .55 : 1.132, .026, _brass, n: 36);
    }
    b.at(0, .473, 0, 0, () {
      _tart(b);
    });
  });
}

void _tart(Workshop b) {
  V flute(int i, double y, double r) =>
      radial(r + .034 * cos(i * pi), y, tau * i / 80);
  for (int i = 0; i < 80; i++) {
    b.quad(
      flute(i, .04, .79),
      flute(i + 1, .04, .79),
      flute(i + 1, .35, .96),
      flute(i, .35, .96),
      i.isEven ? 0xc97932 : 0xde994b,
    );
    b.tri(V(0, .04, 0), flute(i, .04, .79), flute(i + 1, .04, .79), 0xbf6c2b);
    V drip(int k) => radial(
      .999,
      .346 - .116 * pow(max(0.0, cos(tau * k / 10)), 5).toDouble(),
      tau * k / 80,
    );
    b.quad(
      drip(i),
      drip(i + 1),
      radial(.94, .413, tau * (i + 1) / 80),
      radial(.94, .413, tau * i / 80),
      _cream,
    );
  }
  b.post(0, .371, 0, .944, .06, _cream, n: 40);
  for (final (x, y, z, r) in [
    (-.32, .746, -.104, .277),
    (.29, .706, -.052, .239),
    (-.421, .59, .347, .202),
    (.486, .595, .237, .192),
  ]) {
    b.at(
      x,
      y,
      z,
      0,
      () {
        b.lathe(
          0,
          0,
          0,
          [
            (0, -1.02),
            (.59, -.48),
            (.82, .18),
            (.74, .65),
            (.53, .87),
            (0, .91),
          ],
          0xd42638,
          n: 14,
        );
        for (int i = 0; i < 18; i++) {
          final p = radial(
            .79 - .12 * (i % 3 - 1).abs(),
            .36 * (i % 3) - .29,
            2.4 * i,
          );
          b.ball(p.x, p.y, p.z, .055, .083, .057, 0xffbb62, n: 5);
        }
        for (int i = 0; i < 6; i++) {
          final a = i * pi / 3;
          b.tri(
            V(0, .97, 0),
            radial(.83, .65, a),
            radial(.49, .88, a + .84),
            0x528838,
          );
        }
      },
      pin: true,
      size: r,
    );
  }
  for (final x in [-.67, -.49, -.26, .14, .34, .63]) {
    final z = sqrt(.57 - x * x);
    b.ball(x, .546, z, .134, .134, .134, 0x403b75);
    b.star(x, .612, z + .119, .044, 0x262243);
  }
  for (final (x, z) in [(.088, .453), (.682, .049), (-.717, .111)]) {
    for (int j = 0; j < 16; j++) {
      final p = radial(.097, .50 + .15 * j / 16, j * 2.4);
      b.ball(x + p.x, p.y, z + p.z, .054, .06, .055, 0xc7244a, n: 6);
    }
  }
  for (final (x, z, r, c) in [
    (.03, -.348, .369, 0xff9624),
    (-.475, -.292, .234, 0xffae2d),
    (.387, -.324, .243, 0x99bd4b),
    (-.347, .602, .175, 0x98bd49),
  ]) {
    b.disc(x, .57, z, r, c);
    b.wheel(x, .57, z, r, .023, _cream);
    for (int i = 0; i < 8; i++) {
      b.beam(
        V(x, .57, z + .009),
        V(x + r * sin(i * pi / 4), .57 + r * cos(i * pi / 4), z + .009),
        .009,
        _cream,
      );
    }
  }
}

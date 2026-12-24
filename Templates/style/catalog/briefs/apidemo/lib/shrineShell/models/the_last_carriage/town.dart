part of 'model.dart';

void _town(Workshop b) {
  for (final (x, y, z, w, d, h, r, paint, yaw) in [
    (-8.02, .33, .27, 1.77, 1.70, 2.04, 1.56, 0x887177, .27),
    (-4.54, .41, -1.07, 1.81, 1.68, 2.54, 1.48, 0x98776c, -.36),
    (-1.74, .58, -2.36, 2.04, 1.78, 2.71, 1.64, 0x9c8483, .36),
    (.49, .43, -3.72, 1.58, 1.60, 2.28, 1.43, 0x7d6668, .12),
    (4.6, .34, -1.32, 1.83, 1.68, 2.46, 1.39, 0x8f786c, .36),
    (5.98, .33, 1.45, 1.75, 1.71, 1.87, 1.17, 0xac8c75, -.15),
  ]) {
    b.at(x, y, z, yaw, () {
      b.box(0, h / 2 - .19, 0, w, h + .38, d, paint, Ink.plaster);
      b.gable(w, d, h, r, paint, _roof, trim: _timber);
      b.box(-w * .27, h + r * .63, -.28, .39, 1.41, .42, 0x81534a, Ink.stone);
      b.box(-w * .27, h + r * .63 + .66, -.28, .49, .15, .52, _timber);
      for (final s in sides) {
        b.box(s * (w / 2 - .07), h / 2, d / 2, .14, h, .16, _timber);
        b.at(0, 0, 0, s > 0 ? 0 : pi, () {
          b.lancet(0, h + .06, d / 2 + .02, .44, .78, _timber, _glow);
        });
        b.at(0, 0, 0, s * quarter, () {
          for (final k in sides) {
            b.window(
              .38 * k,
              h * .62,
              w / 2 + .025,
              .46,
              .73,
              _timber,
              k * s > 0 ? _glow : 0x4f4149,
            );
          }
        });
        for (int j = 0; j < 3; j++) {
          b.beam(
            V(s * w * j / 7, h, d / 2 + .04),
            V(s * w * j / 7, h + r * (1 - j / 3.5), d / 2 + .04),
            .039,
            _timber,
          );
        }
      }
      for (final yy in [.17, h * .67, h]) {
        b.box(0, yy, 0, w + .08, .11, d + .1, _timber);
      }
      b.window(
        .38,
        .71,
        d / 2 + .05,
        .52,
        1.41,
        _timber,
        0x553e36,
        cross: false,
      );
      b.lancet(-.34, .52, d / 2 + .05, .46, 1, _timber, _glow);
    });
  }
  b.at(2.38, .45, -1.83, .15, () {
    b.box(0, .11, 0, 1.89, .66, 1.74, 0x5b4851, Ink.stone);
    b.box(0, 2.51, 0, 1.49, 4.88, 1.44, 0x69616e, Ink.stone);
    for (final y in [1.41, 2.61, 3.37, 4.76, 4.97]) {
      b.box(0, y, 0, 1.72, .119, 1.68, _timber);
    }
    for (int i = 0; i < 4; i++) {
      b.at(0, 0, 0, i * quarter, () {
        b.lancet(0, .25, .771, .62, 1.13, _timber, 0x422f3b);
        b.lancet(0, 1.79, .771, .43, 1.27, _timber, _glow);
        b.disc(0, 4.05, .777, .47, 0xffe3a2);
        b.wheel(0, 4.05, .79, .48, .068, _brass);
        for (int j = 0; j < 12; j++) {
          b.disc(
            .38 * sin(pi * j / 6),
            4.05 + .38 * cos(pi * j / 6),
            .79,
            .027,
            _ink,
            n: 5,
          );
        }
        b.path(
          [V(0, 4.39, .817), V(0, 4.05, .817), V(.21, 3.96, .817)],
          .027,
          _ink,
        );
      });
    }
    b.post(0, 5, 0, 1.39, 2.64, _roof, n: 4, angle: pi / 4, top: .01);
    for (int j = 1; j < 7; j++) {
      b.post(
        0,
        5 + j * .35,
        0,
        1.41 - j * .18,
        .055,
        _timber,
        n: 4,
        angle: pi / 4,
      );
    }
    b.post(0, 7.44, 0, .041, .63, _brass);
    b.box(0, 7.91, 0, .76, .058, .061, _brass);
  });
  b.at(-1.52, .45, 1.84, .015, () {
    b.box(0, .04, 0, 6.01, .47, 3.18, 0x755348, Ink.stone);
    b.box(0, 1.17, -.055, 5.53, 2.32, 2.43, 0xa7866b, Ink.plaster);
    b.at(0, 0, -.055, quarter, () {
      b.gable(2.43, 5.53, 2.32, 1.2, 0xa7866b, 0x8c4b3c, trim: _timber);
    });
    b.box(-1.61, 3.33, -.46, .52, 1.43, .49, 0x734554, Ink.stone);
    for (final x in [-2.71, -1.42, -.32, 1.01, 2.64]) {
      b.box(x, 1.28, 1.2, .12, 1.94, .12, _timber);
    }
    for (final x in [-2.073, -.87, 1.86]) {
      b.window(x, 1.39, 1.223, .86, .92, _timber, _glow);
    }
    b.window(.355, 1.17, 1.24, .85, 1.83, _timber, 0x724331);
    b.at(.37, 0, 1.147, 0, () {
      b.gable(1.57, .51, 2.43, .84, 0xc28c63, _roof);
      b.disc(0, 2.83, .28, .21, _glow);
    });
    for (int i = 0; i < 42; i++) {
      b.box(
        (i - 20.5) * .14,
        .242,
        1.787,
        .136,
        .12,
        1.69,
        i % 4 == 0 ? 0x94634b : 0x7b5240,
        Ink.cedar,
      );
    }
    for (final s in sides) {
      b.box(2.58 * s, 1.18, 2.17, .12, 1.87, .12, _timber);
      b.quad(
        V(0, 2.23, 1.14),
        V(2.95 * s, 2.23, 1.14),
        V(2.95 * s, 1.99, 2.43),
        V(0, 1.99, 2.43),
        0x723939,
        Ink.tile,
      );
      for (int i = 0; i < 7; i++) {
        b.ball(s * (.19 + i * .41), 1.95, 2.41, .059, .084, .059, _glow, n: 5);
      }
    }
    for (int i = 0; i < 3; i++) {
      b.box(
        .35,
        .212 - i * .088,
        2.624 + i * .177,
        1.43 + .22 * i,
        .109,
        .27,
        0x94634b,
      );
    }
  });
}

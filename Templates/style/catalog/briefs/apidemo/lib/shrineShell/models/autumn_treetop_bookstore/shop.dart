part of 'model.dart';

const _green = 0x184e36, _wood = 0x8d552d;
void _shop(Workshop b) {
  b.at(-2.1, .16, -2.1, 0, () {
    for (final y in [.083, 3.11, 6.08]) {
      b.box(0, y, 0, 6.86, .182, 6.86, _green);
      b.box(0, y + .108, 0, 6.62, .051, 6.62, 0xc29457, Ink.cedar);
    }
    for (int s = 0; s < 4; s++) {
      b.at(0, 0, 0, s * quarter, () {
        if (s >= 2) {
          b.box(0, 2.98, 3.22, 6.6, 5.95, .166, 0xeac78d, Ink.plaster);
          for (int i = -1; i <= 1; i++) {
            b.window(1.86 * i, 1.66, 3.34, 1.21, 1.45, _green, 0xffcd74);
          }
        }
        for (final y in [1.58, 4.65]) {
          for (int i = 0; i <= 4; i++) {
            b.box(-3.22 + i * 1.61, y, 3.23, .16, 2.98, .176, _green);
          }
          for (final dy in [-1.16, .8, 1.38]) {
            b.box(0, y + dy, 3.238, 6.65, .122, .155, _green);
          }
          if (s >= 2 && y > 3) {
            for (int i = 0; i < 4; i++) {
              b.window(
                -2.42 + i * 1.61,
                y,
                3.336,
                1.48,
                2.16,
                _green,
                0xffd996,
              );
            }
          }
        }
        if (s < 2) {
          for (int j = 0; j < 10; j++) {
            final x = -3.1 + j * .675;
            b.quad(
              V(x, 2.38, 4.1),
              V(x + .68, 2.38, 4.1),
              V(x + .68, 2.98, 3.23),
              V(x, 2.98, 3.23),
              j.isEven ? _green : 0x32764c,
            );
            b.box(
              x + .34,
              2.32,
              4.1,
              .666,
              .18,
              .075,
              j.isEven ? _green : 0x32764c,
            );
          }
          b.box(0, .38, 3.22, 6.6, .65, .18, _green);
          b.box(0, 3.14, 3.75, 6.9, .133, 1.092, _wood);
          b.box(0, 4.04, 4.24, 6.89, .077, .077, _green);
          for (int i = 0; i <= 26; i++) {
            b.box(-3.38 + .26 * i, 3.59, 4.235, .041, .94, .041, _green);
          }
        }
      });
    }
    final rand = Random(319);
    for (final y in [0.0, 3.07]) {
      for (final a in [pi, -quarter]) {
        b.at(0, y, 0, a, () {
          for (int j = 0; j < 5; j++) {
            b.box(0, .29 + j * .486, 2.69, 5.6, .066, .46, _wood);
            for (int i = 0; i < 40; i++) {
              final h = .24 + rand.nextDouble() * .17;
              b.box(
                -2.66 + i * .136,
                .322 + j * .486 + h / 2,
                2.565,
                .115,
                h,
                .207,
                const [0xe4a951, 0x943822, 0x417062, 0x59617a, 0xf4cc92][rand
                    .nextInt(5)],
              );
            }
          }
        });
      }
      for (final x in sides) {
        b.post(x * 1.87, y + .24, 1.67, .081, .84, _wood);
        b.post(x * 1.87, y + 1.08, 1.67, .632, .093, 0xcb9051);
        b.post(x * 1.87, y + 2.22, 1.67, .025, .829, _green);
        b.post(x * 1.87, y + 2.14, 1.67, .295, .225, 0xf7b047, top: .069);
        b.ball(x * 1.87, y + 2.136, 1.67, .186, .126, .186, 0xffeca7);
      }
    }
    for (int i = 0; i < 16; i++) {
      final z = 2.45 - i * .315, y = .19 + .188 * i;
      b.box(4.04, y, z, 1.236, .117, .332, _wood);
      b.box(4.637, y + .48, z, .047, .976, .05, _green);
    }
    for (final x in [3.49, 4.63]) {
      b.beam(V(x, .06, 2.59), V(x, 2.96, -2.39), .075, _green);
      b.beam(V(x, 1.087, 2.59), V(x, 4.02, -2.39), .053, _green);
    }
  });
}

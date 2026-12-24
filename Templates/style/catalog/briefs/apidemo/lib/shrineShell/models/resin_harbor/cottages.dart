part of 'model.dart';

void _cottages(Workshop b) {
  for (final (i, (x, z, yaw, w, d, h, rise, hip, clay, paint, wall)) in [
    (
      -1.59,
      -2.93,
      .061,
      2.75,
      1.78,
      2.04,
      .76,
      true,
      0xc8562b,
      0x486b58,
      0xffedcf,
    ),
    (
      1.26,
      -3.12,
      -.13,
      1.66,
      1.24,
      1.41,
      .54,
      false,
      0xd68955,
      0x496d5b,
      0xffebd6,
    ),
    (
      -4.75,
      -2.8,
      .19,
      1.52,
      1.28,
      1.39,
      .57,
      false,
      0xb94d26,
      0x875536,
      0xf6e5cf,
    ),
    (
      -4.4,
      -.78,
      -.19,
      1.47,
      1.12,
      1.06,
      .45,
      true,
      0xe2a667,
      0x825536,
      0xf7dfc4,
    ),
    (
      2.16,
      -1.05,
      .13,
      1.52,
      .98,
      1.09,
      .49,
      false,
      0xb94d26,
      0x4c8885,
      0xf9ead4,
    ),
    (
      4.67,
      -.44,
      -.39,
      1.47,
      1.04,
      .96,
      .44,
      true,
      0xd68955,
      0x496d5b,
      0xffedcf,
    ),
    (
      4.17,
      -2.91,
      .24,
      1.39,
      1.18,
      1.16,
      .48,
      false,
      0xc8562b,
      0x966448,
      0xf8e0c5,
    ),
  ].indexed) {
    b.at(x, _height(x, z) + .019, z, yaw, () {
      b.box(0, (h - .174) / 2, 0, w, h + .174, d, wall, Ink.plaster);
      b.box(0, -.159, 0, w + .18, .24, d + .16, 0xe7d5bb, Ink.stone);
      b.at(0, 0, 0, quarter, () {
        b.gable(
          d,
          w,
          h,
          rise,
          wall,
          clay,
          hip: hip ? d * .4 : 0,
          trim: 0xaf512d,
        );
      });
      for (final s in sides) {
        for (double u = -w / 2 - .083; u < w / 2 + .1; u += .106) {
          final edge = hip
              ? u.clamp(-w / 2 - .12 + d * .4, w / 2 + .12 - d * .4)
              : u;
          b.beam(
            V(u, h + .01, (d / 2 + .12) * s),
            V(edge, h + rise + .012, 0),
            .019,
            0xe6975b,
            n: 4,
          );
        }
      }
      if (w > 1.43) {
        final cx = w * (i == 0 ? .29 : -.30), cy = h + rise * .63;
        b.box(cx, cy, -d * .2, .205, .46, .219, 0xdacaab, Ink.stone);
        for (final k in [.265, .384]) {
          b.box(cx, cy + k, -d * .2, .286, .071, .29, 0xa84c28);
        }
        b.box(cx, cy + .31, -d * .2, .22, .08, .21, 0x7d4537);
      }
      for (int j = 0; j < 4; j++) {
        final span = j.isEven ? w : d, depth = j.isEven ? d : w;
        b.at(0, 0, 0, j * quarter, () {
          b.at(0, 0, depth / 2 + .011, 0, () {
            for (int k = 0; k < h / .173; k++) {
              for (final s in sides) {
                b.box(
                  (span / 2 - .062) * s,
                  k * .173,
                  .01,
                  k.isEven ? .161 : .104,
                  .134,
                  .064,
                  k.isEven ? 0xdec5a6 : 0xf4ddbb,
                  Ink.stone,
                );
              }
            }
            void window(double x, double y, double size) {
              b.window(x, y, .016, size, size * 1.34, _wood, 0x2d3432);
              for (final s in sides) {
                b.box(
                  x + s * size * .84,
                  y,
                  .041,
                  size * .45,
                  size * 1.36,
                  .052,
                  paint,
                  Ink.cedar,
                );
              }
              b.box(x, y - size * .72, .051, size * 1.32, .054, .14, 0xd2b598);
            }

            if (j == 0) {
              final tx = i == 0 ? .07 : -w * .205, dh = i == 0 ? .89 : .69;
              b.window(
                tx,
                .08 + dh / 2,
                .041,
                i == 0 ? .49 : .306,
                dh,
                _wood,
                i == 0 ? 0x613e31 : paint,
                cross: false,
              );
              b.box(tx, .061, .107, .56, .114, .29, 0xdfc9aa);
              if (i == 0) {
                for (final a in [-.92, .04, .99]) {
                  window(a, 1.49, .33);
                }
                for (final a in [-.91, .99]) {
                  window(a, .60, .32);
                }
                b.box(.04, 1.187, .193, .80, .073, .39, 0xe8d7bc);
                for (int k = -3; k <= 3; k++) {
                  b.post(.04 + k * .108, 1.23, .364, .014, .25, _wood, n: 4);
                }
                b.box(.04, 1.49, .366, .76, .034, .03, _wood);
              } else {
                window(w * .225, h * .60, .23);
                if (h > 1.25) {
                  window(tx, h * .80, .19);
                }
              }
              if (i == 5) {
                for (final s in sides) {
                  b.post(w * .128 + s * .42, 0, .49, .032, .88, _wood, n: 6);
                }
                b.box(w * .128, .875, .49, .95, .06, .06, _wood);
                for (int k = -6; k <= 6; k++) {
                  b.beam(
                    V(w * .128 + k * .073, .89, .53),
                    V(w * .128 + k * .073, 1.02, 0),
                    .029,
                    k.isEven ? 0xe8c792 : 0xffefc8,
                  );
                }
              }
            } else if (i == 0) {
              for (final s in sides) {
                window(s * span * .23, 1.45, .286);
                window(s * span * .23, .63, .234);
              }
            } else {
              window(j == 1 ? .16 : -.14, h * .62, .216);
            }
          });
        });
      }
    });
  }
}

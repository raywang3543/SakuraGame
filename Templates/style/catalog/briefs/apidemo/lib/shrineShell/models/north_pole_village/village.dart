part of 'model.dart';

const _snow = 0xf4f6ff,
    _red = 0xb12532,
    _pine = 0x1b5142,
    _gold = 0xe7ac43,
    _light = 0xffde87;
void _village(Workshop b) {
  // The source uses a superellipse with a soft, uneven upper snow edge.
  V edge(int i, double r, double y) {
    final a = tau * i / 80;
    double shape(double v) => v.sign * pow(v.abs(), .89).toDouble();
    final s = r * (1 + .012 * sin(5 * a + .3) + .008 * cos(9 * a - .5));
    return V(10.65 * s * shape(cos(a)), y, 6.87 * s * shape(sin(a)));
  }

  for (int i = 0; i < 80; i++) {
    for (final (r, t, y, h, c) in const [
      (.945, .993, -.89, -.76, _gold),
      (.993, 1.0, -.76, -.69, _pine),
      (1.0, 1.0, -.69, -.34, 0x133a39),
      (1.0, 1.006, -.34, -.27, _gold),
      (1.006, .995, -.27, -.102, 0xc7d8ef),
      (.995, .96, -.102, .04, _snow),
    ]) {
      b.quad(
        edge(i, r, y),
        edge(i, t, h),
        edge(i + 1, t, h),
        edge(i + 1, r, y),
        c,
      );
    }
    b.tri(V(0, .04, 0), edge(i + 1, .96, .04), edge(i, .96, .04), _snow);
    b.tri(V(0, -.89, 0), edge(i, .945, -.89), edge(i + 1, .945, -.89), _pine);
    if (i.isEven) {
      final p = edge(i, 1.004, -.51);
      b.lump(p.x, p.y, p.z, .07, .07, .07, _gold, n: 4);
    }
  }
  for (final (x, z, yaw, w, d, h, color) in const [
    (-4.83, -1.72, .38, 3.67, 2.93, 2.48, 0x367369),
    (4.66, -1.53, -.38, 3.62, 2.94, 2.31, 0xb85435),
    (-6.74, 2.24, .34, 2.09, 1.53, 1.78, 0x9f3b36),
  ]) {
    b.at(x, .07, z, yaw, () {
      b.box(0, h / 2, 0, w, h, d, color, Ink.cedar);
      b.gable(
        w,
        d,
        h,
        w * .444,
        color,
        _snow,
        over: .27,
        trim: _red,
        ink: Ink.plaster,
      );
      for (final s in sides) {
        b.beam(
          V(s * (w * .5 + .25), h + .08, d * .5 + .257),
          V(0, h + w * .444 + .12, d * .5 + .257),
          .106,
          _snow,
        );
        b.box(s * (w / 2 - .05), h * .5, d / 2, .164, h, .157, _gold);
        b.at(w * .5 * s, 0, 0, s * quarter, () {
          for (final k in sides) {
            b.window(
              k * d * .236,
              h * .515,
              .045,
              d * .335,
              h * .531,
              0x622931,
              _light,
            );
          }
        });
      }
      b.at(0, 0, d / 2, 0, () {
        b.window(0, .79, .055, .69, 1.48, _red, 0x712a23, cross: false);
        b.wheel(0, 1.02, .142, .182, .057, _pine, n: 12);
        for (final k in sides) {
          b.window(
            k * w * .31,
            h * .5,
            .053,
            w * .216,
            h * .485,
            0x793a28,
            _light,
          );
        }
        b.box(0, h - .082, .23, w + .31, .197, .634, _red);
        b.box(0, h + .022, .235, w + .34, .112, .665, _snow);
        b.disc(0, h + w * .182, .02, w * .108, _light);
        b.wheel(0, h + w * .182, .056, w * .106, .044, _gold, n: 14);
        b.star(0, h + w * .182, .081, w * .072, _red);
        for (int j = -5; j <= 5; j++) {
          b.ball(
            j * w / 11,
            h - .196,
            .532,
            .053,
            .073,
            .053,
            j.isEven ? _gold : _light,
            n: 6,
          );
        }
      });
      b.box(-w * .32, h + .55, -.52, .442, 1.63, .44, 0x914236);
      b.box(-w * .32, h + 1.38, -.52, .55, .155, .55, _snow);
      if (x > 0) {
        b.post(1.77, .02, .36, .78, 2.34, 0x8f392d);
        b.post(1.77, 2.36, .36, 1.012, 1.14, _snow, top: 0);
        for (int i = -1; i <= 1; i++) {
          b.at(1.77, 0, .36, i * .82, () {
            b.window(0, 1.16, .755, .431, 1.36, _red, _light);
          });
        }
        b.at(0, 0, 1.83, 0, () {
          b.gable(
            1.66,
            1.41,
            2.052,
            .79,
            _red,
            _snow,
            trim: _red,
            ink: Ink.plaster,
          );
          for (final k in sides) {
            b.post(.78 * k, 0, .57, .076, 2.1, _gold);
          }
        });
      }
    });
  }
}

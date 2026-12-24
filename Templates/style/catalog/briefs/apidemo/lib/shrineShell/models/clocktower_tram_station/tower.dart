part of 'model.dart';

extension _Clockwork on _Station {
  void tower(double minutes) {
    box(0, .21, 0, 4.72, .42, 4.72, _shadow);
    masonry(4.46, 4.46, .06, 5.45);
    masonry(4.04, 4.04, 5.75, 4.9, brick: true);
    for (final (y, w, h, color) in const [
      (.46, 4.6, .12, _ivory),
      (3.36, 4.68, .16, _ivory),
      (5.52, 4.82, .24, _stone),
      (5.7, 4.94, .14, _ivory),
      (10.78, 4.58, .26, _ivory),
      (14.34, 4.72, .22, _stone),
      (14.48, 4.86, .12, _ivory),
    ]) {
      box(0, y, 0, w, h, w, color);
    }
    for (final sx in _both) {
      for (final sz in _both) {
        for (int j = 0; j < 10; j++) {
          final w = j.isEven ? .54 : .34, d = .88 - w;
          box(
            sx * (2.28 - w / 2),
            .72 + j * .46,
            sz * (2.28 - d / 2),
            w,
            .34,
            d,
            _ivory,
          );
          box(
            sx * (2.075 - w / 2),
            6.09 + j * .46,
            sz * (2.075 - d / 2),
            w,
            .32,
            d,
            _stone,
          );
        }
        box(sx * 1.91, 12.61, sz * 1.91, .48, 3.26, .48, _brick);
        box(sx * 2.03, 12.61, sz * 2.03, .34, 3.46, .34, _ivory);
        place(sx * 2.12, 14.24, sz * 2.12, 0, turret);
      }
    }
    box(0, 12.61, 0, 4.22, 3.42, 4.22, _stone, Ink.plaster);
    for (int i = 0; i < 4; i++) {
      place(0, 0, 0, i * _quarter, () {
        if (i < 2) {
          place(0, 0, 2.23, 0, () {
            doorway(1.57, station: true);
            for (final s in _both) {
              window(s * .74, 4.38, .84, 1.32, flowers: true);
            }
          });
        }
        place(0, 5.75, 2.02, 0, () {
          box(0, .96, .08, 2.38, .14, .24, _ivory);
          box(0, .56, .02, 1.92, .54, .08, _stone);
          panel(0, .56, .065, 1.66, .36, _brick);
          for (final s in _both) {
            window(s * .56, 2.28, .78, 2.38);
          }
          post(0, 1.075, .1, .09, .08, 2.15, _ivory);
          for (final (r, z, c) in const [
            (.31, .15, _ivory),
            (.17, .16, _green),
          ]) {
            quad(
              V(0, 4.1 - r, z),
              V(r, 4.1, z),
              V(0, 4.1 + r, z),
              V(-r, 4.1, z),
              c,
            );
          }
          for (int j = -3; j <= 3; j++) {
            box(.52 * j, 4.76, .1, .16, .36, .26, _stone);
            box(.52 * j, 4.92, .14, .2, .14, .34, _ivory);
          }
        });
        place(0, 12.61, 2.13, 0, () => dial(minutes), pin: true);
        for (final y in [14.58, 14.96]) {
          box(0, y, 2.28, 3.2, .1, .18, _ivory);
        }
        for (int j = -5; j <= 5; j++) {
          post(j * .28, 14.6, 2.28, .056, .048, .34, _ivory, sides: 6);
        }
        post(0, 15.01, 2.28, .27, 0, .29, _stone, sides: 4);
        post(0, 15.25, 1.48, .36, .32, .55, _copper);
        panel(0, 15.55, 1.817, .28, .34, _amber);
        post(0, 15.79, 1.48, .43, 0, .56, _jade);
      });
    }
    post(0, 14.49, 0, 2.04, 1.92, .62, _stone);
    post(0, 15.08, 0, 1.98, 1.98, .12, _ivory);
    post(0, 15.17, 0, 1.96, 1.92, .1, _gold);
    spire(15.25, 1.96, 1.18, 1.2);
    spire(16.45, 1.2, 0, 3.3);
    post(0, 16.43, 0, 1.214, 1.206, .074, _gold, sides: 24);
    post(0, 18.17, 0, .598, .58, .055, _gold, sides: 24);
    lump(0, 19.79, 0, .18, .18, .18, _gold);
    post(0, 19.8, 0, .04, .018, .85, _gold);
    box(0, 20.35, 0, .56, .026, .026, _iron);
    box(0, 20.35, 0, .026, .026, .56, _iron);
    place(0, 20.51, 0, math.pi / 4, () {
      box(0, 0, 0, .78, .038, .034, _gold);
      box(-.34, 0, 0, .18, .14, .022, _gold);
      tri(V(.36, -.1, 0), V(.55, 0, 0), V(.36, .1, 0), _gold);
    });
    lump(0, 20.65, 0, .06, .06, .06, _gold);
  }

  void spire(double y, double base, double tip, double h) {
    post(0, y, 0, base, tip, h, _green, angle: math.pi / 8);
    for (int i = 0; i < 8; i++) {
      final a = i * math.pi / 4 + math.pi / 8, x = math.sin(a), z = math.cos(a);
      rod(
        V(base * x, y, base * z),
        V(tip * x, y + h, tip * z),
        base * .026,
        _copper,
        tip: base * .012,
        sides: 4,
      );
    }
  }

  void turret() {
    post(0, -.72, 0, .14, .48, .72, _stone);
    post(0, 0, 0, .54, .5, .12, _ivory);
    post(0, .1, 0, .48, .46, 1.24, _stone);
    for (int i = 0; i < 4; i++) {
      place(0, 0, 0, i * _quarter, () {
        panel(0, .74, .486, .22, .62, _amber);
        box(0, .74, .492, .032, .62, .037, _iron);
        box(0, .42, .46, .25, .06, .09, _ivory);
      });
    }
    post(0, 1.31, 0, .5, .56, .12, _ivory);
    post(0, 1.425, 0, .56, .58, .07, _gold);
    spire(1.49, .59, 0, 1.98);
    post(0, 3.46, 0, .027, .013, .45, _gold);
    lump(0, 3.49, 0, .077, .09, .077, _gold);
  }

  void dial(double minutes) {
    V point(double angle, double radius, double z) =>
        V(math.sin(angle) * radius, math.cos(angle) * radius, z);
    void ring(double r, double outer, double z, int color) {
      for (int j = 0; j < 60; j++) {
        final a = j * _tau / 60, b = (j + 1) * _tau / 60;
        if (r == 0) {
          tri(V(0, 0, z), point(b, outer, z), point(a, outer, z), color);
        } else {
          quad(
            point(a, r, z),
            point(b, r, z),
            point(b, outer, z),
            point(a, outer, z),
            color,
          );
        }
      }
    }

    ring(0, 1.64, .029, 0xffe8ac);
    ring(1.42, 1.64, .072, _ivory);
    ring(1.39, 1.44, .081, _gold);
    ring(1.26, 1.4, .092, _jade);
    ring(1.19, 1.21, .05, _wood);
    ring(.76, .78, .05, _gold);
    // Build the dial in its local XY plane. No font or bitmap is needed.
    const numerals = [
      'XII',
      'I',
      'II',
      'III',
      'IV',
      'V',
      'VI',
      'VII',
      'VIII',
      'IX',
      'X',
      'XI',
    ];
    for (int i = 0; i < 60; i++) {
      final a = i * _tau / 60;
      final major = i % 5 == 0;
      final w = major ? .02 : .009, r = major ? 1.078 : 1.125;
      quad(
        point(a - w, r, .061),
        point(a + w, r, .061),
        point(a + w, 1.18, .061),
        point(a - w, 1.18, .061),
        _iron,
      );
      if (!major) continue;
      final p = point(a, 1.333, .13);
      lump(p.x, p.y, p.z, .044, .044, .035, _gold, n: 4);
      final text = numerals[i ~/ 5];
      for (int j = 0; j < text.length; j++) {
        final x = (j - (text.length - 1) / 2) * .114;
        V onDial(double dx, double dy) =>
            point(a, .94 + dy, .058) +
            V(math.cos(a), -math.sin(a), 0) * (x + dx);
        void stroke(double start, double end) {
          quad(
            onDial(start - .012, -.102),
            onDial(start + .012, -.102),
            onDial(end + .012, .102),
            onDial(end - .012, .102),
            _iron,
          );
        }

        switch (text[j]) {
          case 'I':
            stroke(0, 0);
          case 'V':
            stroke(0, -.044);
            stroke(0, .044);
          case 'X':
            stroke(-.044, .044);
            stroke(.044, -.044);
        }
      }
    }
    for (final (period, length, width, z) in const [
      (720, .73, .049, .117),
      (60, 1.065, .036, .153),
    ]) {
      final angle = minutes % period / period * _tau;
      final right = V(math.cos(angle), -math.sin(angle), 0) * width;
      final b = point(angle, -.18, z), t = point(angle, length, z);
      quad(b - right, b + right, t + right, t - right, _iron);
      tri(
        t - right * 1.8,
        t + right * 1.8,
        point(angle, length + .12, z),
        _gold,
      );
    }
    lump(0, 0, .18, .115, .115, .075, _gold);
  }
}

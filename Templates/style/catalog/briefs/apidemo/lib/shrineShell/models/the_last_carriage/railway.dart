part of 'model.dart';

V _track(double a) => V(9.28 * sin(a), .51, 6.03 * cos(a));
double _heading(double a) => atan2(6.03 * sin(a), 9.28 * cos(a));
void _railway(Workshop b) {
  for (int i = 0; i < 144; i++) {
    final a = i * tau / 144, p = _track(a);
    b.at(p.x, .378, p.z, _heading(a), () {
      b.box(0, 0, 0, .147, .104, 1.32, 0x50312b, Ink.cedar);
    });
    for (final s in sides) {
      V point(double t) => _track(t) + radial(.439 * s, 0, _heading(t));
      b.beam(point(a), point(a + tau / 144), .059, 0x969099, n: 5);
    }
  }
  // Walk by arc length, keeping the couplings evenly spaced on curves.
  double a = 0;
  for (final (index, distance) in [2.04, -.88, -3.63, -6.38].indexed) {
    double arc = 0;
    a = 0;
    while (arc < distance.abs()) {
      final next = a + .001 * distance.sign;
      arc += _track(next).distanceTo(_track(a));
      a = next;
    }
    final p = _track(a);
    b.at(p.x, p.y, p.z, _heading(a), () {
      b.box(0, .451, 0, index == 0 ? 2.92 : 2.64, .184, 1.22, _ink);
      for (final s in sides) {
        for (final x in [-.91, -.34, .34, .91]) {
          b.disc(x, .248, s * .514, .277, _ink);
          b.wheel(x, .248, s * .536, .246, .036, _brass, n: 12);
          b.disc(x, .248, s * .58, .104, 0xa33723, n: 8);
        }
        b.box(0, .59, .62 * s, 2.6, .063, .073, _brass);
        b.box(0, .195, s * .61, 1.97, .061, .05, _brass);
      }
      if (index == 0) {
        b.beam(V(-.68, 1.148, 0), V(1.37, 1.148, 0), .45, _ink, n: 16);
        for (final x in [-.55, -.27, .24, .76, 1.09, 1.363]) {
          b.beam(V(x, 1.148, 0), V(x + .045, 1.148, 0), .476, _brass, n: 16);
        }
        b.box(-1.04, 1.16, 0, .83, 1.19, 1.16, 0x86232b, Ink.cedar);
        b.box(-1.04, 1.82, 0, 1, .118, 1.39, _ink);
        for (final s in sides) {
          b.window(-1.04, 1.39, .594 * s, .56, .59, _brass, _glow);
          b.box(1.43, .65, .24 * s, .16, .21, .21, 0xb1271a);
        }
        b.post(.837, 1.53, 0, .122, .51, _ink, top: .21);
        b.post(.837, 2.01, 0, .23, .08, _brass);
        b.post(-.07, 1.53, 0, .168, .27, _brass);
        b.ball(1.435, 1.536, 0, .15, .15, .15, _glow);
      } else {
        final color = [0, 0x833334, 0x514339, 0x5c2936][index];
        b.box(0, 1.092, 0, 2.41, 1.07, 1.14, color, Ink.cedar);
        for (final s in sides) {
          b.at(0, 0, 0, s == 1 ? 0 : pi, () {
            for (int i = -2; i <= 2; i++) {
              b.window(
                i * .436,
                1.19,
                .583,
                .364,
                .58,
                _timber,
                _glow,
                cross: false,
              );
              if ((i + index) % 3 == 1) {
                b.disc(i * .436, 1.14, .601, .083, _ink, n: 8);
                b.panel(i * .436, 1, .603, .204, .134, _ink);
              }
            }
          });
        }
        for (int j = 0; j < 12; j++) {
          V roof(double x, int k) =>
              V(x, 1.61 + .29 * sin(k * pi / 12), .69 * cos(k * pi / 12));
          b.quad(
            roof(-1.33, j),
            roof(1.33, j),
            roof(1.33, j + 1),
            roof(-1.33, j + 1),
            _ink,
          );
        }
      }
    });
  }
}

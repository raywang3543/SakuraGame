part of 'model.dart';

void _rose(Workshop b, double y, double z, double r) {
  b.disc(0, y, z, r, 0xffce71);
  for (int j = 0; j < 12; j++) {
    final a = j * tau / 12;
    b.beam(
      V(0, y, z + .03),
      V(r * sin(a), y + r * cos(a), z + .03),
      r * .037,
      _shade,
    );
  }
  b.wheel(0, y, z + .04, r, .072, _trim);
  b.wheel(0, y, z + .05, r * .48, .035, _shade);
}

void _abbey(Workshop b) {
  const z = -3.10;
  b.at(-1.685, 0, z, -quarter, () {
    b.box(0, 2.89, 0, 3.36, 5.78, 13.49, _stone, Ink.stone);
    b.gable(3.36, 13.49, 5.78, 2.11, _stone, _slate, trim: _lead);
    b.lancet(0, .05, 6.77, 2.08, 3.06, _trim, _shade, bars: 0);
    b.lancet(0, .06, 6.82, 1.68, 2.68, _stone, _light, bars: 0);
    b.window(0, .89, 6.91, 1.24, 1.71, _shade, 0x5c3321);
    _rose(b, 4.48, 6.81, 1.16);
    for (final s in sides) {
      b.lancet(s * .46, 5.98, 6.78, .48, 1.04, _trim, _shade);
      b.box(1.58 * s, 2.85, 6.85, .29, 5.7, .39, _trim, Ink.stone);
    }
  });
  for (final s in sides) {
    b.at(-1.18, 0, z + s * 2.27, s > 0 ? 0 : pi, () {
      b.box(0, 1.55, 0, 12.6, 3.1, 1.41, _stone, Ink.stone);
      b.quad(
        V(-6.4, 3.08, .85),
        V(6.4, 3.08, .85),
        V(6.4, 4, -.74),
        V(-6.4, 4, -.74),
        _slate,
        Ink.tile,
      );
      b.box(0, 3, .75, 12.8, .14, .18, _trim);
      for (int i = 0; i < 6; i++) {
        final x = (-5.55 + i * 1.90 + 1.18) * s;
        b.lancet(x, 4.09, -.57, .84, 1.43, _trim, _light, bars: 2);
        b.lancet(
          x,
          .85,
          .73,
          .81,
          1.81,
          _trim,
          i.isEven ? _light : 0xd99c51,
          bars: 2,
        );
        b.box(x - .92, 1.53, .79, .28, 3.06, .59, _trim, Ink.stone);
        b.box(x - .92, 4.39, -.51, .22, 2.68, .24, _trim);
        b.beam(V(x - .92, 2.94, .98), V(x - .92, 4.83, -.53), .17, _trim, n: 4);
      }
    });
    b.at(-7.53, 0, z + s * 2.57, -quarter, () {
      final h = s < 0 ? 8.86 : 8.13;
      b.box(0, h / 2, 0, 2.05, h, 2.05, _stone, Ink.stone);
      for (final y in [2.96, 5.75, h - .22, h]) {
        b.box(0, y, 0, 2.29, .16, 2.29, _trim, Ink.stone);
      }
      for (int i = 0; i < 4; i++) {
        b.at(0, 0, 0, i * quarter, () {
          for (final k in sides) {
            b.lancet(.423 * k, 6.04, 1.05, .55, h - 6.42, _trim, 0x342921);
          }
          b.lancet(0, 3.31, 1.05, .73, 1.92, _trim, _light);
          b.box(.95, h / 2, 1.06, .23, h, .27, _trim, Ink.stone);
          b.post(.95, h, 1.01, .17, 1.02, _trim, top: 0, n: 5);
        });
      }
      b.lancet(0, .08, 1.06, 1.22, 2.39, _trim, 0x57362b, bars: 0);
      b.post(0, h, 0, 1.21, s < 0 ? 4.31 : 1.29, _slate, top: 0, n: 8);
      b.post(0, h + 1.23, 0, .038, s < 0 ? 3.48 : 1.17, 0xaf8840, n: 5);
      if (s > 0) {
        b.tri(V(0, 10.4, 0), V(.98, 10.06, 0), V(0, 9.88, 0), 0x983e27);
      }
    });
  }
  b.at(2.05, 0, z, 0, () {
    b.box(0, 2.54, 0, 2.84, 5.08, 7.78, _stone, Ink.stone);
    b.gable(2.84, 7.78, 5.07, 1.98, _stone, _slate, trim: _lead);
    for (final s in sides) {
      b.at(0, 0, 3.9 * s, s > 0 ? 0 : pi, () {
        b.lancet(0, .11, .02, 1.58, 2.75, _trim, _light);
        _rose(b, 4.02, .08, .84);
        for (final k in sides) {
          b.lancet(k * .36, 5.32, .04, .35, .86, _trim, _shade);
        }
      });
    }
    b.post(0, 6.36, 0, .96, 2.02, _stone, n: 8, angle: pi / 8);
    for (int i = 0; i < 8; i++) {
      b.at(0, 0, 0, i * pi / 4, () {
        b.lancet(0, 7.38, .90, .4, .83, _trim, _light);
      });
    }
    b.post(0, 8.36, 0, 1.19, 3.56, _slate, n: 8, top: 0);
  });
  b.post(5, 0, z, 2.14, 4.55, _stone, n: 12);
  b.post(5, 4.55, z, 2.32, 2.32, _slate, top: .48);
  for (int i = 0; i < 6; i++) {
    b.at(5, 0, z, (i + .5) * pi / 6, () {
      b.lancet(0, 1.33, 2.09, .66, 2.92, _trim, _light);
    });
  }
}

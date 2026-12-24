part of 'model.dart';

void _manor(Workshop b) {
  void block(double w, double d, double y, double top) {
    b.box(0, (y + top) / 2, 0, w, top - y, d, _siding, Ink.cedar);
    for (final s in sides) {
      for (final k in sides) {
        b.box(w / 2 * s, (y + top) / 2, d / 2 * k, .122, top - y, .122, _ink);
      }
    }
    for (final h in [top - .09, top + .031]) {
      b.box(0, h, 0, w + .2, .107, d + .19, h < top ? _ink : _trim);
    }
  }

  b.box(0, .20, -.15, 6.71, .7, 3.75, _stone, Ink.stone);
  b.at(0, 0, -.15, 0, () {
    block(6.6, 3.6, .48, 4.40);
    b.box(0, 2.6, 0, 6.73, .15, 3.74, _trim);
    for (final s in sides) {
      b.quad(
        V(-3.49, 4.48, s * 1.98),
        V(3.49, 4.48, s * 1.98),
        V(2.77, 5.88, s * 1.26),
        V(-2.77, 5.88, s * 1.26),
        _roof,
        Ink.tile,
      );
      b.quad(
        V(s * 3.49, 4.48, -1.98),
        V(s * 3.49, 4.48, 1.98),
        V(s * 2.77, 5.88, 1.26),
        V(s * 2.77, 5.88, -1.26),
        _roof,
        Ink.tile,
      );
      b.at(0, 0, 0, s * quarter, () {
        for (final x in [-.92, .58]) {
          for (final y in [.82, 2.87]) {
            b.lancet(x, y, 3.33, .62, 1.20, _ink, x > 0 ? 0xa7764a : _light);
          }
        }
      });
      b.box(0, 6.06, s * 1.17, 5.44, .028, .028, _ink);
      for (int i = 0; i < 30; i++) {
        b.post(
          -2.7 + i * .184,
          5.91,
          s * 1.17,
          .027,
          i % 3 == 0 ? .32 : .21,
          _ink,
          n: 4,
          top: 0,
        );
      }
    }
    b.box(0, 5.88, 0, 5.55, .13, 2.52, _trim);
    b.at(0, 0, 0, pi, () {
      for (int j = -2; j <= 2; j++) {
        for (final y in [.84, 2.86]) {
          b.lancet(j * 1.24, y, 1.837, .67, 1.32, _ink, _light);
        }
      }
    });
  });
  for (final (x, z, y) in [(-2.68, -1.04, 6.25), (.67, -1.38, 6.88)]) {
    b.box(x, y - .92, z, .53, 1.84, .57, _stone, Ink.stone);
    for (final h in [y - .22, y]) {
      b.box(x, h, z, .67, .11, .67, _trim);
    }
  }
  b.at(-1.53, 0, 1, 0, () {
    b.box(0, .26, 0, 2.78, .60, 3.42, _stone, Ink.stone);
    block(2.74, 3.32, .46, 4.64);
    b.gable(2.79, 3.37, 4.73, 2.13, _siding, _roof, trim: _trim);
    b.box(0, 2.49, 0, 2.84, .17, 3.42, _trim);
    for (final s in sides) {
      b.lancet(s * .47, 2.84, 1.68, .66, 1.35, _ink, s < 0 ? 0xcb8d4a : _light);
      b.beam(V(s * 1.27, 4.73, 1.78), V(0, 6.61, 1.78), .041, _ink);
      for (int j = 0; j < 6; j++) {
        b.wheel(
          s * (1.27 - .18 * j),
          4.89 + .27 * j,
          1.81,
          .091,
          .019,
          _trim,
          n: 9,
        );
      }
    }
    b.disc(0, 5.50, 1.71, .29, _light);
    b.wheel(0, 5.50, 1.76, .32, .058, _ink);
    for (int i = 0; i < 8; i++) {
      b.beam(
        V(0, 5.5, 1.78),
        V(.30 * sin(i * pi / 4), 5.5 + .30 * cos(i * pi / 4), 1.78),
        .018,
        _ink,
      );
    }
    for (final y in [.06, .55, 2.19]) {
      b.post(
        0,
        y,
        1.66,
        1.05,
        y == .55 ? 1.64 : .39,
        y == .55 ? _siding : _stone,
        n: 8,
        aspect: .62,
        angle: pi / 8,
      );
    }
    b.lancet(0, .76, 2.276, .81, 1.29, _ink, _light, bars: 2);
  });
  b.at(-3.59, 0, 1.05, 0, () {
    b.post(0, 0, 0, 1.18, .75, _stone, n: 8, angle: pi / 8);
    b.post(0, .62, 0, 1.15, 2.84, _siding, n: 8, angle: pi / 8);
    for (int i = 0; i < 8; i++) {
      b.at(0, 0, 0, i * pi / 4, () {
        b.lancet(0, .84, 1.08, .46, 2.32, _ink, _light);
      });
    }
    b.lathe(
      0,
      3.46,
      0,
      [(0, 0), (1.40, 0), (1.11, .24), (.11, 1.74), (.04, 1.96), (0, 2.47)],
      _roof,
      n: 8,
      start: pi / 8,
    );
  });
  b.at(2.13, 0, 1.08, 0, () {
    b.box(0, .30, 0, 1.98, .68, 2.04, _stone, Ink.stone);
    block(1.90, 1.93, .55, 5.13);
    block(2.01, 2.01, 5.17, 6.62);
    for (int i = 0; i < 4; i++) {
      b.at(0, 0, 0, i * quarter, () {
        b.lancet(0, 3.02, .988, .72, 1.52, _ink, _light);
        for (final s in sides) {
          b.lancet(.443 * s, 5.32, 1.023, .57, 1.06, _trim, _ink, bars: 0);
          for (int j = 0; j < 4; j++) {
            b.box(.443 * s, 5.46 + j * .125, 1.048, .56, .039, .054, _roof);
          }
        }
      });
    }
    b.box(0, 6.71, 0, 2.32, .16, 2.32, _ink);
    b.lathe(
      0,
      6.78,
      0,
      [
        (0, 0),
        (1.71, 0),
        (1.44, .22),
        (1.10, .55),
        (.22, 2.12),
        (.09, 2.49),
        (0, 2.62),
      ],
      _roof,
      n: 4,
      start: pi / 4,
    );
    for (int j = 0; j < 9; j++) {
      b.post(
        0,
        7.35 + .18 * j,
        0,
        1.12 - .101 * j,
        .028,
        _ink,
        n: 4,
        angle: pi / 4,
      );
    }
    b.post(0, 9.12, 0, .042, .89, _copper);
    b.box(0, 9.82, 0, .83, .045, .05, _copper);
    b.tri(V(.47, 9.82, 0), V(.29, 9.9, 0), V(.30, 9.75, 0), _copper);
  });
  b.at(.28, 0, 1.13, 0, () {
    block(1.05, .82, 4.54, 5.57);
    b.gable(1.10, .86, 5.60, .75, _siding, _roof, trim: _trim);
    b.lancet(0, 4.69, .44, .56, .74, _ink, _light);
  });
  b.lancet(.53, 2.89, 1.68, .79, 1.25, _ink, _light);
  b.lancet(.56, .48, 1.72, 1.27, 2.05, _ink, 0x604638);
  b.lancet(.56, 1.51, 1.79, .81, .79, _trim, _light, bars: 2);
  b.ball(.93, 1.41, 1.84, .052, .052, .052, _copper);
  _porch(b);
}

void _porch(Workshop b) {
  b.at(.99, 0, 2.38, 0, () {
    b.box(0, .26, 0, 3.52, .48, 1.47, _stone, Ink.stone);
    for (int i = 0; i < 23; i++) {
      b.box(
        -1.71 + i * .155,
        .552,
        0,
        .147,
        .136,
        1.48,
        i.isEven ? 0x62615a : 0x716c66,
        Ink.cedar,
      );
    }
    b.quad(
      V(-1.94, 2.48, .94),
      V(1.94, 2.48, .94),
      V(1.94, 3.18, -.9),
      V(-1.94, 3.18, -.9),
      _roof,
      Ink.tile,
    );
    b.box(0, 2.445, .88, 3.89, .14, .145, _trim);
    for (final x in [-1.63, -.92, .10, 1.62]) {
      b.lathe(
        x,
        .61,
        .70,
        [
          (.15, 0),
          (.15, .16),
          (.08, .22),
          (.08, .71),
          (.12, .75),
          (.068, .89),
          (.065, 1.58),
          (.16, 1.76),
          (.16, 1.82),
        ],
        _trim,
        n: 8,
      );
      for (final s in sides) {
        b.beam(V(x, 2.07, .7), V(x + s * .29, 2.39, .7), .042, _trim);
      }
    }
    for (final (x, w) in [(-1.27, .70), (.86, 1.52)]) {
      b.box(x, 1.23, .7, w, .074, .088, _trim);
      for (double i = .084; i < w; i += .14) {
        b.post(x - w / 2 + i, .61, .7, .028, .61, _trim, n: 5);
      }
    }
    for (int i = 0; i < 6; i++) {
      b.box(
        -.45,
        .458 - i * .141,
        .88 + .21 * i,
        1.11 + .064 * i,
        .23,
        .23,
        _stone,
        Ink.stone,
      );
    }
  });
}

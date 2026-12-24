part of 'model.dart';

extension _Building on _Shrine {
  void roof(
    double cx,
    double cz,
    double width,
    double front,
    double back,
    double y,
    double rise, {
    bool main = false,
  }) {
    final cols = main ? 48 : 20, rows = main ? 18 : 8;
    V point(double u, double t, double run) {
      final lift =
          math.pow((2 * u - 1).abs(), 4.1) * math.pow(1 - t, 2.25) * .285;
      final sag = math.sin(u * math.pi) * math.pow(1 - t, 3) * .032;
      return V(
        cx + (u - .5) * width,
        y + rise * (math.pow(t, 1.38) + lift - sag),
        cz + run * (1 - t),
      );
    }

    for (final run in [front, -back]) {
      for (int i = 0; i < cols; i++) {
        final u = i / cols, v = (i + 1) / cols;
        for (int j = 0; j < rows; j++) {
          final s = j / rows, t = (j + 1) / rows;
          final a = point(u, s, run),
              b = point(v, s, run),
              c = point(v, t, run),
              d = point(u, t, run);
          final color = i.isEven ? 0x485571 : 0x404d69;
          if (run > 0) {
            quad(a, b, c, d, color, Ink.tile, u, s, v, t);
          } else {
            quad(d, c, b, a, color, Ink.tile, u, t, v, s);
          }
          if (i == 0 || i == cols - 1) {
            final start = i == 0 ? a : b, end = i == 0 ? d : c;
            final drop = V(0, main ? .23 : .1, 0);
            quad(start, end, end - drop, start - drop, _dark, Ink.cedar);
            rod(start, end, main ? .044 : .022, _gold, sides: 5);
          }
        }
        final a = point(u, 0, run), b = point(v, 0, run);
        final down = V(0, main ? .2 : .11, 0);
        quad(a, b, b - down, a - down, _dark, Ink.cedar);
        rod(a, b, main ? .055 : .027, _ridge, sides: 6);
        if (main) {
          rod(a - down, b - down, .027, _gold, sides: 5);
          rod(a, a + V(0, 0, .06 * run.sign), .065, _ridge, sides: 7);
          if (i % 2 == 0) {
            box(a.x, a.y - .245, a.z - .11 * run.sign, .106, .125, .26, _red);
          }
        }
      }
    }
    final top = y + rise;
    box(
      cx,
      top + .06,
      cz,
      width + .18,
      main ? .23 : .12,
      main ? .32 : .17,
      _ridge,
    );
    box(cx, top + .184, cz, width + .25, .052, .1, main ? _gold : _tile);
    if (!main) return;
    for (final side in [-1.0, 1.0]) {
      final x = cx + side * width / 2;
      for (final sign in [-1.0, 1.0]) {
        final p = V(x, top + .67, cz + sign * .3);
        rod(V(x, top - .13, cz - sign * .12), p, .08, _dark, sides: 5);
        lump(x, p.y, p.z, .108, .13, .118, _gold);
      }
      for (final run in [front, -back]) {
        for (int j = 0; j < 18; j++) {
          final a = point(.5, j / 18, run)
                ..y -= .17
                ..x = x - side * 1.16,
              b = point(.5, (j + 1) / 18, run)
                ..y -= .17
                ..x = a.x;
          quad(a, b, V(a.x, 3.46, b.z), V(a.x, 3.46, a.z), _ivory, Ink.plaster);
          rod(a, b, .095, _red, sides: 5);
        }
      }
      box(x - side * 1.12, 4.5, cz, .14, 1.92, .17, _red);
    }
  }

  void hall() {
    box(0, 1.13, -2.68, 7.77, .2, 6.77, _dark, Ink.cedar);
    for (int i = 0; i < 14; i++) {
      box(
        (i - 6.5) * .55,
        1.243,
        -2.68,
        .538,
        .056,
        6.76,
        i.isEven ? 0xb87546 : 0xc68850,
        Ink.cedar,
      );
    }
    for (final side in [-1.0, 1.0]) {
      for (final z in [-5.72, -4.1, -2.58]) {
        final x = side * 3.55;
        post(x, z, 1.2, 3.6, .145, _red);
        post(x, z, 1.2, 1.4, .185, _stone);
        box(x, 3.41, z, .5, .19, .48, _red);
      }
      box(side * 3.54, 2.35, -4.14, .14, 2.2, 3.14, _ivory, Ink.plaster);
      shoji(side * 3.65, 2.43, -4.14, 2.6, 1.32, side: true);
      box(side * 3.6, 1.57, -4.14, .16, .6, 3.12, _cedar, Ink.cedar);
      for (final z in [-2.58, -5.72]) {
        box(side * 2.36, 2.41, z, 2.36, 2.08, .14, _ivory, Ink.plaster);
        shoji(side * 2.36, 2.42, z + (z < -4 ? -.11 : .11), 1.84, 1.27);
        box(side * 2.36, 1.56, z, 2.36, .56, .22, _cedar, Ink.cedar);
      }
      shoji(side * .6, 2.34, -5.73, 1.19, 2.08);
      shoji(side * .86, 2.33, -2.58, .61, 2.06);
      box(side * 1.24, 2.32, -2.5, .14, 2.25, .21, _red);
      lantern(side * 2.34, 2.64, .89, .29);
      post(side * 2.34, .89, 2.85, 3.56, .021, _dark);
      for (int i = 0; i < 5; i++) {
        final z = -2.12 + i * .72;
        box(side * 3.69, 1.68, z, .12, .89, .12, _red);
        box(side * 3.69, 2.13, z, .16, .12, .16, _gold);
      }
      for (final y in [1.53, 1.85, 2.04]) {
        box(side * 3.69, y, -.67, .12, .1, 3.22, y > 2 ? _dark : _red);
        box(side * 2.57, y, .84, 2.2, .1, .1, y > 2 ? _dark : _red);
      }
    }
    box(0, 2.32, -4.85, 3, 2.2, .14, _dark);
    box(0, 1.78, -3.65, 2.53, .19, .85, _red);
    for (final x in [-.58, 0.0, .58]) {
      lantern(x, 2.05, -3.52, .14);
    }
    for (final z in [1.02, -2.58, -5.72]) {
      box(0, 3.49, z, 8.22, .29, .26, _red, Ink.cedar);
      box(0, 3.67, z, 8.74, .16, .43, _dark, Ink.cedar);
      box(0, 3.32, z, 7.84, .058, .31, _gold);
    }
    for (final x in [-3.4, -1.14, 1.14, 3.4]) {
      post(x, 1.02, 1.17, 3.5, .132, _red);
      post(x, 1.02, 1.15, 1.43, .19, _stone);
      post(x, 1.02, 1.43, 1.49, .156, _gold);
      for (int i = 0; i < 3; i++) {
        box(
          x,
          3.12 + i * .17,
          1.04,
          .41 + i * .28,
          .13,
          .4 + i * .12,
          i == 1 ? _gold : _red,
        );
      }
    }
    for (int i = 0; i < 7; i++) {
      box(
        0,
        1.18 + i * .071,
        1.61 - i * .16,
        2.78,
        .092,
        .21,
        _cedar,
        Ink.cedar,
      );
    }
    box(0, 1.65, .53, 1.29, .69, .69, _cedar, Ink.cedar);
    for (int i = -5; i <= 5; i++) {
      box(i * .115, 2.017, .53, .062, .061, .74, _dark);
    }
    for (var i = 0; i < 19; i++) {
      post(
        0,
        1.32,
        1.46 + i * .09,
        1.55 + i * .09,
        .047,
        i.isEven ? _ivory : _red,
      );
    }
    lump(0, 3.2, 1.32, .21, .22, .21, _gold);
    for (int i = -13; i < 13; i++) {
      double sag(int j) => 2.89 + .37 * _sq(j / 13);
      rod(
        V(i * .258, sag(i), 1.21),
        V((i + 1) * .258, sag(i + 1), 1.21),
        .06,
        0xe3bb74,
        sides: 6,
      );
      if (i % 3 == 0) {
        box(i * .258, sag(i) - .12, 1.21, .094, .23, .025, _ivory);
        box(i * .258 - .058, sag(i) - .26, 1.21, .102, .17, .024, _ivory);
      }
    }
    roof(0, -4.07, 9.9, 5.79, 3.23, 3.92, 1.58, main: true);
  }
}

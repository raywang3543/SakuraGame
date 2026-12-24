part of 'model.dart';

// Counter and plinth share a rounded horizontal silhouette.
void _slab(
  Workshop b,
  double w,
  double d,
  double h,
  double y,
  double z,
  int col,
) {
  const r = .20;
  final loop = <V>[];
  for (int i = 0; i < 4; i++) {
    for (int j = 0; j <= 5; j++) {
      final a = i * quarter + j * pi / 10;
      loop.add(
        V(
          (w / 2 - r) * (i < 2 ? 1 : -1) + r * sin(a),
          y - h / 2,
          z + (d / 2 - r) * (i == 0 || i == 3 ? 1 : -1) + r * cos(a),
        ),
      );
    }
  }
  final up = V(0, h, 0), o = V(0, y - h / 2, z);
  for (int i = 0; i < loop.length; i++) {
    final p = loop[i], q = loop[(i + 1) % loop.length];
    b.quad(p, q, q + up, p + up, col);
    b.tri(o, q, p, col);
    b.tri(o + up, p + up, q + up, col);
  }
}

void _cabinet(Workshop b) {
  _slab(b, 5.34, 3.38, .14, .08, .06, _deep);
  _slab(b, 5.49, 3.46, .15, .19, .06, _moss);
  _slab(b, 5.34, 3.35, .045, .285, .06, _brass);
  _slab(b, 5.30, 3.31, .115, .343, .06, _pale);
  _slab(b, 5.18, 3.20, .85, .78, .06, _moss);
  _slab(b, 5.22, 3.26, .105, 1.225, .06, _pale);
  _slab(b, 5.51, 3.50, .065, 1.30, .14, _brass);
  _slab(b, 5.62, 3.55, .15, 1.397, .15, 0xe8b57c);
  for (final s in sides) {
    b.at(2.57 * s, 0, 0, s * quarter, () {
      for (final k in sides) {
        b.window(.68 * k, .78, .05, 1.14, .62, _pale, _sage, cross: false);
      }
    });
  }
  for (final x in [-1.64, 0.0, 1.64]) {
    b.window(x, .795, 1.71, 1.41, .61, _pale, _sage, cross: false);
    if (x != 0) {
      for (int i = -4; i <= 4; i++) {
        b.box(
          x + .099 * i,
          .798,
          1.765,
          .04,
          .37 - .017 * i.abs(),
          .031,
          _pale,
        );
      }
    }
  }
  _sign(b, .795, 1.83, 'S & S', 1.06, .35);
  // Each arch is a curved cornice with two vertical jambs.
  void arch(double rx, double ry, double edge, double z, double d, int col) {
    for (final s in sides) {
      b.box(s * (rx - edge / 2), 2.54, z - d / 2, edge, 2.14, d, col);
    }
    for (int i = 0; i < 36; i++) {
      V p(int j, double e, double t) =>
          V((rx - e) * cos(pi * j / 36), 3.61 + (ry - e) * sin(pi * j / 36), t);
      final a = p(i, 0, z),
          q = p(i + 1, 0, z),
          l = p(i, edge, z),
          r = p(i + 1, edge, z);
      final back = V(0, 0, d);
      b.quad(a, q, r, l, col);
      b.quad(q, a, a - back, q - back, col);
      b.quad(l, r, r - back, l - back, col);
      b.quad(a - back, l - back, r - back, q - back, col);
    }
  }

  arch(2.44, 1.58, .47, .46, 1.75, _moss);
  arch(2.466, 1.605, .48, .59, .20, _pale);
  arch(2.347, 1.49, .37, .69, .15, _cream);
  arch(2.244, 1.39, .29, .78, .14, _sage);
  arch(2.065, 1.21, .12, .84, .083, _rose);
  for (final s in sides) {
    b.at(2.44 * s, 0, -.41, s * quarter, () {
      for (final k in sides) {
        b.window(k * .35, 2.55, .04, .51, 1.87, _pale, _sage, cross: false);
      }
    });
    for (final y in [1.64, 3.49]) {
      b.box(s * 2.17, y, .83, .49, .16, .17, _cream);
    }
    for (int j = -1; j <= 1; j++) {
      b.box(s * 2.17 + j * .092, 2.56, .85, .036, 1.64, .042, _pale);
    }
  }
  for (int i = -7; i <= 7; i++) {
    final x = i * .26, h = 2.16 + 1.13 * sqrt(1 - pow(x / 1.98, 2));
    b.box(
      x,
      1.47 + h / 2,
      -1.19,
      .258,
      h,
      .15,
      i.isEven ? 0xc87e56 : 0xd38d62,
      Ink.cedar,
    );
  }
  for (final y in [1.66, 2.71]) {
    b.box(0, y, -.91, 3.78, .09, .52, _brass);
    for (int i = -4; i <= 4; i++) {
      final h = .29 + .09 * (i % 3);
      b.post(.38 * i, y + .05, -.91, .136, h, i.isEven ? 0xf8deb0 : 0xd87858);
      b.post(.38 * i, y + .05 + h, -.91, .145, .058, _brass);
      b.panel(.38 * i, y + .21, -.767, .15, .099, _cream);
    }
  }
  _sign(b, 4.672, .89, 'SUCRE & SOIE', 2.02, .51);
  _awning(b);
}

void _sign(Workshop b, double y, double z, String text, double w, double h) {
  b.at(0, y, z, 0, () {
    b.box(0, 0, 0, w, h, .11, _wine);
    b.box(0, 0, .049, w - .05, h - .05, .06, _brass);
    b.box(0, 0, .081, w - .10, h - .10, .04, _cream);
    const strokes = {
      'S': '203586',
      'U': '0682',
      'C': '2068',
      'R': '602538',
      'E': '2068 34',
      '&': '8531023675',
      'O': '02860',
      'I': '02 17 68',
    };
    final step = min(w * .84 / text.length, h * .427);
    for (int i = 0; i < text.length; i++) {
      final x = step * (i - (text.length - 1) / 2);
      for (final line in (strokes[text[i]] ?? '').split(' ')) {
        final path = <V>[];
        for (final k in line.codeUnits) {
          final j = k - 48;
          path.add(
            V(x + (j % 3 - 1) * step * .34, (1 - j ~/ 3) * step * .68, .112),
          );
        }
        b.path(path, .011, _wine);
      }
    }
  }, pin: true);
}

void _awning(Workshop b) {
  for (int i = 0; i < 11; i++) {
    final col = i.isEven ? _rose : _cream;
    V point(int a, int j) {
      final u = a / 8, v = j / 8, l = pow(sin(pi * u), 2).toDouble();
      return V(
        ((i + u) * 2 / 11 - 1) * (2.335 + .297 * v),
        4.121 - .468 * v + .092 * sin(pi * v) + .057 * l,
        .806 + 1.253 * v + .021 * l * v,
      );
    }

    for (int a = 0; a < 8; a++) {
      for (int j = 0; j < 8; j++) {
        b.quad(
          point(a, j),
          point(a + 1, j),
          point(a + 1, j + 1),
          point(a, j + 1),
          col,
        );
      }
      V edge(int k) =>
          point(k, 8) - V(0, .153 + .132 * sqrt(sin(k * pi / 8)), 0);
      b.quad(point(a, 8), point(a + 1, 8), edge(a + 1), edge(a), col);
      b.beam(edge(a), edge(a + 1), .014, i.isEven ? 0xb74757 : 0xf5ca89);
    }
  }
}

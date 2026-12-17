import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

/// A sprite is stored relative to the same pivot on every horizontal slice.
/// All artwork is generated once, including the shading on the sides.
class Slice {
  Slice(this.source, this.dx, this.dy, this.z);
  final Rect source;
  final double dx, dy, z;
}

class Sheet {
  static const width = 2048;
  final _rgba = Uint8List(width * width * 4);
  int _x = 1, _y = 1, _bottom = 1;

  Slice add(
    int left,
    int top,
    int w,
    int h,
    int z,
    int Function(int, int) pixel,
  ) {
    if (_x + w >= width) {
      _x = 1;
      _y = _bottom + 2;
    }
    if (_y + h >= width) throw StateError('Coral Cay sprite sheet overflow');
    for (int y = 0; y < h; y++) {
      for (int x = 0; x < w; x++) {
        final color = pixel(x + left, y + top);
        if (color == 0) continue;
        final i = ((_y + y) * width + _x + x) * 4;
        _rgba[i] = color >> 16;
        _rgba[i + 1] = color >> 8;
        _rgba[i + 2] = color;
        _rgba[i + 3] = 255;
      }
    }
    final rect = Rect.fromLTWH(
      _x.toDouble(),
      _y.toDouble(),
      w.toDouble(),
      h.toDouble(),
    );
    _x += w + 2;
    _bottom = max(_bottom, _y + h);
    return Slice(rect, left.toDouble(), top.toDouble(), z.toDouble());
  }

  Future<Image> bake() {
    final result = Completer<Image>();
    decodeImageFromPixels(
      _rgba,
      width,
      _bottom + 1,
      PixelFormat.rgba8888,
      result.complete,
    );
    return result.future;
  }
}

enum Effect { lantern, chimney }

class Model {
  Model(this.x, this.y, this.base, {this.afloat = false, this.effect});
  final bool afloat;
  final Effect? effect;
  final int x, y, base;
  final slices = <Slice>[];
  double depth = 0;
  final _planes = <int, Map<Point<int>, int>>{};

  void dot(int x, int y, int z, int rgb) {
    (_planes[z] ??= {})[Point(x, y)] = rgb;
  }

  void box(int x0, int y0, int z0, int x1, int y1, int z1, int color) {
    for (int z = z0; z <= z1; z++) {
      for (int y = y0; y <= y1; y++) {
        for (int x = x0; x <= x1; x++) {
          dot(x, y, z, color);
        }
      }
    }
  }

  void disk(
    int cx,
    int cy,
    int z,
    double r,
    List<int> colors, {
    double hole = 0,
  }) {
    final n = r.ceil();
    for (int v = -n; v <= n; v++) {
      for (int u = -n; u <= n; u++) {
        final d = u * u + v * v;
        if (d > r * r || d < hole * hole) continue;
        final t = ((u - v * .6) / r + 1.15) / 2.3;
        dot(
          cx + u,
          cy + v,
          z,
          colors[(t * colors.length).floor().clamp(0, colors.length - 1)],
        );
      }
    }
  }

  void pack(Sheet sheet, Set<Point<int>> shade) {
    for (final z in _planes.keys.toList()..sort()) {
      final pixels = _planes[z]!;
      int l = 999, t = 999, r = -999, b = -999;
      for (final p in pixels.keys) {
        l = min(l, p.x);
        r = max(r, p.x);
        t = min(t, p.y);
        b = max(b, p.y);
        shade.add(
          Point(x + p.x + (z * .55).round(), y + p.y - (z * .29).round()),
        );
      }
      slices.add(
        sheet.add(
          l,
          t,
          r - l + 1,
          b - t + 1,
          z,
          (a, b) => pixels[Point(a, b)] ?? 0,
        ),
      );
    }
    _planes.clear();
  }
}

// Sunlit ivory, vermilion, slate and brass.
const ivory = [0xfff8ce, 0xfff4dc, 0xf8d9b3, 0xd3a7a1, 0x997d91];
const red = [0xff9160, 0xff5941, 0xe43c39, 0xad2540, 0x71233f];
const iron = [0x627991, 0x3a536e, 0x27374e, 0x222740];
const gold = [0xfff9a9, 0xffd250, 0xe28038];
const ink = 0x28243c;

Model lighthouse() {
  final m = Model(-28, -21, 13, effect: Effect.lantern);
  for (int z = 0; z < 108; z++) {
    final (radius, colors) = switch (z) {
      < 3 => (21.0, iron),
      < 6 => (20.0, ivory),
      < 9 => (19.0, red),
      < 68 => (
        18 - (z - 9) * .096,
        (z >= 23 && z < 36 || z >= 50 && z < 62) ? red : ivory,
      ),
      < 71 => (13.0, iron),
      < 74 => (z - 57.0, red),
      < 77 => (18.0, iron),
      77 => (17.0, ivory),
      < 81 => (11.0, iron),
      < 94 => (10.0, gold),
      < 96 => (14.0, iron),
      < 106 => (14 - (z - 96) * 1.26, red),
      _ => (2.0, iron),
    };
    m.disk(0, 0, z, radius, colors);
    if (z > 77 && z <= 86) {
      if (z == 86 || z == 82) m.disk(0, 0, z, 17.8, iron, hole: 16.4);
      for (int i = 0; i < 14; i++) {
        m.disk(
          (17 * cos(i * pi / 7)).round(),
          (17 * sin(i * pi / 7)).round(),
          z,
          1,
          [ink],
        );
      }
    }
    if (z >= 81 && z < 94) {
      for (int i = 0; i < 8; i++) {
        m.disk(
          (10 * cos(i * pi / 4)).round(),
          (10 * sin(i * pi / 4)).round(),
          z,
          1,
          iron,
        );
      }
    }
    // Recessed windows on four faces, with a door facing the landing.
    for (int i = 0; i < 4; i++) {
      final h = i.isEven ? 41 : 14;
      final door = i == 1;
      final dz = z - (door ? 5 : h);
      final w = door ? 4 : 2;
      if (dz < 0 || dz > (door ? 14 : 8)) continue;
      for (int j = -w - 1; j <= w + 1; j++) {
        final frame = j.abs() > w || dz == 0 || dz == (door ? 14 : 8);
        final outer = door ? 20 : radius.ceil() + 1;
        final c = frame
            ? ink
            : door
            ? (j.isEven ? 0x945039 : 0xba6841)
            : dz == 5
            ? ink
            : 0x4686a1;
        for (int u = radius.floor() - 2; u <= outer; u++) {
          m.dot([u, j, -u, j][i], [j, u, j, -u][i], z, c);
        }
      }
    }
  }
  m.box(2, 20, 11, 3, 20, 12, 0xffc14b);
  m.box(0, 0, 107, 0, 0, 120, ink);
  m.disk(0, 0, 120, 1.7, gold);
  for (int i = 1; i < 18; i++) {
    final tip = (i * .21).floor();
    m.box(i, 0, 112 + tip, i, 0, 119 - tip, i < 4 ? 0xffedba : 0xf73836);
  }
  for (int i = 0; i < 5; i++) {
    m.box(-6, 17, 0, 6, 25 - i * 2, i, 0xb99480);
    m.box(-6, 24 - i * 2, i, 6, 25 - i * 2, i, 0xffdbab);
  }
  return m;
}

Model cottage() {
  final m = Model(34, -5, 13, effect: Effect.chimney);
  m.box(-23, -16, 0, 23, 16, 3, 0x824552);
  m.box(-21, -15, 4, 21, 15, 25, 0xffdc99);
  m.box(18, -15, 4, 21, 15, 25, 0xc57458);
  for (final side in [-1, 1]) {
    final y = side * 16;
    for (final x in [-20, -6, 6, 20]) {
      m.box(x - 1, y, 3, x, y, 24, 0x9b4636);
    }
    for (final x in [-13, 13]) {
      m.box(x - 4, y, 10, x + 4, y, 20, 0x69384a);
      m.box(x - 3, y, 11, x + 3, y, 19, 0x24748a);
      m.box(x - 3, y, 16, x + 3, y, 19, 0x72d6d6);
      m.box(x, y, 11, x, y, 19, 0xffefb5);
      m.box(x - 4, y, 14, x + 4, y, 14, 0xffefb5);
      m.box(x - 5, y - 1, 9, x + 5, y + 1, 10, 0x93402e);
    }
    m.box(-4, y, 3, 4, y, 18, 0x6f3032);
    m.box(-3, y, 4, 3, y, 17, 0x127079);
    m.box(-2, y, 12, 2, y, 16, 0xffcf67);
    m.box(2, y, 9, 2, y, 10, 0xffde61);
    final x = side * 22;
    m.box(x, -5, 10, x, 5, 20, 0x853742);
    m.box(x, -4, 11, x, 4, 19, 0x24647b);
    m.box(x, 0, 11, x, 0, 19, 0xffdb8e);
    m.box(x, -5, 14, x, 5, 14, 0xffdb8e);
  }
  for (int i = 0; i <= 21; i++) {
    final y = 21 - i;
    final z = 23 + i;
    m.box(-21, -y, z, 21, y, z, 0xe89562);
    for (final side in [-1, 1]) {
      for (int x = -25; x <= 25; x++) {
        final c = x.abs() >= 24
            ? 0x743445
            : i == 0
            ? ink
            : red[(side < 0 ? 2 : 0) +
                  (i % 4 == 1
                      ? 2
                      : x % 5 == 0
                      ? 0
                      : 1)];
        m.box(x, side * y - 1, z, x, side * y + 1, z, c);
      }
    }
  }
  m.box(-26, -1, 45, 26, 1, 46, 0x8e3241);
  m.box(-26, -1, 47, 26, 1, 47, 0xff9d58);
  m.box(10, -9, 32, 15, -4, 50, 0xa74b42);
  m.box(10, -9, 32, 11, -4, 50, 0xf1945e);
  m.box(9, -10, 50, 16, -3, 52, 0x703149);
  m.box(10, -9, 53, 15, -4, 53, ink);
  return m;
}

Model palm(int x, int y, int base, int height, int seed) {
  final m = Model(x, y, base);
  final rng = Random(seed);
  final lean = rng.nextInt(22) - 11;
  for (int i = 0; i <= height; i++) {
    m.disk(
      (lean * pow(i / height, 1.6)).round(),
      0,
      i,
      3.4 - i / height,
      i % 5 == 0
          ? [0xa56242, 0x5e3440]
          : [0xffb457, 0xbb6839, 0x894333, 0x623744],
    );
  }
  for (int i = 0; i < 12; i++) {
    final angle = i * 2.4;
    final length = height * (.41 + rng.nextDouble() * .25);
    final high = i >= 7;
    final colors = high
        ? [0xe7f353, 0x9bd82b, 0x4fb431]
        : [0x81d627, 0x229845, 0x097554];
    for (int j = 0; j < length; j++) {
      final t = j / length;
      final z =
          height +
          (sin(t * pi) * (high ? 12 : 7) - t * t * (high ? 2 : 12)).round();
      final w = (sin(pi * t) * 4 + 1).round();
      for (int k = -w; k <= w; k++) {
        if (j % 4 == 0 && k.abs() >= w - 1) continue;
        final u = lean + (j * cos(angle) - k * sin(angle)).round();
        final v = (j * sin(angle) + k * cos(angle)).round();
        final h = z - k.abs() ~/ 2;
        m.box(
          u,
          v,
          h - 1,
          u + 1,
          v + 1,
          h,
          colors[k == 0
              ? 0
              : k < 0
              ? 1
              : 2],
        );
      }
    }
  }
  for (final dx in [-3, 2]) {
    for (int j = -2; j <= 2; j++) {
      m.disk(lean + dx, 2, height - 2 + j, 3 - j.abs() * .5, [
        0xd47730,
        0x823b2c,
      ]);
    }
  }
  return m;
}

Model pier() {
  final m = Model(12, 90, 0);
  for (int i = -28; i <= 36; i += 4) {
    m.box(-10, i, 4, 10, i + 3, 4, 0x743849);
    m.box(-10, i, 5, 10, i + 2, 5, i % 12 == 0 ? 0xd47c43 : 0xef9e55);
    m.box(-9, i, 5, 8, i, 5, 0xffc777);
  }
  for (int i = -24; i <= 36; i += 15) {
    for (final x in [-10, 10]) {
      for (int z = 0; z < 11; z++) {
        m.disk(
          x,
          i,
          z,
          2.4,
          z == 10
              ? ivory
              : z == 8
              ? gold
              : [0x944932, 0x612e35],
        );
      }
    }
  }
  return m;
}

Model sailboat() {
  final m = Model(49, 110, 0, afloat: true);
  for (int z = 0; z < 10; z++) {
    for (int x = -17; x <= 18; x++) {
      final w = (5 + z * .35 - pow((x + 3) / 8, 2)).round();
      if (w <= 0) continue;
      m.box(
        x,
        -w,
        z,
        x,
        w,
        z,
        z < 3
            ? 0xa1243c
            : z == 6
            ? 0x13405a
            : z == 9
            ? 0xac593f
            : 0xffefd0,
      );
      if (z == 9 && w >= 3) m.box(x, 2 - w, z, x, w - 2, z, 0x512c39);
    }
  }
  m.box(1, 0, 10, 2, 0, 43, ink);
  for (int i = 0; i < 28; i++) {
    final y = (sin(i * .12) * 4).round();
    final w = 15 - i ~/ 2;
    m.box(
      -w,
      y,
      12 + i,
      0,
      y + 1,
      12 + i,
      i ~/ 6 % 2 == 0 ? 0xff5940 : 0xfff6ce,
    );
    if (w > 4) m.box(3, -1, 12 + i, w, 0, 12 + i, 0xfff4ce);
  }
  m.box(-6, 0, 41, 1, 0, 43, 0xffc42e);
  return m;
}

Model rock(int x, int y, int base, int r, {bool shrub = false}) {
  final m = Model(x, y, base);
  final rand = Random(x * y);
  for (int i = 0; i < 5; i++) {
    final a = i * 2.4;
    final u = (cos(a) * r * .78).round(), v = (sin(a) * r * .78).round();
    final h = (r * (.6 + rand.nextDouble())).round();
    for (int z = 0; z < h; z++) {
      final w = sqrt(1 - pow(z / h, 2)) * r * .8;
      m.disk(
        u,
        v,
        z,
        w,
        shrub
            ? (z > h * .7
                  ? [0xd8ee4e, 0x88cc31, 0x389533]
                  : [0x85ca2a, 0x429b28, 0x14784a, 0x125852])
            : (z > h * .7
                  ? [0xffedc1, 0xccb69d, 0x977f85]
                  : [0xbca09d, 0x856879, 0x594e69, 0x403c5a]),
      );
    }
    if (shrub) m.disk(u, v, h, 1.5, i.isEven ? red : ivory);
  }
  return m;
}

List<Model> buildVillage() => [
  lighthouse(),
  cottage(),
  pier(),
  sailboat(),
  palm(-77, 3, 13, 43, 4),
  palm(-62, 32, 13, 33, 14),
  palm(79, -12, 13, 41, 7),
  palm(87, 29, 3, 29, 12),
  palm(17, -48, 13, 32, 13),
  palm(-106, -49, 3, 31, 28),
  for (final (x, y, r) in [
    (-50, -24, 9),
    (-36, -47, 8),
    (-6, -39, 10),
    (56, -27, 8),
    (59, 14, 6),
    (-71, 14, 8),
    (-31, 30, 6),
    (38, 28, 5),
    (66, 3, 7),
    (-17, -45, 6),
  ])
    rock(x, y, 13, r, shrub: true),
  for (final (x, y, r) in [
    (-112, 43, 9),
    (-130, 35, 5),
    (115, -39, 12),
    (133, -34, 5),
    (95, -85, 7),
    (-80, 82, 6),
    (-64, 90, 3),
    (119, 55, 4),
    (-4, -102, 6),
    (82, 93, 4),
    (-146, -28, 5),
  ])
    rock(x, y, 0, r),
  for (final (x, y, r) in [
    (-90, 24, 5),
    (-40, 62, 4),
    (58, 52, 5),
    (90, -38, 4),
    (-78, -56, 6),
  ])
    rock(x, y, 3, r),
];

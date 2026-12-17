import 'dart:math';
import 'dart:typed_data';

import 'sprites.dart';

/// Samples live at the centres of logical cells. The display tiles sit
/// half a cell away on both axes, with bits NW, NE, SW, SE respectively.
class DualGrid {
  static const step = 10, n = 32, radius = n * step ~/ 2;
  final heights = Float64List((n + 1) * (n + 1));

  DualGrid() {
    for (int j = 0; j <= n; j++) {
      for (int i = 0; i <= n; i++) {
        final x = i * step - radius, y = j * step - radius;
        double oval(int cx, int cy, int w, int h) =>
            (1 - sqrt(pow((x - cx) / w, 2) + pow((y - cy) / h, 2))) * min(w, h);
        heights[j * (n + 1) + i] =
            [
              oval(-16, -5, 99, 78),
              oval(51, -4, 61, 60),
              oval(-94, -38, 34, 30),
              oval(8, 47, 38, 41),
              oval(76, 24, 26, 25),
            ].reduce(max) +
            3 * sin(x * .11 + y * .07) +
            3 * cos(y * .16 - x * .04);
      }
    }
  }

  int mask(int i, int j, double level) {
    final k = j * (n + 1) + i;
    return (heights[k] >= level ? 1 : 0) |
        (heights[k + 1] >= level ? 2 : 0) |
        (heights[k + n + 1] >= level ? 4 : 0) |
        (heights[k + n + 2] >= level ? 8 : 0);
  }

  // Rasterise the 16 transition tiles once. Adjacent masks always interpolate
  // the same pair of values along a common edge, including saddle cases.
  static final tiles = List.generate(
    16,
    (bits) => List.generate(step * step, (p) {
      final u = (p % step + .5) / step, v = (p ~/ step + .5) / step;
      final top = (bits & 1) * (1 - u) + ((bits >> 1) & 1) * u;
      final bottom = ((bits >> 2) & 1) * (1 - u) + ((bits >> 3) & 1) * u;
      return top * (1 - v) + bottom * v >= .5;
    }),
  );

  Uint8List bands() {
    final data = Uint8List(4 * radius * radius);
    const levels = [-22.0, -13.0, -6.0, 0.0, 5.0, 14.0, 19.0, 23.0];
    for (int j = 0; j < n; j++) {
      for (int i = 0; i < n; i++) {
        for (int k = 0; k < levels.length; k++) {
          final tile = tiles[mask(i, j, levels[k])];
          for (int y = 0; y < step; y++) {
            for (int x = 0; x < step; x++) {
              if (tile[y * step + x]) {
                data[(j * step + y) * 2 * radius + i * step + x] = k + 1;
              }
            }
          }
        }
      }
    }
    return data;
  }
}

class Shore {
  final grid = DualGrid();
  final ground = <Slice>[], foam = <Slice>[];
  late final Uint8List bands;
  late final Slice map;
  static const r = DualGrid.radius;
  int band(int x, int y) =>
      x < -r || x >= r || y < -r || y >= r ? 0 : bands[(y + r) * 2 * r + x + r];

  Shore(Sheet sheet, Set<Point<int>> shade) {
    bands = grid.bands();
    final rng = Random(77);
    int pixel(int x, int y, int z) {
      final b = band(x, y);
      final shadow = shade.contains(Point(x, y));
      final d = rng.nextDouble();
      final noise =
          sin(x * .29 + y * .37) +
          cos(x * .16 - y * .29) +
          sin(y * .57 - x * .05);
      if (z == 0) {
        return switch (b) {
          0 => 0,
          1 => noise > 1 ? 0x159cc3 : 0x1096bc,
          2 => noise > 1.35 ? 0x29cec9 : 0x18bdc7,
          3 => noise > 1.3 ? 0x83f1d5 : 0x47deda,
          _ => 0xa5f5d6,
        };
      }
      if (b < 4) return 0;
      if (z < 3) return z == 1 ? 0xe4a970 : 0xffcb7b;
      if (z == 3) {
        final rim = band(x + 2, y + 2) < 4 || band(x - 2, y - 2) < 4;
        if (rim) return 0xfff2bc;
        if (shadow || b == 6) return d < .07 ? 0xd68c61 : 0xf6b56c;
        if (d < .024) return d < .012 ? 0xe89c5c : 0xfff3bb;
        return b == 4
            ? 0xffd684
            : noise > 1.7
            ? 0xffe293
            : 0xffe9a5;
      }
      // Gap in the terrace for the stairs to the landing stage.
      if (b < 7 ||
          (y >= 34 && (x - 12).abs() <= 8 && z > max(3, 13 - (y - 34) ~/ 3))) {
        return 0;
      }
      if (y >= 34 && (x - 12).abs() <= 8) {
        return y % 3 == 0 ? 0xb97350 : 0xffc779;
      }
      if (z < 12) {
        if (z == 11 || z == 10 && noise > 0) return 0x587734;
        final rock = sin((x ~/ 5) * 9 + y ~/ 6) + cos(y ~/ 6 + x ~/ 8);
        return [
          0x89464a,
          0xb86243,
          0xdf8448,
          0xffac55,
        ][((z - 4) ~/ 3 + (rock * .85).round()).clamp(0, 3)];
      }
      if (z == 12) return 0x77a82b;
      final trail =
          (y >= -5 &&
              y < 37 &&
              (x - 12 - 22 * exp(-pow((y - 12) / 9, 2))).abs() < 5 + noise) ||
          (x >= -28 &&
              x < 15 &&
              (y - 7 - 4 * sin(x * .13)).abs() < 4.5 + noise);
      if (trail) {
        return shadow
            ? 0xbf874a
            : d < .12
            ? 0xf6b953
            : 0xffdc84;
      }
      if (shadow) return noise > 1 ? 0x308841 : 0x489c31;
      if (b == 7) return noise > 1 ? 0xc3e635 : 0xa2d537;
      if (d < .017) return d < .009 ? 0xfffaac : 0xffaa28;
      if (d < .05) return 0x69b02f;
      return noise > 1.2
          ? 0xa4dc35
          : noise < -1.5
          ? 0x7ec12a
          : 0x93cf2b;
    }

    for (int z = 0; z <= 13; z++) {
      ground.add(sheet.add(-r, -r, 2 * r, 2 * r, z, (x, y) => pixel(x, y, z)));
    }
    // Keep the inspection map free of buildings, stairs and cast shadows.
    map = sheet.add(
      -r,
      -r,
      2 * r,
      2 * r,
      0,
      (x, y) => switch (band(x, y)) {
        < 4 => 0,
        4 => 0xffd684,
        5 || 6 => 0xffe9a5,
        7 => 0xa2d537,
        _ => 0x93cf2b,
      },
    );
    for (int frame = 0; frame < 6; frame++) {
      foam.add(
        sheet.add(-r, -r, 2 * r, 2 * r, 0, (x, y) {
          if (band(x, y) >= 4 || band(x, y) < 2) return 0;
          final t = frame * pi / 3 + x * .11 + y * .08;
          final width = (2.6 + 1.5 * sin(t)).round();
          bool near(int d) =>
              band(x - d, y) >= 4 ||
              band(x + d, y) >= 4 ||
              band(x, y + d) >= 4 ||
              band(x, y - d) >= 4;
          if (near(width)) return 0xf0ffea;
          if (near(width + 2) && rng.nextDouble() < .16) return 0xbafff1;
          if (near(width + 7) &&
              !near(width + 6) &&
              cos(x * .07 - y * .12 + frame * pi / 3) > .18) {
            return 0x92f9e6;
          }
          return 0;
        }),
      );
    }
  }
}

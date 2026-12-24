part of 'model.dart';

extension _Architecture on _Station {
  // All elevations face local +Z. Separate the joints from the brick faces
  // without emitting a closed cuboid per individual brick.
  void masonry(
    double width,
    double depth,
    double bottom,
    double height, {
    bool brick = false,
  }) {
    box(
      0,
      bottom + height / 2,
      0,
      width,
      height,
      depth,
      brick ? 0xcb8970 : 0xc6b69e,
      Ink.stone,
    );
    final rows = (height / (brick ? .207 : .45)).round();
    final dy = height / rows;
    final palette = brick
        ? const [0xac4c35, 0xb7533d, 0xb84b36, 0xa34232, 0xb04d39]
        : const [0xe6d8bb, 0xe8dabc, 0xe4d5b9, 0xeedec4, 0xe7dabf];
    for (int side = 0; side < 4; side++) {
      final w = side.isEven ? width : depth,
          z = (side.isEven ? depth : width) / 2;
      final dx = w / (w / (brick ? .45 : .95)).round();
      place(0, 0, 0, side * _quarter, () {
        for (int row = 0; row < rows; row++) {
          for (int col = 0; col * dx < w + .001; col++) {
            final left = col * dx - (row.isOdd ? dx * .5 : 0);
            final a = math.max(0.0, left), b = math.min(w, left + dx);
            if (b - a < .02) continue;
            panel(
              (a + b - w) / 2,
              bottom + (row + .5) * dy,
              z + .005,
              b - a - .015,
              dy - .016,
              palette[(row * 7 + col * 3 + side + row * col) % palette.length],
            );
          }
        }
      });
    }
  }

  void arch(double y, double z, double r, double trim, {int color = _ivory}) {
    final center = V(0, y, z);
    V arc(double radius, int i) =>
        center +
        V(
          radius * math.cos(i * math.pi / 16),
          radius * math.sin(i * math.pi / 16),
          0,
        );
    for (int i = 0; i < 16; i++) {
      tri(center, arc(r, i), arc(r, i + 1), _amber);
      quad(
        arc(r, i),
        arc(r + trim, i),
        arc(r + trim, i + 1),
        arc(r, i + 1),
        color,
      );
    }
    for (int i = 2; i < 16; i += 3) {
      beam(center + V(0, 0, .01), arc(r, i) + V(0, 0, .01), .017, _gold);
    }
    box(0, y + r + trim * .5, z, .18, .2, .11, _ivory);
  }

  void window(
    double x,
    double y,
    double width,
    double height, {
    bool shutters = false,
    bool flowers = false,
    bool balcony = false,
    bool arched = true,
  }) {
    place(x, y, 0, 0, () {
      final r = width / 2, h = height / 2, top = arched ? h - r * .66 : h;
      box(0, (top - h) / 2, .036, width + .08, h + top, .085, _green);
      panel(0, (top - h) / 2, .082, width - .08, h + top - .06, 0xefad65);
      panel(0, top - .24, .086, width - .1, .4, 0xffdb95);
      if (arched) arch(top, .083, r, .115);
      for (final s in _both) {
        box(s * (r + .052), (top - h) / 2, .054, .103, h + top, .136, _ivory);
        if (shutters) {
          box(s * (r + .231), -.04, .089, .29, height * .88, .074, _green);
          for (int j = 0; j < 8; j++) {
            panel(
              s * (r + .231),
              (j - 3.5) * height * .094,
              .132,
              .24,
              .052,
              _jade,
            );
          }
        }
      }
      box(0, (top - h) / 2, .11, .057, h + top, .062, _pine);
      box(0, top, .098, width, .073, .064, _green);
      box(0, -h, .1, width + .36, .115, .28, _ivory);
      if (balcony) {
        box(0, -h - .04, .19, width + .5, .13, .49, _shadow);
        box(0, -h + .4, .412, width + .48, .055, .05, _iron);
        for (int i = -5; i <= 5; i++) {
          box(.115 * i, -h + .19, .412, .025, .42, .025, _iron);
        }
      }
      if (flowers) {
        box(0, -h + .09, .235, width + .07, .16, .22, _wood);
        for (int k = -3; k <= 3; k++) {
          final dx = k * width / 7;
          lump(
            dx,
            -h + .22,
            .235,
            .145,
            .125,
            .135,
            k.isEven ? 0x497b4c : 0x669d65,
            n: 4,
          );
          lump(
            dx,
            -h + .277 + .046 * math.sin(7 * x + 3 * k),
            .32,
            .055,
            .061,
            .052,
            const [0xe35140, 0xffecbc, 0xf4a448][(k + 3) % 3],
            n: 4,
          );
        }
      }
    }, pin: true);
  }

  void doorway(double width, {bool door = true, bool station = false}) {
    final h = station ? 1.82 : 2.23;
    box(0, .14 + h / 2, .034, width, h, .11, _green);
    for (final s in _both) {
      final x = s * width * .24;
      panel(x, .18 + h * .54, .098, width * .421, h * .79, 0xe89a52);
      panel(x, .18 + h * .743, .103, width * .421, h * .38, _amber);
      box(x, .19 + h * .13, .094, width * .431, h * .235, .056, _jade);
      box(x, .14 + h * .77, .115, width * .47, .045, .047, _wood);
      if (door) post(.104 * s, .94, .15, .022, .022, .22, _gold, sides: 6);
    }
    box(0, .13, .15, width + .16, .18, .37, _shadow);
    if (station) {
      arch(.14 + h, .112, width / 2, .18);
      for (final s in _both) {
        box(s * (width / 2 + .113), .13 + h / 2, .073, .24, h, .2, _ivory);
        final x = s * 1.34;
        box(x, 1.99, .124, .06, .32, .24, _iron);
        post(x, 1.76, .255, .058, .1, .209, _amber, sides: 6);
        post(x, 1.96, .255, .13, 0, .12, _pine, sides: 6);
      }
    }
  }
}

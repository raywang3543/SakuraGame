import 'dart:math';

import 'package:flutter/widgets.dart';

// A wide, layered cut-paper skyline. The clock and sun stay together on
// narrow screens, while the two scores share the same city silhouette.
class Skyline extends CustomPainter {
  const Skyline(this.battle);
  final double battle;
  @override
  bool shouldRepaint(Skyline old) => old.battle != battle;

  @override
  void paint(Canvas canvas, Size size) {
    final random = Random(75);
    double rand(double max) => random.nextDouble() * max;
    final scale = size.height / 240;
    final w = size.width / scale;
    final tower = w * .77;
    canvas.scale(scale);
    final p = Paint();
    Color tone(int a, int b) => Color.lerp(Color(a), Color(b), battle)!;
    void box(double x, double y, double width, double h, Color c) =>
        canvas.drawRect(Rect.fromLTWH(x, y, width, h), p..color = c);
    void circle(double x, double y, double r, Color c) =>
        canvas.drawCircle(Offset(x, y), r, p..color = c);
    void poly(List<double> a, Color c) {
      final path = Path()..moveTo(a[0], a[1]);
      for (int i = 2; i < a.length; i += 2) {
        path.lineTo(a[i], a[i + 1]);
      }
      canvas.drawPath(path..close(), p..color = c);
    }

    const ink = Color(0xff101e2b), blue = Color(0xff233d4a);
    final glow = tone(0xffffd393, 0xffff9357);
    final sky = Rect.fromLTWH(0, 0, w, 240);
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            tone(0xff426b8b, 0xff512942),
            tone(0xffffae81, 0xffdb5243),
            glow,
            glow,
          ],
          stops: const [0, .43, .63, 1],
        ).createShader(sky),
    );
    final sun = Offset(tower - min(118, w * .16), 105);
    canvas.drawCircle(
      sun,
      155,
      Paint()
        ..shader = RadialGradient(
          colors: [const Color(0xffffe090), glow.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: sun, radius: 155)),
    );
    circle(sun.dx, sun.dy, 43, tone(0xfffff5cf, 0xffffd28a));
    for (int i = 0; i < 46; i++) {
      final x = rand(w + 210) - 100, y = rand(116), length = 20 + rand(134);
      final c =
          (i % 3 == 0 ? const Color(0xffffe4af) : tone(0xffe28d79, 0xff652238))
              .withValues(alpha: .2 + rand(.36));
      poly([
        x - length,
        y + 7,
        x - length * .32,
        y,
        x - length * .2,
        y - 4,
        x + length * .2,
        y - 6,
        x + length * .16,
        y - 3,
        x + length * .72,
        y - 2,
        x + length,
        y,
        x - length * .42,
        y + 4,
      ], c);
    }
    for (int j = 0; j < 3; j++) {
      final y = 119.0 + 19 * j;
      final points = <double>[-10, 240];
      for (double x = -10; x <= w + 12; x += 9) {
        points.addAll([
          x,
          y +
              14 * sin(x / 51 + 3 * j) +
              7 * cos(x / 19) +
              rand(7) +
              20 * cos((x - sun.dx) / 99),
        ]);
      }
      poly(
        [...points, w + 12, 240],
        [
          tone(0xffd48e78, 0xffb43f3e),
          tone(0xffaa7272, 0xff8f3643),
          tone(0xff785e6c, 0xff70303d),
        ][j],
      );
    }

    void spire(
      double x,
      double base,
      double s,
      Color color, {
      bool clock = false,
    }) {
      canvas.save();
      canvas.translate(x, base);
      canvas.scale(s);
      box(-18, -95, 36, 96, color);
      box(-17, -95, 6, 95, tone(0xffb6755d, 0xffb04b3d));
      box(-21, -104, 42, 9, color);
      box(-16, -126, 32, 23, color);
      for (int i = -1; i <= 1; i++) {
        box(i * 10 - 2, -119, 4, 13, glow);
        circle(i * 10.0, -119, 2, glow);
      }
      poly([-24, -124, -13, -133, 0, -183, 13, -133, 24, -124], color);
      poly([
        -24,
        -124,
        -13,
        -133,
        0,
        -183,
        -6,
        -133,
        -13,
        -124,
      ], tone(0xffbe7061, 0xffaf433f));
      for (final i in [-1.0, 1.0]) {
        box(17 * i - 2, -139, 4, 15, color);
        poly([17 * i - 3, -137, 17 * i, -152, 17 * i + 3, -137], color);
      }
      box(-1, -205, 2, 28, color);
      circle(0, -186, 3, glow);
      poly([
        0,
        -204,
        17,
        -207,
        32,
        -202,
        43,
        -204,
        31,
        -196,
        16,
        -198,
        0,
        -193,
      ], tone(0xffbe5146, 0xfff18446));
      box(-23, -104, 46, 2, glow);
      box(-21, -62, 42, 5, color);
      box(-22, -61, 44, 1.5, glow);
      if (clock) {
        circle(1, -80, 15, ink);
        circle(1, -80, 12.5, const Color(0xffffe8a2));
        for (int i = 0; i < 12; i++) {
          circle(1 + 10 * sin(i * pi / 6), -80 + 10 * cos(i * pi / 6), .8, ink);
        }
        poly([0, -79, -5, -87, 2, -81, 9, -85, 2, -78], ink);
        for (int i = -1; i <= 1; i++) {
          box(9 * i - 1, -49, 3, 12, glow);
        }
      }
      canvas.restore();
    }

    for (int j = 0; j < 3; j++) {
      final c = [
        tone(0xff655766, 0xff6a3340),
        tone(0xff374959, 0xff442739),
        ink,
      ][j];
      if (j == 1) {
        spire(tower + min(125, w * .15), 195, .68, c);
        spire(tower - 232, 202, .47, c);
      }
      if (j == 2) spire(tower, 220, 1, blue, clock: true);
      for (double x = 0; x < w + 65;) {
        final width = 10 + rand(20) + j * 14;
        final y = 157 + j * 32 - rand(28);
        final roof = y - width * (.22 + rand(.44));
        box(x, y, width, 250 - y, c);
        poly([
          x - 2,
          y,
          x + width * .23,
          roof,
          x + width * .74,
          roof,
          x + width + 3,
          y + 1,
          x,
          y + 1,
        ], c);
        poly([
          x - 2,
          y,
          x + width * .23,
          roof,
          x + width * .4,
          y,
        ], glow.withValues(alpha: .32));
        box(x + width * .64, roof - 6, 4, 13, c);
        for (double a = x + 4; a < x + width - 3; a += 8) {
          for (double b = y + 5; b < 237; b += 12) {
            if (rand(1) > .55) {
              box(a, b, 2.5, 5, glow.withValues(alpha: .3 + rand(.65)));
            }
          }
        }
        x += width - 1;
      }
    }
    for (int i = 0; i < 13; i++) {
      final x = sun.dx - 165 + rand(132), y = 32 + rand(57), r = 2 + rand(5);
      poly([
        x - r,
        y - 2,
        x - 2,
        y - 1,
        x,
        y + 1,
        x + 2,
        y - 2,
        x + r,
        y - 4,
        x + 3,
        y - 1,
        x,
        y + 3,
      ], ink);
    }
    // The left edge doubles as the contrast field for transport controls.
    canvas.drawRect(
      sky,
      Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xff0d1925),
            Color(0xef101e2b),
            Color(0x0012222e),
          ],
          stops: [0, (200 / w).clamp(.19, .5), (375 / w).clamp(.56, .8)],
        ).createShader(sky),
    );
  }
}

import 'dart:math' as m;
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import 'score.dart';

class Landscape extends CustomPainter {
  Landscape(this.s, this.playing, this.height, {required super.repaint});
  final Score s;
  final bool playing;
  final double height;
  late Canvas c;
  late double w, h, skyline, beatHit, travel, tunnel, cloud, rush;
  late Color neon, gold;
  double rand(int n) => (m.sin(n * 53.734 + 17) * 43643.124) % 1;
  Color tone(List<int> list) =>
      Color.lerp(Color(list[s.from]), Color(list[s.to]), s.mix)!;
  void line(double x, double y, double a, double b, Color color, double width) {
    c.drawLine(
      Offset(x, y),
      Offset(a, b),
      Paint()
        ..color = color
        ..strokeWidth = width,
    );
  }

  void box(double x, double y, double a, double b, Color color) {
    c.drawRect(Rect.fromLTWH(x, y, a, b), Paint()..color = color);
  }

  void poly(List<double> p, Color color) {
    final path = Path()..moveTo(p[0], p[1]);
    for (int i = 2; i < p.length; i += 2) {
      path.lineTo(p[i], p[i + 1]);
    }
    c.drawPath(path..close(), Paint()..color = color);
  }

  void glow(double x, double y, double rx, double ry, Color color) {
    c.save();
    c.translate(x, y);
    c.scale(rx, ry);
    c.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 1, [
          color,
          color.withValues(alpha: 0),
        ]),
    );
    c.restore();
  }

  void grad(
    Rect r,
    List<Color> colors, {
    List<double>? stops,
    bool horizontal = false,
  }) {
    c.drawRect(
      r,
      Paint()
        ..shader = ui.Gradient.linear(
          r.topLeft,
          horizontal ? r.topRight : r.bottomLeft,
          colors,
          stops,
        ),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    c = canvas;
    h = 800;
    w = size.width * 800 / height;
    c.save();
    c.scale(height / 800);
    c.translate(w / 2, 0);
    skyline = 371 - 48 * cloudAmount;
    beatHit = s.time > 0
        ? m.exp(-5 * (s.time / beat % 1)) * (.5 + s.bass)
        : .12;
    travel = s.travel;
    tunnel = s.value(const [0, 1, 0, 0]);
    cloud = cloudAmount;
    rush = s.value(const [0, 0, 0, 1]);
    neon = tone([0xffff4572, 0xff43fbff, 0xff72faff, 0xffff254d]);
    gold = tone([0xffffc875, 0xff77dfff, 0xfffff6d5, 0xffff802b]);
    _sky();
    _city();
    if (tunnel > .001) _tunnel();
    _road();
    _car();
    c.restore();
  }

  double get cloudAmount => s.value(const [0, 0, 1, 0]);
  void _sky() {
    final top = tone([0xff0d0931, 0xff05041c, 0xff071846, 0xff160521]);
    final mid = tone([0xff7034a0, 0xff17175c, 0xff3174db, 0xffa92455]);
    final warm = tone([0xfffa507d, 0xff2076bd, 0xffe887cf, 0xffff4727]);
    grad(
      Rect.fromLTRB(-w / 2, 0, w / 2, skyline + 15),
      [top, mid, warm, gold],
      stops: [0, .52, .82, 1],
    );
    final r = m.min(w * .212, 123.0) * (1 + .028 * beatHit + .06 * cloud);
    final y = skyline - r * .79 - 22;
    glow(0, y, r * 3, r * 2.1, gold.withValues(alpha: .36 + .14 * beatHit));
    glow(0, y, r * 1.4, r * 1.35, neon.withValues(alpha: .52));
    for (int j = 1; j < w * .31; j++) {
      final x = (rand(j) - .5) * w;
      final py = rand(j + 240) * skyline * .77;
      final k = rand(j * 5);
      final col = Color.fromRGBO(
        255,
        242,
        252,
        (.2 + .55 * k) * (.76 + .24 * m.sin(j + s.time * 2)),
      );
      c.drawCircle(Offset(x, py), .22 + k * .85, Paint()..color = col);
      if (k > .965) {
        line(x - 3, py, x + 3, py, col, .6);
        line(x, py - 3, x, py + 3, col, .6);
      }
    }
    for (int j = 0; j < 3; j++) {
      final t = (s.time * .11 + j * .33) % 1;
      final x = w * (.48 - t * .91), py = 20 + 210 * t;
      final p = Offset(x, py);
      c.drawLine(
        p,
        p + const Offset(110, -34),
        Paint()
          ..strokeWidth = 1.25
          ..shader = ui.Gradient.linear(p, p + const Offset(110, -34), [
            const Color(0xaaffffff),
            const Color(0x00ffffff),
          ]),
      );
    }
    final center = Offset(0, y);
    for (int j = 0; j < 2; j++) {
      c.drawCircle(
        center,
        r + 9 + j * 5 + beatHit * 6,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = .85
          ..color = gold.withValues(alpha: .28 - j * .1),
      );
    }
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r)));
    final stripes = Path()..addRect(Rect.fromLTRB(-r, y - r, r, y - .18 * r));
    for (int j = 0; j < 11; j++) {
      final top = y + (-.16 + j * .116) * r;
      stripes.addRect(Rect.fromLTWH(-r, top, 2 * r, r * (.101 - .008 * j)));
    }
    c.clipPath(stripes);
    grad(
      Rect.fromLTWH(-r, y - r, 2 * r, 2 * r),
      [const Color(0xfffff9bb), gold, neon],
      stops: [0, .38, 1],
    );
    c.restore();
    for (int j = 1; j < 86; j++) {
      final x = (rand(j + 1812) * w + travel * (4 + j % 4)) % w - w / 2;
      final py = skyline - 32 - rand(j + 828) * 155;
      final width = 14 + rand(j + 309) * 163;
      final col = (j % 3 == 0 ? mid : gold).withValues(
        alpha: .06 + rand(j + 249) * .17,
      );
      poly([
        x,
        py,
        x + width * .55,
        py - rand(j) * 4,
        x + width * .61,
        py - 1.8,
        x + width,
        py,
        x + width * .3,
        py + 1.3,
      ], col);
    }
    for (int layer = 0; layer < 3; layer++) {
      final fill = Color.lerp(mid, const Color(0xff100e32), .25 + .31 * layer)!;
      final back = Path();
      double last = skyline;
      final dx = 19 + layer * 6.0;
      for (int i = 0; i <= w / dx + 3; i++) {
        final x = i * dx - w / 2 - dx;
        final a = (x.abs() / w * 2).clamp(0.0, 1.0);
        final py =
            skyline +
            layer * 23 -
            (35 + 123 * a) *
                (.73 +
                    .18 * m.sin(x * .021 + layer * 7) +
                    rand(i + layer * 102) * .36) +
            cloud * 60;
        if (i == 0) {
          back.moveTo(x, py);
        } else {
          back.lineTo(x, py);
        }
        if (i > 0) {
          poly([
            x - dx,
            last,
            x,
            py,
            x + dx * 1.5,
            py + 25,
          ], gold.withValues(alpha: .24));
        }
        last = py;
      }
      c.drawPath(
        back
          ..lineTo(w, skyline + 180)
          ..lineTo(-w, skyline + 180)
          ..close(),
        Paint()..color = fill,
      );
    }
    glow(0, skyline - 17, w * .4, 98, warm.withValues(alpha: .75));
  }

  void _city() {
    box(-w / 2, skyline, w, 600, const Color(0xff191339));
    for (int layer = 0; layer < 2; layer++) {
      for (int i = 0; i < w / 17 + 3; i++) {
        final x = i * 17 - w / 2 - 17;
        final n = i + layer * 128;
        final wide = 10 + rand(n) * 22;
        final high = (.34 + x.abs() / w * 1.6) * (19 + rand(n + 420) * 90) + 10;
        final top = skyline - high + 25 * layer + 90 * cloud;
        final face = layer == 0
            ? const Color(0xff40205d)
            : const Color(0xff181132);
        box(x, top, wide, high + 4, face);
        box(x, top, wide, 1, neon.withValues(alpha: .65));
        if (i % 4 == 1) {
          box(x + wide * .38, top - 7, wide * .36, 7, face);
          line(x + wide * .5, top, x + wide * .5, top - 23, face, 1.4);
          box(x + wide * .5, top - 24, 1.5, 2, neon);
        }
        for (int j = 0; j < high / 6; j++) {
          final k = n * 121 + j;
          if (rand(k) < .48) continue;
          box(
            x + 3,
            top + 4 + j * 5,
            rand(k + 41) * (wide - 6),
            1.6,
            (k % 3 == 0 ? gold : neon).withValues(alpha: .28 + rand(k) * .55),
          );
        }
      }
    }
    if (cloud > 0) {
      for (int i = 0; i < 90; i++) {
        final x = (rand(i + 500) * w + travel * 9) % w - w / 2;
        final y = skyline + rand(i + 403) * 180;
        glow(
          x,
          y,
          80 + rand(i) * 155,
          35 + rand(i + 19) * 61,
          Color.fromRGBO(200, 221, 255, cloud * .63),
        );
      }
    }
    for (int side in [-1, 1]) {
      c.save();
      c.scale(side.toDouble(), 1);
      for (int i = 0; i < 4; i++) {
        final dist = (i + .16 + travel * .23) % 4;
        final z = 1 / (4.8 - dist);
        _palm(
          w * (.058 + z * .35),
          skyline + z * 135 + cloud * 420,
          z * m.min(w / 1480, 1.1),
        );
      }
      c.restore();
    }
    glow(0, skyline, 215, 66, gold.withValues(alpha: .69));
  }

  void _palm(double x, double y, double z) {
    c.save();
    c.translate(x, y);
    c.scale(z, z);
    const color = Color(0xff100b26);
    c.drawPath(
      Path()
        ..moveTo(-10, 0)
        ..quadraticBezierTo(-42, -220, 22, -345)
        ..lineTo(30, -345)
        ..quadraticBezierTo(-30, -206, 16, 0),
      Paint()..color = color,
    );
    c.translate(25, -343);
    for (int i = 0; i < 11; i++) {
      final a = (i / 10) * 4.25 - 3.64;
      final l = 93 + 67 * rand(i + 100);
      Offset point(double t) =>
          Offset(m.cos(a) * l * t, m.sin(a) * l * t + 85 * t * t);
      final p = Path()..moveTo(0, 0);
      for (int j = 1; j <= 20; j++) {
        final t = j / 20;
        final v = point(t);
        p.lineTo(v.dx, v.dy - 10 * m.sin(t * m.pi));
      }
      for (int j = 20; j >= 0; j--) {
        final t = j / 20;
        final v = point(t);
        p.lineTo(v.dx, v.dy + (j.isEven ? 24 : 8) * m.sin(t * m.pi));
      }
      c.drawPath(p..close(), Paint()..color = color);
    }
    c.restore();
  }

  void _tunnel() {
    c.save();
    c.translate(0, skyline);
    final shade = Color.fromRGBO(8, 6, 30, tunnel * .93);
    box(-w / 2, -skyline, w, skyline + 400, shade);
    glow(0, 0, 114, 90, neon.withValues(alpha: tunnel));
    for (int j = 0; j < 16; j++) {
      final t = (j + travel * 4) % 16 / 16;
      final z = 1 / (1.03 - t);
      final d = w * .092 * z;
      for (int side in [-1, 1]) {
        final p = Path()
          ..moveTo(side * d, 105 * z)
          ..lineTo(side * d, -48 * z)
          ..lineTo(side * d * .65, -92 * z)
          ..lineTo(0, -92 * z);
        final col = j.isOdd ? neon : const Color(0xffb54cff);
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 18 * z
            ..color = Color.fromRGBO(25, 24, 72, tunnel),
        );
        c.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = z * (1.4 + beatHit * 1.6)
            ..color = col.withValues(alpha: tunnel * .88),
        );
      }
    }
    c.restore();
  }

  void _road() {
    c.save();
    c.translate(0, skyline);
    final scale = m.min(1.0, w / 740 + .13);
    c.scale(scale, 1);
    for (int side in [-1, 1]) {
      c.save();
      c.scale(side.toDouble(), 1);
      final edge = neon.withValues(alpha: .86);
      poly([0, 0, 2100, 212, 2100, 800, 0, 800], const Color(0xff100f2b));
      for (int i = 0; i < 52; i++) {
        final d = (i + travel * 9) % 52;
        final z = 1 / (1.04 - d / 52);
        final x = 48 * z;
        final y = 8 * z;
        final amp = s.time > 0 ? s.bands[i % 32] : .25 + .13 * m.sin(i * .7);
        final high = (10 + amp * 30 + beatHit * 4) * z;
        box(
          x,
          y - high,
          z * 2,
          high,
          (side > 0 ? neon : gold).withValues(alpha: .49),
        );
        box(x, y - high, z * 2, z * 1.2, const Color(0xfff6e4ff));
        if (i % 10 == 0) {
          final x = 65 * z;
          final col = Color.lerp(neon, ice, .7)!;
          line(x, y, x, y - 54 * z, const Color(0xff271639), 1.5 * z);
          line(x, y - 54 * z, x - 8 * z, y - 60 * z, edge, 1 * z);
          line(x - 8 * z, y - 60 * z, x - 17 * z, y - 60 * z, col, 1.6 * z);
          glow(
            x - 13 * z,
            y - 60 * z,
            30 * z,
            13 * z,
            neon.withValues(alpha: .38 + s.treble * .48),
          );
        }
      }
      for (int j = 0; j < 3; j++) {
        final y = 97 + 16 * j;
        poly([
          0,
          0,
          1160,
          y.toDouble(),
          1160,
          y + 13,
          0,
          2,
        ], const Color(0xff392145));
        line(0, 0, 1160, y.toDouble(), edge, j == 0 ? 3 : 1);
      }
      poly([
        0,
        0,
        2400,
        338,
        2400,
        690,
        0,
        1,
      ], Color.lerp(const Color(0xff311840), neon, .1)!);
      poly([0, 0, 2030, 421, 2030, 800, 0, 800], const Color(0xff20132e));
      for (final a in [4.61, 4.74, 6.21]) {
        poly([0, 0, a * 380, 380, a * 380 + 37, 380], edge);
      }
      for (int j = 0; j < 32; j++) {
        final d = (j + travel * 7) % 32;
        final z = 1 / (1.023 - d / 32);
        final y = 15 * z;
        final y2 = 15 / (1.023 - (d + .45) / 32);
        poly([
          1.52 * y,
          y,
          1.62 * y,
          y,
          1.62 * y2,
          y2,
          1.52 * y2,
          y2,
        ], const Color(0xffffd5c4));
        poly([
          5 * y,
          y,
          5.95 * y,
          y,
          5.95 * y2,
          y2,
          5 * y2,
          y2,
        ], j.isOdd ? gold : neon);
        if (rush > .001) {
          line(
            2.6 * y,
            y,
            2.6 * y2,
            y2,
            gold.withValues(alpha: rush * .85),
            2.2 * z,
          );
        }
      }
      c.restore();
    }
    glow(0, 34, 320, 98, neon.withValues(alpha: .42));
    glow(0, 6, 148, 57, gold.withValues(alpha: .84));
    for (int i = 0; i < 350; i++) {
      final x = (rand(i + 91) - .5) * w / scale;
      final y = ((rand(i + 201) + travel * .35) % 1);
      final py = 13 + 400 * y * y;
      if (x.abs() > py * 4.5) continue;
      final col = i % 3 == 1 ? neon : gold;
      line(
        x,
        py,
        x * (1.0 + .03 * y),
        py * (1.0 + .03 * y),
        col.withValues(alpha: .05 + rand(i) * .18),
        .35 + rand(i * 3) * 1.2,
      );
    }
    for (int side in [-1, 1]) {
      glow(
        side * 360,
        76,
        290,
        17,
        neon.withValues(alpha: .28 + .17 * beatHit),
      );
      if (rush > .01 || cloud > .01) {
        for (int i = 0; i < 52; i++) {
          final x = side * (.12 + rand(i + 81) * .6) * w;
          final y = -410 + rand(i + 41) * 651;
          final t = ((rand(i) + travel * 1.3) % 1);
          final f = t * (1.06 + rush * .26);
          line(
            x * t,
            y * t,
            x * f,
            y * f,
            Color.fromRGBO(255, 239, 214, (rush + cloud * .65) * t),
            1.4,
          );
        }
      }
    }
    c.restore();
  }

  static const ice = Color(0xfffdfaff);
  void _car() {
    final scale = m.min(1.0, w / 770);
    final y = 570.0;
    c.save();
    c.translate(0, y);
    c.scale(scale);
    glow(0, -1, 227, 34, const Color(0xff080418));
    glow(0, 2, 209, 24, neon.withValues(alpha: .6));
    for (int side in [-1, 1]) {
      c.save();
      c.scale(side.toDouble(), 1);
      glow(91, 22, 44, 82, neon.withValues(alpha: .36));
      poly([62, -8, 106, -8, 182, 192, 95, 192], neon.withValues(alpha: .08));
      c.restore();
    }
    c.translate(0, -cloud * 29 - beatHit * 2 + 1.1 * m.sin(s.time * 18));
    const dark = Color(0xff0b081a);
    final pink = Color.lerp(neon, ice, .39)!;
    for (int side in [-1, 1]) {
      c.save();
      c.scale(side.toDouble(), 1);
      box(86, -46, 37, 45, dark);
      poly([
        0,
        -104,
        57,
        -103,
        77,
        -99,
        101,
        -73,
        126,
        -61,
        132,
        -44,
        126,
        -14,
        80,
        -6,
        0,
        -6,
      ], dark);
      poly([
        0,
        -104,
        58,
        -104,
        77,
        -100,
        99,
        -74,
        87,
        -76,
        68,
        -96,
        0,
        -98,
      ], neon);
      poly([0, -98, 68, -96, 91, -68, 0, -69], const Color(0xff3d214f));
      poly([0, -97, 65, -96, 69, -91, 0, -92], gold.withValues(alpha: .64));
      for (int i = 0; i < 5; i++) {
        final py = -89 + i * 4.7;
        line(0, py, 71 + 3.6 * i, py + 1, dark, 3.1);
      }
      poly([95, -71, 111, -81, 123, -81, 123, -76, 100, -69], dark);
      line(111, -81, 122, -81, neon, 1.6);
      poly([0, -69, 99, -70, 128, -61, 132, -45, 0, -45], neon);
      poly([0, -68, 96, -68, 119, -59, 0, -59], const Color(0xff822048));
      poly([0, -65, 104, -64, 117, -60, 0, -60], pink);
      poly([0, -76, 118, -76, 121, -72, 0, -71], dark);
      line(0, -76, 119, -76, pink, 1.7);
      box(76, -74, 6, 10, dark);
      poly([0, -57, 124, -56, 129, -50, 126, -30, 0, -30], dark);
      poly([0, -31, 128, -32, 125, -19, 0, -20], const Color(0xff681434));
      line(0, -31, 128, -32, neon, 2);
      line(0, -19, 124, -19, pink, 1);
      box(24, -52, 96, 14, const Color(0xff910819));
      glow(78, -45, 95, 33, const Color(0xbbfe1549));
      for (int j = 0; j < 5; j++) {
        box(27 + j * 19, -51, 16, 11, const Color(0xffff3256));
        box(27 + j * 19, -50, 16, 5, const Color(0xfffff0bd));
        line(27 + j * 19, -42, 43 + j * 19, -42, const Color(0xffffb067), 1.5);
      }
      line(0, -56, 116, -56, pink, 1.8);
      for (int j = 0; j < 3; j++) {
        box(49 + j * 13, -26, 9, 2, dark);
      }
      for (int j = 0; j < 2; j++) {
        final x = 77 + j * 16.0;
        c.drawCircle(
          Offset(x, -14),
          6,
          Paint()..color = const Color(0xff765673),
        );
        c.drawCircle(Offset(x, -14), 4.7, Paint()..color = dark);
        if (rush > 0) {
          glow(x, -9, 13, 28, Color.fromRGBO(90, 243, 255, rush));
        }
      }
      c.restore();
    }
    box(-19, -50, 38, 15, const Color(0xffffdc9e));
    final plate = TextPainter(
      text: const TextSpan(
        text: 'PULSE',
        style: TextStyle(
          fontSize: 10,
          color: dark,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    plate.paint(c, Offset(-plate.width / 2, -42 - plate.height / 2));
    c.restore();
  }

  @override
  bool shouldRepaint(Landscape old) =>
      old.playing != playing || old.height != height;
}

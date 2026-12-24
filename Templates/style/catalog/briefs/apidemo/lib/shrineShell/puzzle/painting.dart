import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:vector_math/vector_math.dart' show Vector4;

import 'geometry.dart';
import 'pose.dart';
import 'session.dart';

class Valley extends CustomPainter {
  const Valley();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, r = size.shortestSide;
    final p = Paint(), rng = Random(471);
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      p
        ..shader = ui.Gradient.radial(
          Offset(w * .48, h * .44),
          max(w * .64, h * .71),
          const [
            Color(0xff92b5a6),
            Color(0xff4b817f),
            Color(0xff205359),
            Color(0xff0a2936),
          ],
          [0, .48, .8, 1],
        ),
    );
    final sun = Offset(w * .716, h * .225);
    canvas.drawCircle(
      sun,
      .27 * r,
      p
        ..shader = ui.Gradient.radial(sun, .27 * r, const [
          Color(0x79fff3ba),
          Color(0x00ffdf92),
        ]),
    );
    p.shader = null;
    canvas.drawCircle(sun, .075 * r, p..color = const Color(0xb8ffe5ac));
    const colors = [0x20cedeae, 0x30659e99, 0x35245262, 0x400e3e4e, 0x320e3d50];
    for (int i = 0; i < 5; i++) {
      final path = Path()..moveTo(0, h);
      double jitter = 0;
      for (double x = 0; x < w + 5; x += 4) {
        final t = x / w;
        jitter = jitter * .87 + rng.nextDouble() * 4 - 2;
        path.lineTo(
          x,
          h *
                  (.314 +
                      i * .059 +
                      .088 * sin(t * 4.1 + 5 + i * .28) +
                      .047 * cos(t * 15 + i * 4.3) +
                      .018 * sin(t * 36 + i * 4) +
                      .013 * sin(t * 69 + i)) +
              jitter,
        );
      }
      path
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(path, p..color = Color(colors[i]));
    }
    canvas.drawRect(
      rect,
      p
        ..shader = ui.Gradient.linear(
          Offset.zero,
          Offset(0, h),
          const [
            Color(0x81072839),
            Color(0x00072839),
            Color(0x00072839),
            Color(0x26bcdbc6),
            Color(0xb6042738),
          ],
          [0, .16, .41, .64, 1],
        ),
    );
    p.shader = null;
    for (int i = 0; i < 390; i++) {
      final x = rng.nextDouble() * w, y = h * (.68 + rng.nextDouble() * .32);
      canvas.drawRect(
        Rect.fromLTWH(x, y, 2 + rng.nextDouble() * w * .05, .7),
        p..color = const Color(0x10bedccc),
      );
    }
    for (final color in [0x12fffcd9, 0x10003535]) {
      final dots = List.generate(
        9500,
        (_) => Offset(rng.nextDouble() * w, rng.nextDouble() * h),
      );
      canvas.drawPoints(
        ui.PointMode.points,
        dots,
        p
          ..color = Color(color)
          ..strokeWidth = 1,
      );
    }
  }

  @override
  bool shouldRepaint(Valley old) => false;
}

class GamePaint extends CustomPainter {
  final Session s;
  final double ratio;
  GamePaint(this.s, this.ratio) : super(repaint: s);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final stage = s.stage, p = Paint();
    final scale = s.scale;
    final center = s.preview ? Offset.zero : s.pan;
    final random = Random(259);
    for (int i = 0; i < 53; i++) {
      final x =
          (size.width * random.nextDouble() + s.time * (4 + i % 7)) %
          size.width;
      final y =
          (size.height * random.nextDouble() +
              s.time * (3 + i % 4) +
              11 * sin(.5 * s.time + i)) %
          size.height;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + s.time * .27);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 3 + i % 5 * 1.25,
          height: 1.8 + i % 3 * .8,
        ),
        p..color = Color(i % 3 == 0 ? 0xa4ffc4b3 : 0x70fff1ba),
      );
      canvas.restore();
    }
    final hint = s.hint;
    void place(int i, Pose pose, int layer, double light) {
      final part = s.board.pieces.parts[i];
      final tile = stage.nodes[i];
      final explosion = s.preview
          ? V(
                  part.center.x * .26,
                  (part.center.y - 1.5) * .72,
                  part.center.z * .26,
                ) *
                s.spread
          : null;
      final fitted = pose.copy()..at -= center;
      tile.localTransform = fitted.matrix(layer * 31.0, explosion);
      stage.mats[i].baseColorFactor = Vector4(
        1 + light,
        1 + light * .69,
        1 + light * .32,
        1,
      );
      final phantom = stage.ghosts[i];
      phantom.visible = hint != null && hint.moving.ids.contains(i);
      if (phantom.visible) {
        final to = hint!.target.pose.copy()..at -= center;
        phantom.localTransform = to.matrix(-31);
      }
      final mid = s.screen(
        pose.project(V(part.center.x, part.low.y - .62, part.center.z)),
      );
      final radius = scale * 5.6;
      canvas.save();
      canvas.translate(mid.dx, mid.dy);
      canvas.scale(1, .31);
      canvas.drawCircle(
        Offset.zero,
        radius,
        p
          ..shader = ui.Gradient.radial(Offset.zero, radius, [
            s.preview ? const Color(0x51052631) : const Color(0x96062836),
            const Color(0x00082132),
          ]),
      );
      canvas.restore();
      p.shader = null;
    }

    if (s.preview) {
      for (final part in s.board.pieces.parts) {
        place(part.id, s.reference, 0, 0);
      }
    } else {
      for (final (k, g) in s.board.groups.indexed) {
        final pose = s.display(g);
        final light = s.flash == g
            ? 1.8 * pow(1 - s.phase, 2)
            : hint?.target == g
            ? .66
            : s.grip?.group == g
            ? .43
            : 0.0;
        for (final i in g.ids) {
          place(i, pose, k, light);
        }
      }
    }
    stage.draw(canvas, size, scale, ratio);
    if (hint != null) {
      final where = s.screen(hint.target.pose.project(hint.edge.point));
      for (int i = 0; i < 12; i++) {
        final t = i * 2.4 + s.time * .48,
            dist = (scale * 2.9).clamp(25, 97) * (.4 + .095 * (i % 6));
        sparkle(
          canvas,
          where + Offset(cos(t), sin(t) * .78) * dist,
          4.2 + sin(s.time * 8 + i) * 1.9,
          .9,
        );
      }
    }
    if (s.flash != null && !s.preview) {
      final origin = s.screen(s.star!), f = s.phase, alpha = 1 - f;
      final radius = scale * (s.finished ? 13.0 : 8.0) * f;
      final ring = Paint()..style = PaintingStyle.stroke;
      final oval = Rect.fromCenter(
        center: origin,
        width: radius * 2,
        height: radius * 1.28,
      );
      canvas.drawOval(
        oval,
        ring
          ..color = const Color(0xffffb94a).withValues(alpha: alpha * .83)
          ..strokeWidth = 18 * alpha
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      canvas.drawOval(
        oval,
        ring
          ..color = const Color(0xffffe8a5).withValues(alpha: alpha * .9)
          ..strokeWidth = 4 * alpha
          ..maskFilter = null,
      );
      final rng = Random(347);
      for (int i = 0; i < (s.finished ? 86 : 27); i++) {
        final t = rng.nextDouble() * 2 * pi,
            dist =
                (1 - alpha * alpha) *
                (.34 + rng.nextDouble()) *
                (s.finished ? size.shortestSide * .47 : scale * 5.6);
        sparkle(
          canvas,
          origin +
              Offset(cos(t) * dist, sin(t) * dist * .7 - 40 * f + 22 * f * f),
          alpha * (3 + 7 * rng.nextDouble()),
          sqrt(alpha),
        );
      }
    }
    canvas.restore();
  }

  void sparkle(Canvas canvas, Offset at, double r, double opacity) {
    final path = Path()..moveTo(0, -r);
    for (int i = 0; i < 4; i++) {
      final a = pi * .5 * i;
      path.quadraticBezierTo(
        (cos(a) + sin(a)) * .1 * r,
        (sin(a) - cos(a)) * .1 * r,
        cos(a) * r,
        sin(a) * r,
      );
    }
    canvas.drawPath(
      path.shift(at),
      Paint()..color = const Color(0xfffff1bf).withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(GamePaint old) => old.s != s || old.ratio != ratio;
}

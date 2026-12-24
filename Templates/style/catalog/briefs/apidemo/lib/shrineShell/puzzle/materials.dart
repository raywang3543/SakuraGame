import 'dart:math';
import 'dart:ui';

import 'package:flutter_scene/scene.dart' show Texture2D;

import 'geometry.dart';

/// All nine material samples live in one generated atlas. Each of the ten
/// pieces therefore needs just one mesh and one opaque draw.
Future<Texture2D> paintAtlas() async {
  final rec = PictureRecorder();
  final c = Canvas(rec);
  c.drawColor(const Color(0xffffffff), BlendMode.src);
  final rand = Random(651), p = Paint();
  void line(double x, double y, double a, double b, double w, int color) {
    p
      ..strokeWidth = w
      ..color = Color(color);
    c.drawLine(Offset(x, y), Offset(a, b), p);
  }

  for (final ink in Ink.values.skip(1)) {
    c.save();
    c.translate((ink.index % 3) * 512.0, (ink.index ~/ 3) * 512.0);
    c.clipRect(const Rect.fromLTWH(0, 0, 512, 512));
    for (int j = 0; j < 2400; j++) {
      final x = rand.nextDouble() * 512, y = rand.nextDouble() * 512;
      final wood = ink == Ink.cedar || ink == Ink.bark;
      line(
        x,
        y,
        x + (wood ? rand.nextDouble() * 145 : 4),
        y + rand.nextDouble() * 3,
        wood ? 1 : 3,
        wood ? 0x1849291b : 0x14827652,
      );
    }
    if (ink == Ink.tile) {
      for (double y = 2; y < 512; y += 34) {
        line(0, y, 512, y, 6, 0x88112132);
        line(0, y + 5, 512, y + 5, 2, 0x55ffffff);
      }
      for (double x = 4; x <= 512; x += 14) {
        line(x, 0, x, 512, 5, 0x8f081229);
        line(x + 4, 0, x + 4, 512, 3, 0x85ffffff);
      }
    }
    if (ink == Ink.paper) {
      for (double i = 80; i < 441; i += 80) {
        line(118, i, 417, i + rand.nextDouble() * 44, 24, 0x98523127);
      }
    }
    if (ink == Ink.gravel || ink == Ink.moss) {
      for (int j = 0; j < 420; j++) {
        c.drawCircle(
          Offset(rand.nextDouble() * 512, rand.nextDouble() * 512),
          rand.nextDouble() * 14,
          p..color = const Color(0x2482885a),
        );
      }
    }
    c.restore();
  }
  final picture = rec.endRecording();
  final image = await picture.toImage(1536, 1536);
  picture.dispose();
  try {
    return await Texture2D.fromImage(image, opaque: true);
  } finally {
    image.dispose();
  }
}

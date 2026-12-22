import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'relief.dart';

Image _makeSheet() {
  final recorder = PictureRecorder();
  final c = Canvas(recorder)..translate(32, 32);
  void fill(Path path, int argb) =>
      c.drawPath(path, Paint()..color = Color(argb));
  void line(Path path, double width, int argb) => c.drawPath(
    path,
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width
      ..color = Color(argb),
  );
  const h = 12.0;
  final shape = Path()
    ..moveTo(-26, 6)
    ..cubicTo(-13, -h, 7, -h, 22, -2)
    ..quadraticBezierTo(7, h, -26, 6);
  fill(shape, 0xffe1d39c);
  fill(
    Path()
      ..moveTo(-26, 6)
      ..quadraticBezierTo(-3, -5, 22, -2)
      ..quadraticBezierTo(7, h, -26, 6),
    0xff8b7d5d,
  );
  line(
    Path()
      ..moveTo(-22, 4)
      ..quadraticBezierTo(1, -6, 27, 0),
    2,
    0xfff9e7ad,
  );
  line(shape, 1.4, 0xb260513a);
  c.translate(64, 0);
  c.drawOval(
    const Rect.fromLTRB(-11, -7, 11, 7),
    Paint()..color = const Color(0xfffff8dd),
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(128, 64);
  picture.dispose();
  return image;
}

class _Mote {
  _Mote(Random random)
    : x = random.nextDouble(),
      y = random.nextDouble(),
      phase = random.nextDouble() * 2 * pi,
      depth = random.nextDouble(),
      speed = .7 + .6 * random.nextDouble(),
      tint = random.nextDouble();
  final double x, y, phase, depth, speed, tint;
}

class Willows {
  static const mean = 144, count = 173;
  final _sheet = _makeSheet();
  final _paint = Paint()..filterQuality = FilterQuality.medium;
  final _transforms = Float32List(4 * count), _frames = Float32List(4 * count);
  final _colors = Int32List(count);
  final _motes = <_Mote>[];

  Willows() {
    final random = Random(23190);
    for (int i = 0; i < count; i++) {
      final mote = _Mote(random);
      _motes.add(mote);
      final left = mote.tint < .32 ? 64.0 : 0.0;
      _frames.setAll(i * 4, [left, 0, left + 64, 64]);
    }
  }
  void dispose() => _sheet.dispose();

  void paint(Canvas canvas, double time) {
    // Two gust periods share a continuous displacement. Nothing is integrated
    // from frame to frame, so a pause or slow render cannot move the front.
    final wind = time + .54 * sin(time * .78) + .16 * sin(time * 1.91);
    final gust = .5 + .5 * cos(time * .78);
    // Keep the same particles and trajectories through a gust. Only the
    // outer 20% on either side of the mean can fade in or out.
    final density = .85 + .30 * gust;
    for (int i = 0; i < count; i++) {
      final m = _motes[i],
          z = m.depth * m.depth,
          pulse = m.phase + time * m.speed;
      final drift = wind * m.speed * (.6 + .85 * z);
      var alpha = .62 + .22 * sin(pulse * 1.65);

      final rank = (i + .5) / mean;
      final fade = (.5 + (density - rank) * 10).clamp(0.0, 1.0);
      alpha *= fade * fade * (3 - 2 * fade);
      final seed = m.tint < .32;
      final size =
          (3.6 + 3.4 * z) *
          m.speed *
          (seed ? .7 : 1.2) *
          (i % 7 == 0 ? 1.42 : .93) /
          64;
      final dx = drift * 15 + 7 * sin(pulse * 1.23);
      final dy = time * (7 + 10 * z) * m.speed + 4 * sin(pulse * 1.72);
      final angle = -.32 + 1.34 * cos(pulse * 1.22);
      alpha *= .65 + .35 * cos(pulse * 2.25).abs();
      final rgb = seed ? 0xffeaae : (m.tint < .72 ? 0x467940 : 0x9ac265);
      const w = 64.0, h = 64.0;
      // Wrap at map edges only. Camera movement never changes a trajectory.
      final spanX = mw + w * size, spanY = mh + h * size;
      final x = (m.x * spanX + dx) % spanX - spanX / 2;
      final y = (m.y * spanY + dy) % spanY - spanY / 2;
      final a = size * cos(angle), b = size * sin(angle), j = i * 4;
      _transforms[j] = a;
      _transforms[j + 1] = b;
      _transforms[j + 2] = x - (a * w - b * h) * .5;
      _transforms[j + 3] = y - (b * w + a * h) * .5;
      _colors[i] = ((255 * alpha).round() << 24) | rgb;
    }
    canvas.drawRawAtlas(
      _sheet,
      _transforms,
      _frames,
      _colors,
      BlendMode.modulate,
      null,
      _paint,
    );
  }
}

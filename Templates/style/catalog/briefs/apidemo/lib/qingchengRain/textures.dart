import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';

import 'trail.dart';

// Periodic value noise, a ridged field for fractures and two channels
// of fine-scale variation for reflected light on wet stone.
Uint8List mineral() {
  const size = 512;
  final rng = Random(73);
  final pixels = Uint8List(size * size * 4);
  final bands = [
    for (int n = 4; n <= size; n *= 2)
      List.generate(n * n, (_) => rng.nextDouble() - .5),
  ];
  double sample(int x, int y, int level) {
    final n = 4 << level;
    final g = bands[level];
    final u = x * n / size, v = y * n / size;
    final i = u.floor(), j = v.floor();
    final a = smooth(0, 1, u - i), b = smooth(0, 1, v - j);
    final l = j * n, h = ((j + 1) % n) * n, k = (i + 1) % n;
    return mix(mix(g[l + i], g[l + k], a), mix(g[h + i], g[h + k], a), b);
  }

  for (int y = 0; y < size; y++) {
    for (int x = 0; x < size; x++) {
      final i = (x + y * size) * 4;
      final fine = sample(x, y, 6) * .7 + sample(x, y, 7) * .58;
      final medium =
          sample(x, y, 3) + .62 * sample(x, y, 4) + .37 * sample(x, y, 5);
      final mass =
          sample(x, y, 0) + .62 * sample(x, y, 1) + .46 * sample(x, y, 2);
      final vein = (mass + medium * .16 + fine * .042).abs();
      pixels[i] =
          (129 + mass * 126 + medium * 63 + fine * 51 - 69 * exp(-vein * 78))
              .round()
              .clamp(0, 255);
      pixels[i + 1] = (128 + medium * 99 + fine * 103).round().clamp(0, 255);
      pixels[i + 2] = (128 + fine * 168).round().clamp(0, 255);
      pixels[i + 3] = 255;
    }
  }
  return pixels;
}

// Draw three botanical silhouettes at runtime, from petiole to leaf tip.
Future<Texture2D> foliage() async {
  final recorder = ui.PictureRecorder(), rng = Random(1904);
  final c = ui.Canvas(recorder);
  const side = 512.0;
  for (int species = 0; species < 3; species++) {
    c.save();
    c.translate(species * side + 256, 510);
    c.clipRect(const ui.Rect.fromLTWH(-255, -509, 510, 510));
    final ink = ui.Paint()..strokeCap = ui.StrokeCap.round;
    void stem(ui.Offset a, ui.Offset b, double w) {
      ink
        ..color = const ui.Color(0xff857454)
        ..strokeWidth = w;
      c.drawLine(a, b, ink);
    }

    void blade(ui.Offset p, double angle, double len, double w) {
      c.save();
      c.translate(p.dx, p.dy);
      c.rotate(angle);
      final light = 130 + rng.nextInt(120);
      final path = ui.Path()
        ..moveTo(0, 0)
        ..cubicTo(-w * .93, -len * .23, -w, -len * .53, 0, -len)
        ..cubicTo(w * .84, -len * .67, w, -len * .28, 0, 0);
      ink.color = ui.Color.fromARGB(255, light, light, light);
      c.drawPath(path, ink);
      ink.color = const ui.Color(0x30070800);
      c.drawPath(
        ui.Path()
          ..moveTo(0, 0)
          ..lineTo(0, -len)
          ..cubicTo(w * .84, -len * .67, w, -len * .28, 0, 0),
        ink,
      );
      ink
        ..strokeWidth = 1.2
        ..color = const ui.Color(0x80fff4b9);
      c.drawLine(ui.Offset.zero, ui.Offset(0, -len * .9), ink);
      c.restore();
    }

    final fern = species == 2;
    final count = fern ? 29 : 10;
    var last = ui.Offset.zero;
    for (int i = 1; i <= count; i++) {
      final f = i / count;
      final p = ui.Offset(24 * sin(f * 4), -f * (fern ? 469 : 408));
      stem(last, p, (fern ? 6 : 9) * (1 - f) + 1.5);
      last = p;
      for (final sign in [-1.0, 1.0]) {
        final length =
            (fern ? 179 : 170) * (1 - f * f) * (.7 + .3 * rng.nextDouble()) +
            18;
        if (fern) {
          blade(p, sign * (1.29 - f * .64), length, 12 * (1 - f * .54));
        } else {
          final end = p + ui.Offset(length * sign, -54 - rng.nextDouble() * 40);
          stem(p, end, 3.2);
          final n = species == 0 ? 9 : 5;
          for (int k = 1; k <= n; k++) {
            final o = ui.Offset.lerp(p, end, k / n)!;
            blade(
              o,
              sign * (.3 + rng.nextDouble() * 1.74),
              species == 0
                  ? 30 + rng.nextDouble() * 40
                  : 75 + rng.nextDouble() * 83,
              species == 0 ? 10 + rng.nextDouble() * 7 : 10,
            );
          }
        }
      }
    }
    blade(last, .04, 36, 9);
    c.restore();
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage(1536, 512);
  picture.dispose();
  try {
    return await Texture2D.fromImage(image);
  } finally {
    image.dispose();
  }
}

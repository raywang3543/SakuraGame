import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/game.dart';

import 'shore.dart';
import 'sprites.dart';

class CayGame extends Game {
  static const initialAngle = -.34, initialPitch = .61;
  double angle = initialAngle, pitch = initialPitch, zoom = 1;
  double time = 0, spread = 0, overhead = 0;
  bool orbit = true, inspect = false, layers = false;
  late final List<Model> village;
  late final Shore shore;
  late final Slice sea;
  Image? atlas;
  bool _disposed = false;
  final _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;
  final _brush = Paint()..isAntiAlias = false;
  final _src = Float32List(4096 * 4), _xf = Float32List(4096 * 4);
  int _used = 0;
  double _cos = 1, _sin = 0, _flat = 1, _up = 0;

  @override
  Color backgroundColor() => const Color(0xff0b88b5);

  @override
  Future<void> onLoad() async {
    final sheet = Sheet();
    village = buildVillage();
    final shadow = <Point<int>>{};
    for (final m in village) {
      m.pack(sheet, shadow);
    }
    shore = Shore(sheet, shadow);
    sea = sheet.add(0, 0, 256, 256, 0, (x, y) {
      final a = x * pi / 128, b = y * pi / 128;
      final swell =
          sin(3 * a + 2 * b) +
          sin(5 * b - 2 * a) +
          .5 * cos(9 * b + 3 * a) +
          .18 * cos(26 * b - 12 * a);
      return swell > 1.65
          ? 0x0b91bb
          : swell > .2
          ? 0x078ab9
          : swell < -1.55
          ? 0x0876ac
          : 0x0681b3;
    });
    final texture = await sheet.bake();
    if (_disposed) {
      texture.dispose();
    } else {
      atlas = texture;
    }
  }

  @override
  void onDispose() {
    _disposed = true;
    atlas?.dispose();
    atlas = null;
    super.onDispose();
  }

  void reset() {
    angle = initialAngle;
    pitch = initialPitch;
    zoom = 1;
    orbit = inspect = layers = false;
  }

  void drag(double dx, double dy) {
    orbit = false;
    angle += dx * .009;
    pitch = (pitch - dy * .005).clamp(.39, 1.24);
  }

  @override
  void update(double dt) {
    dt = min(.06, dt);
    time += dt;
    if (orbit) angle = (angle + dt * .14) % (2 * pi);
    spread = (spread + (layers ? dt : -dt) * 2).clamp(0, 1);
    overhead = (overhead + (inspect ? dt : -dt) * 2).clamp(0, 1);
  }

  double _depth(num x, num y) => x * _sin + y * _cos;
  Offset project(num x, num y, num z) =>
      Offset(x * _cos - y * _sin, _depth(x, y) * _flat - z * _up);
  double get _gap => spread * spread * (3 - 2 * spread);

  // One transform per sprite. Tilt the canvas once for all horizontal planes.
  void _add(Slice slice, double x, double y, double altitude) {
    final i = _used;
    final rect = slice.source;
    _src[i] = rect.left;
    _src[i + 1] = rect.top;
    _src[i + 2] = rect.right;
    _src[i + 3] = rect.bottom;
    _xf[i] = _cos;
    _xf[i + 1] = _sin;
    _xf[i + 2] = x + slice.dx * _cos - slice.dy * _sin;
    _xf[i + 3] = y + _depth(slice.dx, slice.dy) - altitude * _up / _flat;
    _used += 4;
  }

  void _flush(Canvas canvas) {
    if (_used == 0) return;
    canvas.save();
    canvas.scale(1, _flat);
    canvas.drawRawAtlas(
      atlas!,
      Float32List.sublistView(_xf, 0, _used),
      Float32List.sublistView(_src, 0, _used),
      null,
      null,
      null,
      _paint,
    );
    canvas.restore();
    _used = 0;
  }

  void _block(Canvas c, double x, double y, double w, double h, int color) {
    _brush.color = Color(color);
    c.drawRect(
      Rect.fromLTWH(x.roundToDouble(), y.roundToDouble(), w, h),
      _brush,
    );
  }

  void _waves(Canvas canvas, double w, double h) {
    // The far sea is a seamless repeat. Glints stay horizontal to the viewer.
    final tile = sea.source;
    for (double y = -h.ceilToDouble(); y < h; y += tile.height) {
      for (double x = -w.ceilToDouble(); x < w; x += tile.width) {
        canvas.drawImageRect(
          atlas!,
          tile,
          tile.shift(Offset(x - tile.left, y - tile.top)),
          _paint,
        );
      }
    }
    final random = Random(278);
    for (int i = 0; i < 1300; i++) {
      final x = random.nextDouble() * 840 - 420,
          y = random.nextDouble() * 640 - 320;
      final t = time * (1 + random.nextDouble()) + i;
      if (x.abs() > w + 10 || y.abs() > h + 5) continue;
      final shimmer = cos(t);
      final length = 2 + (4 + 4 * shimmer).roundToDouble();
      _block(
        canvas,
        x + sin(t) * 3,
        y,
        length,
        1,
        shimmer > .86 ? 0xff81e6e8 : 0x773fc2da,
      );
      if (shimmer > .97) {
        _block(canvas, x + 4, y - 2, 1, 5, 0xffd4ffff);
        _block(canvas, x + 2, y, 5, 1, 0xffffffff);
      }
    }
    _add(shore.ground.first, 0, 0, 0);
    _add(shore.foam[(time * 5).floor() % 6], 0, 0, 0);
    _flush(canvas);
    for (int i = 0; i < 240; i++) {
      final x = random.nextInt(300) - 150, y = random.nextInt(250) - 125;
      if (shore.band(x, y) == 0 || shore.band(x, y) > 3) continue;
      final p = project(x, y, 0);
      _block(
        canvas,
        p.dx,
        p.dy,
        2 + (2 + sin(time * 3 + i) * 2).roundToDouble(),
        1,
        0x889bfff1,
      );
    }
    for (final m in village) {
      if (m.base != 0 || overhead > 0) continue;
      final p = project(m.x, m.y, 0);
      final phase = (time * .5 + m.x * .26) % 1;
      _brush
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Color.fromARGB((190 * (1 - phase)).round(), 226, 255, 234);
      final r = (m.afloat ? 16 : 7) + phase * 9;
      final oval = Rect.fromCenter(
        center: p,
        width: r * 2,
        height: r * 2 * _flat,
      );
      canvas.drawArc(oval, .24, 2.52, false, _brush);
      canvas.drawArc(oval, 3.7, 1.85, false, _brush);
      _brush.style = PaintingStyle.fill;
    }
  }

  void _terrain(Canvas canvas) {
    if (overhead == 1) {
      _add(shore.map, 0, 0, 0);
    } else {
      for (final s in shore.ground.skip(1)) {
        _add(s, 0, 0, s.z);
      }
    }
    _flush(canvas);
    if (overhead == 0) return;
    const r = DualGrid.radius, d = DualGrid.step;
    canvas.save();
    canvas.scale(1, _flat);
    canvas.rotate(angle);
    _brush
      ..color = Color.fromARGB((overhead * 118).round(), 4, 45, 70)
      ..strokeWidth = .55;
    // The dark lines show logical cells. White squares are the actual
    // half-offset display tiles that cross the waterline.
    for (int k = -r + d ~/ 2; k < r; k += d) {
      final a = k.toDouble();
      canvas.drawLine(
        Offset(a, -r.toDouble()),
        Offset(a, r.toDouble()),
        _brush,
      );
      canvas.drawLine(
        Offset(-r.toDouble(), a),
        Offset(r.toDouble(), a),
        _brush,
      );
    }
    for (int j = 0; j <= DualGrid.n; j++) {
      for (int i = 0; i <= DualGrid.n; i++) {
        final h = shore.grid.heights[j * (DualGrid.n + 1) + i];
        final x = (i * d - r).toDouble(), y = (j * d - r).toDouble();
        if (i < DualGrid.n && j < DualGrid.n) {
          final mask = shore.grid.mask(i, j, 0);
          if (mask != 0 && mask != 15) {
            _brush
              ..color = const Color(0xfffffbce)
              ..style = PaintingStyle.stroke
              ..strokeWidth = .7;
            canvas.drawRect(
              Rect.fromLTWH(x, y, d.toDouble(), d.toDouble()),
              _brush,
            );
            _brush.style = PaintingStyle.fill;
          }
        }
        _block(
          canvas,
          x - 1,
          y - 1,
          2,
          2,
          h >= 19
              ? 0xff086739
              : h >= 0
              ? 0xffcb5b23
              : 0xff093d72,
        );
      }
    }
    canvas.restore();
  }

  void _models(Canvas canvas) {
    for (final m in village) {
      m.depth = _depth(m.x, m.y);
    }
    village.sort((a, b) => a.depth.compareTo(b.depth));
    for (final m in village) {
      final x = m.x * _cos - m.y * _sin;
      final bob = m.afloat ? sin(time * 2) * 1.2 : 0.0;
      for (final s in m.slices) {
        final z = m.base + s.z + bob + (s.z ~/ 12) * 16 * _gap;
        // Intermediate slice closes hairline openings at shallow angles.
        if (s.z > 0 && _flat < .83) {
          _add(s, x, m.depth, z - .5);
          if (_flat < .4) {
            _add(s, x, m.depth, z - .25);
          }
        }
        _add(s, x, m.depth, z);
      }
      if (m.effect != null) {
        _flush(canvas);
        switch (m.effect!) {
          case Effect.lantern:
            _beacon(canvas, m);
          case Effect.chimney:
            _smoke(canvas, m);
        }
      }
    }
    _flush(canvas);
  }

  void _beacon(Canvas c, Model m) {
    // A short glint as the lamp turns towards the viewer.
    final light = project(m.x, m.y, m.base + 87 + 112 * _gap);
    final pulse = pow(max(0, cos(time * 2.3 - angle)), 12).toDouble();
    final glow = Paint()
      ..shader = Gradient.radial(light, 22, [
        Color.fromARGB((58 + 148 * pulse).round(), 255, 252, 165),
        const Color(0x00ffae3d),
      ]);
    c.drawCircle(light, 22, glow);
    if (pulse > .5) {
      final w = (pulse * 15).roundToDouble();
      _block(c, light.dx - w, light.dy, w * 2, 1, 0xfffffac6);
      _block(c, light.dx, light.dy - 3, 1, 7, 0xffffffff);
    }
  }

  void _smoke(Canvas c, Model m) {
    for (int i = 0; i < 6; i++) {
      final t = (time * .34 + i / 6) % 1;
      final p = project(
        m.x + 12 + t * 16,
        m.y - 7 + sin(t * 8) * 2,
        m.base + 53 + 64 * _gap + t * 29,
      );
      final s = 3 + (6 * t).roundToDouble();
      final col = Color.fromARGB(
        ((1 - t) * 176).round(),
        255,
        248,
        220,
      ).toARGB32();
      _block(c, p.dx - s / 2, p.dy - s / 2, s, s - 1, col);
    }
  }

  void _gulls(Canvas c, {required bool behind}) {
    for (int i = 0; i < 4; i++) {
      final a = time * .34 + i * .39;
      final x = 126 * cos(a), y = 104 * sin(a);
      if ((_depth(x, y) < 0) != behind) continue;
      final p = project(x, y, 53 + 12 * sin(a * 3 + i));
      final flap = (sin(i * 2 + time * 6) * 2).roundToDouble();
      for (final d in [-1, 1]) {
        _block(c, p.dx + 2 * d - 1, p.dy - 1, 3, 2, 0xffffffff);
        _block(c, p.dx + 4 * d - 1, p.dy + flap - 1, 2, 1, 0xff274563);
      }
      _block(c, p.dx - 1, p.dy, 3, 2, 0xffecf7ed);
      _block(c, p.dx, p.dy + 2, 1, 1, 0xffe97931);
    }
  }

  @override
  void render(Canvas canvas) {
    if (atlas == null) return;
    _cos = cos(angle);
    _sin = sin(angle);
    final top = overhead * overhead * (3 - 2 * overhead);
    // Lower the camera in the exploded view so even the widest floors separate.
    final view = pitch + (.27 + (pitch - initialPitch) * .22 - pitch) * _gap;
    final inclination = view + (pi / 2 - view) * top;
    _flat = sin(inclination);
    _up = cos(inclination);
    final area = max(1.0, size.y - 62);
    final scale =
        zoom *
        min(
          size.x / (342 + 28 * top),
          area /
              (253 +
                  115 * _gap +
                  112 * top +
                  45 * (pitch - initialPitch) * (1 - top)),
        );
    if (scale <= 0) return;
    final cy = area * .5 + scale * (21 + 101 * _gap) * (1 - top);
    canvas.save();
    canvas.translate(size.x / 2, cy);
    canvas.scale(scale);
    _waves(canvas, size.x / scale / 2 + 2, max(cy, size.y - cy) / scale + 2);
    _terrain(canvas);
    if (overhead < 1) {
      if (overhead > 0) {
        canvas.saveLayer(
          null,
          Paint()
            ..color = Color.fromARGB(
              ((1 - overhead) * 255).toInt(),
              255,
              255,
              255,
            ),
        );
      }
      _gulls(canvas, behind: true);
      _models(canvas);
      _gulls(canvas, behind: false);
      if (overhead > 0) canvas.restore();
    }
    canvas.restore();
  }
}

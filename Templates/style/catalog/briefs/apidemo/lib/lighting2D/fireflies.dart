part of 'main.dart';

/// Only the luminous details are above the darkness layer. The large pools
/// of light, their falloff and the six cast shadows are drawn by engine2d.
class _Fireflies extends Component {
  _Fireflies(this.game) : super(priority: game.lights.priority + 1);
  final CourtGame game;
  final _paint = Paint();
  final _dust = math.Random(95);
  late final _specks = List.generate(
    78,
    (i) => (
      x: _dust.nextDouble() * 1650,
      y: _dust.nextDouble() * 920,
      phase: _dust.nextDouble() * math.pi * 2,
      speed: .35 + _dust.nextDouble(),
    ),
  );
  final wing = Path()
    ..moveTo(0, 0)
    ..cubicTo(8, -19, 28, -27, 40, -27)
    ..cubicTo(32, -12, 40, -2, 17, 4)
    ..quadraticBezierTo(30, 10, 16, 26)
    ..quadraticBezierTo(15, 34, 20, 39)
    ..quadraticBezierTo(2, 24, 0, 0);
  final veins = Path()
    ..moveTo(0, 1)
    ..quadraticBezierTo(13, -3, 33, -21)
    ..moveTo(6, 0)
    ..quadraticBezierTo(20, 0, 29, -8)
    ..moveTo(3, 3)
    ..quadraticBezierTo(12, 10, 14, 22);
  final gold = Paint()
    ..color = const Color(0xffc27622)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.35;
  final fill = Paint()
    ..shader = ui.Gradient.linear(
      const Offset(2, 4),
      const Offset(40, -20),
      const [
        Color(0xfffffff8),
        Color(0xfffff8aa),
        Color(0xffffae2c),
        Color(0xfffffff6),
      ],
      const [0, .43, .78, 1],
    );

  final _traces = <Offset>[];
  double _elapsed = 0;

  @override
  void update(double dt) {
    _elapsed += dt;
    if (_elapsed > .035) {
      _elapsed %= .035;
      _traces.add(Offset(game._position.x, game._position.y));
      if (_traces.length > 20) _traces.removeAt(0);
    }
  }

  void _glow(Canvas canvas, Offset p, double radius, Color color) {
    _paint
      ..shader = ui.Gradient.radial(
        p,
        radius,
        [
          color,
          color.withValues(alpha: color.a * .32),
          color.withValues(alpha: 0),
        ],
        const [0, .38, 1],
      )
      ..blendMode = BlendMode.plus;
    canvas.drawCircle(p, radius, _paint);
    _paint
      ..shader = null
      ..blendMode = BlendMode.srcOver;
  }

  // A narrow highlight on the side facing the moth keeps relief legible
  // even when the top of a pillar lies entirely inside the shadow mask.
  void _lightStoneEdges(Canvas canvas, Offset source, double darkness) {
    final stroke = Paint()
      ..strokeCap = StrokeCap.round
      ..blendMode = BlendMode.plus;
    for (final pillar in _pillars) {
      final delta = source - pillar;
      final intensity =
          darkness *
          (1 - delta.distance / game._key.config.radius).clamp(0.0, 1.0);
      if (intensity <= 0) continue;
      if (game.cone &&
          math.cos((-delta).direction - game._key.angle) < math.cos(.62)) {
        continue;
      }
      for (var i = 0; i < _hull.length; i++) {
        final start = _hull[i];
        final end = _hull[(i + 1) % _hull.length];
        final edge = end - start;
        final cosine =
            (edge.dy * delta.dx - edge.dx * delta.dy) /
            (edge.distance * delta.distance);
        if (cosine <= 0) continue;
        final alpha = intensity * cosine;
        for (final width in const [7.0, 2.0]) {
          stroke
            ..strokeWidth = width
            ..color = const Color(0xffffb957)
                .withValues(alpha: alpha * (width > 2 ? .18 : .78));
          canvas.drawLine(pillar + start, pillar + end, stroke);
        }
      }
    }
  }

  @override
  void render(Canvas canvas) {
    final t = game.time;
    final p = Offset(game._position.x, game._position.y);
    final darkness = game.lights.color!.a;
    final area = game.camera.visibleWorldRect.inflate(20);
    final dot = Paint()..blendMode = BlendMode.plus;
    if (game.shadows && darkness > 0 && !game.lights.debug) {
      _lightStoneEdges(canvas, p, darkness);
    }
    for (final lamp in _lanterns) {
      _glow(
        canvas,
        lamp,
        57 + 5 * math.sin(5 * t + lamp.dx),
        const Color(0xbaff831a),
      );
      _glow(canvas, lamp, 18, const Color(0xffffc75a));
    }
    for (final s in _specks) {
      final a = t * s.speed + s.phase;
      final c = Offset(s.x + 18 * math.sin(a), s.y + 25 * math.cos(.8 * a));
      if (!area.contains(c)) continue;
      final v = math.pow(.5 + .5 * math.sin(2 * a), 2).toDouble() * darkness;
      if (v < .045) continue;
      final tint = (c.dx < 245 || c.dx > 1427)
          ? const Color(0xff5fffee)
          : const Color(0xffffe776);
      canvas.drawCircle(c, 1 + v * 1.7, dot..color = tint.withValues(alpha: v));
      if (v > .38) _glow(canvas, c, 16 * v, tint.withValues(alpha: v * .45));
    }

    for (var i = 0; i < _traces.length; i++) {
      final f = i / _traces.length;
      final c =
          _traces[i] +
          Offset(
            math.sin(i * 2.3 + t) * 16,
            math.cos(i + t * 1.8) * 10 + 24 * (1 - f),
          );
      canvas.drawCircle(
        c,
        2.6 * f,
        dot..color = const Color(0xffffd769).withValues(alpha: f * .87),
      );
    }
    _glow(canvas, p, 78 + 7 * math.sin(t * 3), const Color(0xafff9b1a));
    _glow(canvas, p, 35, const Color(0xfffff1a6));
    canvas.save();
    canvas.translate(p.dx, p.dy);
    canvas.rotate(
      game.cone ? game._key.angle + math.pi / 2 : .33 * math.sin(t * 2) - .34,
    );
    for (final side in [-1, 1]) {
      canvas.save();
      canvas.scale(side * (.76 + .24 * math.sin(t * 14)), 1);
      canvas.drawPath(wing, fill);
      canvas.drawPath(wing, gold);
      canvas.drawPath(veins, gold);
      canvas.drawCircle(
        const Offset(24, -12),
        3.8,
        Paint()..color = const Color(0xff984f20),
      );
      canvas.drawCircle(
        const Offset(24, -12),
        2.4,
        Paint()..color = const Color(0xfffcffda),
      );
      canvas.drawPath(
        Path()
          ..moveTo(0, -4)
          ..quadraticBezierTo(2, -17, 10, -20),
        gold,
      );
      canvas.restore();
    }
    canvas.drawOval(
      const Rect.fromLTWH(-3, -8, 6, 23),
      Paint()..color = const Color(0xff773b1a),
    );
    canvas.restore();
  }
}

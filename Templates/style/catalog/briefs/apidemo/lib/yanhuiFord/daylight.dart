import 'dart:math';
import 'dart:ui';

/// Scattered sunlight over the painted landscape, below the falling leaves.
class DaylightHalo {
  static const _unit = Rect.fromLTRB(-1, -1, 1, 1);
  static const light = Color(0xffffcf77);
  DaylightHalo()
    : _bloom = Paint()
        ..blendMode = BlendMode.screen
        ..shader = Gradient.radial(
          Offset.zero,
          1,
          [
            const Color(0xffffffff),
            Color.lerp(light, const Color(0xffffffff), .75)!.withAlpha(215),
            light.withAlpha(108),
            light.withAlpha(36),
            light.withAlpha(7),
            light.withAlpha(0),
          ],
          const [0, .12, .31, .54, .78, 1],
        ),
      _haze = Paint()
        ..blendMode = BlendMode.plus
        ..shader = Gradient.radial(
          Offset.zero,
          1,
          [
            light,
            light.withAlpha(204),
            light.withAlpha(84),
            light.withAlpha(14),
            light.withAlpha(0),
          ],
          const [0, .21, .48, .76, 1],
        );

  final Paint _bloom, _haze;

  void dispose() {
    _bloom.shader?.dispose();
    _haze.shader?.dispose();
  }

  void _wash(
    Canvas c,
    Paint pen,
    double x,
    double y,
    double w,
    double h,
    double alpha,
  ) {
    c.save();
    c.translate(x, y);
    c.scale(w, h);
    pen.color = const Color(0xffffffff).withValues(alpha: alpha);
    c.drawRect(_unit, pen);
    c.restore();
  }

  // Original north-west clearing and the oblique light over the treetops.
  void paint(Canvas c, double time, {required bool foreground}) {
    const origin = Offset(-1004.596, -711.5);
    final t = time * .32;
    final strength = .94 + .06 * sin(t);
    c.save();
    c.translate(origin.dx, origin.dy);
    // Match the north-west key light and south-east cast shadows.
    c.rotate(atan2(.41, .62));
    if (foreground) {
      // Soft scattering over trees, with the hot core below them.
      _wash(c, _bloom, 0, 0, 540, 386, .24 * strength);
      _wash(c, _haze, 278, -39 + 7 * sin(t), 650, 78, .057 * strength);
      _wash(c, _haze, 182, 64 + 9 * sin(t + 1), 530, 39, .044 * strength);
    } else {
      _wash(c, _bloom, 0, 0, 508, 354, .73 * strength);
      _wash(c, _haze, 108, 0, 678, 274, .078 * strength);
    }
    c.restore();
  }
}

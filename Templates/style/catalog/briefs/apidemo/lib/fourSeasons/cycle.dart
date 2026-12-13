import 'dart:math';

import 'package:vector_math/vector_math.dart' show Vector3, Vector4;

const year = 10.8;
const stops = [1.43, 3.77, 6.59, 9.48];

double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Vector3 _linear(int rgb) {
  double channel(int shift) {
    final v = ((rgb >> shift) & 255) / 255;
    return v <= .04045 ? v / 12.92 : pow((v + .055) / 1.055, 2.4).toDouble();
  }

  return Vector3(channel(16), channel(8), channel(0));
}

// Every row contains spring, summer, autumn and winter in that order.
final _swatches = <String, List<int>>{
  'clay': [0xaf7458, 0xac6f47, 0xaf674e, 0xbd927b],
  'bark': [0x795541, 0x775136, 0x82553a, 0x6c5549],
  'low': [0x5f8d4b, 0x315a32, 0xaf4738, 0x7c644d],
  'high': [0xa4b869, 0x78a84b, 0xeab157, 0x9c865c],
  'accent': [0x729758, 0x57883c, 0xb83a32, 0x926d58],
  'grassShade': [0x65804a, 0x53743b, 0x777743, 0x777b55],
  'grassSun': [0x9eaa62, 0x8da052, 0xa09958, 0x92966d],
  'water': [0x327c78, 0x296e66, 0x3f736b, 0x528b94],
  'edge': [0x93aa75, 0x7f9d68, 0x9c9e69, 0xa5c1b4],
  'sand': [0x998152, 0x8f754c, 0x9f7c51, 0xa08e75],
  'blade': [0x84954e, 0x658734, 0x9d873e, 0x929475],
}.map((key, row) => MapEntry(key, row.map(_linear).toList()));

class Season {
  Season(double time) : t = time % year {
    final paletteTime = (t + .43) % year / (year / 4);
    final index = paletteTime.floor(), next = (index + 1) % 4;
    final mix = smooth(.72, 1, paletteTime - index);
    active = mix >= .54 ? next : index;
    for (final entry in _swatches.entries) {
      final row = entry.value;
      colors[entry.key] = row[index] * (1 - mix) + row[next] * mix;
    }
    // Thaw continues across the end of the loop.
    final winter = t < 1.4 ? t + year : t;
    final remaining = 1 - smooth(year - .48, year + .88, winter);
    snow = smooth(7.56, 9.54, winter) * remaining;
    ice = smooth(7.7, 9.28, winter) * remaining;
    final spring = t > 10.04 ? t - year : t;
    leaves = smooth(-.36, 1.22, spring) * (1 - smooth(5.53, 7.78, spring));
    bloom = smooth(.22, 1.47, t) * (1 - smooth(1.76, 2.63, t));
    shimmer = smooth(1.87, 2.95, t) * (1 - smooth(4.49, 5.31, t));
  }
  final double t;
  final colors = <String, Vector3>{};
  late final int active;
  late final double snow, ice, leaves, bloom, shimmer;
  double get angle => t / year * 2 * pi;
  Vector4 get cycle => Vector4(t / year, snow, ice, shimmer);

  Vector4 leafTint(double tint, double warmth, {double light = 1}) {
    final rgb =
        ((colors['low']! * (1 - tint) + colors['high']! * tint) * (1 - warmth) +
            colors['accent']! * warmth) *
        light;
    return Vector4(rgb.x, rgb.y, rgb.z, 1);
  }
}

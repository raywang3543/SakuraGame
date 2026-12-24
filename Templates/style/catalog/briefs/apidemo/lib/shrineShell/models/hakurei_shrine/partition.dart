part of 'model.dart';

// Elevation separates the overhanging roof from the hall and terrace. Warp
// only the sample domain, never the physical coordinates of the shrine.
const _sites = [
  (-2.45, 8.55, -3.42),
  (2.5, 8.35, -2.26),
  (-2.12, 2.48, -2.28),
  (2.4, 2.54, -2.1),
  (-6.42, 1.28, -6.28),
  (6.18, 1.36, -6.72),
  (-6.78, 1.46, 1.61),
  (6.72, 1.4, -.25),
  (-4.25, 1.28, 6.32),
  (4.5, 1.54, 6.18),
];
double _sq(double n) => n * n;
List<double> _surfaceField(V p) {
  final x = p.x, y = math.max(.22, p.y), z = p.z;
  final u =
      x +
      .64 * math.sin(1.24 * z + .6 * y) +
      .23 * math.sin(2.59 * z - .54 * x) +
      .12 * math.sin(2.7 * y + x);
  final w =
      z + .53 * math.sin(1.47 * x - .9 * y) + .23 * math.cos(2.4 * x + 1.4 * z);
  final h =
      1.78 * y + .34 * math.cos(x * 1.3 + z) + .28 * math.sin(z * 1.7 - .6 * x);
  final eaves =
      22 * math.max(0.0, y - 2.05) * math.max(0.0, 1 - math.max(0.0, z - 2.7));
  return List.generate(10, (i) {
    final s = _sites[i];
    return _sq(u - s.$1) + _sq(h - s.$2) + _sq(w - s.$3) + (i >= 4 ? eaves : 0);
  }, growable: false);
}

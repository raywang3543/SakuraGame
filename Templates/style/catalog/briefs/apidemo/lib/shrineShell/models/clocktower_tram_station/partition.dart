part of 'model.dart';

// Seven street-level cells, including the two roof wings. The final three
// follow the vertical axis of the tower from the entrance to the spire.
const _sites = [
  (-5.8, 2.8, -5.8),
  (-5.65, 2.8, 1.2),
  (1.2, 2.8, -5.65),
  (-4.6, .8, 5.9),
  (5.9, .8, -4.6),
  (.8, .8, 5.3),
  (5.55, .8, 3.22),
  (-2.1, 2.15, -2.1),
  (-2.1, 8.15, -2.1),
  (-2.1, 16.5, -2.1),
];

List<double> _surfaceField(V p) {
  final x = p.x / _scale, y = (p.y - _ground) / _scale, z = p.z / _scale;
  final u =
      x + .42 * math.sin(1.47 * z + .45 * y) + .18 * math.sin(x + 2.7 * y);
  final v =
      z + .42 * math.sin(1.23 * x - .63 * y) + .18 * math.cos(z + 2.45 * y);
  final h = y + .38 * math.cos(1.8 * x + z) + .21 * math.sin(2.2 * z - .73 * y);
  return List.generate(_sites.length, (i) {
    final (sx, sy, sz) = _sites[i];
    final dx = u - sx, dz = v - sz, dy = (h - sy) * .83;
    return dx * dx + dz * dz + dy * dy;
  }, growable: false);
}

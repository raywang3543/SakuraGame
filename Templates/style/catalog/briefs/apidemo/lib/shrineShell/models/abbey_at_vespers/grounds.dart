part of 'model.dart';

void _grounds(Workshop b) {
  b.box(-.15, -.79, .13, 24.4, .9, 16.9, 0x49372b, Ink.cedar);
  b.box(-.15, -.65, .13, 24.52, .1, 17.02, 0xb2975a);
  b.box(-.15, -.18, .13, 24.34, .36, 16.85, 0x7f794a, Ink.moss);
  b.plane(-.1, .035, .23, 19.62, 13.5, 0xb49771, Ink.gravel);
  for (final s in sides) {
    b.box(0, .28, 8 * s, 23.6, .57, .41, _stone, Ink.stone);
    b.box(0, .59, 8 * s, 23.66, .1, .51, _trim);
    b.box(s * 11.59, .23, 0, .36, .46, 15.9, _stone, Ink.stone);
  }
  final rng = Random(44);
  for (final (x, z) in [
    (-10.6, -6.4),
    (-10.92, 5.41),
    (9.32, -4.89),
    (10.7, 2.82),
    (-7.28, .51),
    (-6.14, 6.91),
    (4.73, 7.41),
    (6.06, 7.38),
    (9.94, 6.84),
    (10.15, -.11),
    (-2.56, -7.36),
  ]) {
    b.at(x, 0, z, 0, () {
      b.post(0, 0, 0, .14, 1.75, 0x644633, top: .09);
      for (int i = 0; i < 11; i++) {
        final a = i * 2.4, h = rng.nextDouble();
        b.lump(
          .73 * cos(a) * h,
          2.97 - h,
          .73 * sin(a) * h,
          .49,
          .81,
          .51,
          i.isEven ? 0x3c5028 : 0x64713a,
          n: 6,
        );
      }
    }, pin: true);
  }
}

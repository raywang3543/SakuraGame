part of 'model.dart';

const _leaf = [0xb74317, 0xd76312, 0xeb9215, 0xffbb27, 0xffd756];
void _canopy(Workshop b) {
  final random = Random(202611);
  b.at(-2.1, 0, -2.1, 0, () {
    b.post(0, .21, 0, .54, 8.13, 0x754627, top: .324, n: 14);
    void crown(V p, double r) {
      b.lump(p.x, p.y, p.z, r, r * .76, r, _leaf[2], n: 9);
      for (int i = 0; i < 50; i++) {
        final a = tau * i / 50 + random.nextDouble() * .43;
        final y = random.nextDouble() * 1.75 - .81;
        final d = sqrt(1 - y * y) * r * (.68 + .375 * random.nextDouble());
        final c = p + V(d * sin(a), r * y * .73, d * cos(a));
        final size = r * (.135 + .166 * random.nextDouble());
        final tone = (1.9 + y * 1.32 + random.nextDouble() * 1.88)
            .floor()
            .clamp(0, 4);
        b.lump(c.x, c.y, c.z, size, size * .96, size * 1.18, _leaf[tone], n: 5);
        for (int j = 0; j < 4; j++) {
          final v =
              c +
              V(
                    random.nextDouble() - .5,
                    random.nextDouble() - .4,
                    random.nextDouble() - .5,
                  ) *
                  size *
                  1.96;
          b.tri(
            v + V(-.074, .031, -.074),
            v + V(0, .06, .114),
            v + V(.141, -.06, .068),
            _leaf[random.nextInt(3) + 2],
          );
        }
      }
    }

    for (int i = 0; i < 9; i++) {
      final a = i * tau / 9 + .33,
          root = V(0, 6.42, 0),
          joint = radial(1.74, 8.13, a);
      final tip = radial(
        3.81 + random.nextDouble() * .53,
        9.42 + sin(i * 4) * .42,
        a,
      );
      b.beam(root, joint, .282, 0x7c4924, end: .185, n: 9);
      b.beam(joint, tip, .193, 0x965120, end: .064);
      crown(tip, 1.69);
      crown(radial(2.49, 10.52, a + .39), 1.61);
    }
    b.beam(V(0, 7.66, 0), V(.15, 11.31, .13), .32, 0x794329, end: .1);
    crown(V(.1, 11.45, .1), 1.98);
  });
}

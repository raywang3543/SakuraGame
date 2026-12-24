part of 'model.dart';

extension _Grove on _Shrine {
  void grove() {
    const x = 6.8, z = 5.24;
    anchored(x, .115, z, () {
      final fork = V(x - .24, 1.94, z + .085);
      rod(V(x, .12, z), fork, .298, 0x573034, tip: .178, ink: Ink.bark);
      for (int i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        rod(
          V(x, .67, z),
          V(x + .75 * math.cos(a), .15, z + .69 * math.sin(a)),
          .16,
          0x633533,
          tip: .039,
        );
      }
      for (int i = 0; i < 11; i++) {
        final a = i * 2.4, r = i < 8 ? 1.25 + noise(.22) : .5;
        final end = V(
          x + math.cos(a) * r,
          3.44 + noise(.49) + (i < 8 ? 0 : 1.07),
          z + r * math.sin(a),
        );
        final turn =
            (fork + end) * .5 + V(.25 * math.cos(a), -.25, .23 * math.sin(a));
        rod(fork, turn, .13, 0x542a2c, tip: .098, sides: 6);
        rod(turn, end, .095, 0x673936, tip: .034, sides: 6);
        lump(end.x, end.y, end.z, .88, .54, .8, i.isEven ? 0xee8fa9 : 0xf8a7c3);
        for (int j = 0; j < 15; j++) {
          final dx = noise(.75), dz = noise(.72);
          final color = [
            0xffbdd6,
            0xffd3d6,
            0xe784aa,
            0xffefe6,
            0xffadc4,
          ][rng.nextInt(5)];
          lump(
            end.x + dx,
            end.y + .21 + noise(.39),
            end.z + dz,
            .274,
            .258,
            .245,
            color,
            n: 5,
          );
        }
      }
    });
    for (final p in [(-5.83, -7.14), (7.67, -6.11), (-7.62, -4.56)]) {
      final (x, z) = p;
      anchored(x, .12, z, () {
        post(x, z, .12, 2.87, .154, 0x582523);
        for (int i = 0; i < 12; i++) {
          final a = i * 2.4, r = 1 - i * .08;
          final v = V(
            x + math.cos(a) * r,
            1.34 + i * .177,
            z + math.sin(a) * r,
          );
          rod(V(x, v.y - .42, z), v, .067, _dark, sides: 5);
          lump(v.x, v.y, v.z, .89, .53, .84, i.isEven ? 0x37684d : 0x508055);
          lump(v.x + .1, v.y + .22, v.z, .69, .37, .63, 0x6b985d);
        }
      });
    }
    for (int i = 0; i < 106; i++) {
      final x = noise(8.45), z = noise(8.41);
      if (x.abs() < 5.92 && z > -6.9) continue;
      final r = .18 + rng.nextDouble() * .46;
      lump(
        x,
        .16 + r * .27,
        z,
        r,
        r * .74,
        r,
        i % 4 == 0
            ? 0x8c8875
            : i.isEven
            ? 0x7fa644
            : 0x588348,
        n: 6,
      );
      if (i.isEven) {
        lump(x + .12, .3 + r * .7, z, .078, .094, .082, _ivory, n: 4);
      }
    }
    for (int i = 0; i < 390; i++) {
      final x = noise(8.63), z = noise(8.72);
      if (x.abs() < 5.9 && z < 2.1 && z > -6.84 || x.abs() < 1.72) continue;
      final h = .124;
      if (i % 3 == 0) {
        lump(x, h, z, .099, .073, .083, 0xb8a68a, n: 4);
      } else {
        for (int j = 0; j < 3; j++) {
          tri(
            V(x - .046, h, z),
            V(x + noise(.112), h + .15 + noise(.075), z + noise(.075)),
            V(x + .037, h, z + .026),
            j == 0 ? 0x597742 : 0x94aa50,
          );
        }
      }
    }
    for (int i = 0; i < 170; i++) {
      final x = 5.95 + noise(2.88), z = 5.55 + noise(3.1);
      plane(
        x,
        .135,
        z,
        .045 + noise(.02),
        .071,
        i.isEven ? 0xffbdd8 : 0xffebed,
      );
    }
  }
}

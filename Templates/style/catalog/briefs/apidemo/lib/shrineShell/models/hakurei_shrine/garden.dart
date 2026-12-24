part of 'model.dart';

extension _Garden on _Shrine {
  void yard() {
    // Terrain and terrace form an open skin.
    for (int i = 0; i < 36; i++) {
      for (int j = 0; j < 36; j++) {
        final x = (i - 17.5) * .5, z = (j - 17.5) * .5;
        final raised = x.abs() < 5.5 && z < 1.5 && z > -6.5;
        final gravel =
            z > 2.5 && x.abs() < 3.65 + (z - 2.5) * .292 + noise(.27);
        final moss = [0x93ad58, 0x8faa54, 0x99b35c, 0x88a553][rng.nextInt(4)];
        plane(
          x,
          raised ? 1.045 : .115,
          z,
          .5,
          .5,
          raised
              ? 0xd8cfb6
              : gravel
              ? 0xf2dfbb
              : moss,
          raised
              ? Ink.stone
              : gravel
              ? Ink.gravel
              : Ink.moss,
        );
      }
    }
    for (int i = 0; i < 22; i++) {
      for (final s in [-1.0, 1.0]) {
        final x = -5.25 + .5 * i;
        final z = s < 0 ? -6.5 : 1.5;
        for (int j = 0; j < 2; j++) {
          final y = .115 + j * .465;
          quad(
            V(x - .25, y, z),
            V(x + .25, y, z),
            V(x + .25, y + .465, z),
            V(x - .25, y + .465, z),
            (i + j) % 3 == 0 ? _stone : 0xcbbda6,
            Ink.stone,
          );
        }
        if (i < 16) {
          box(s * 5.5, .58, -6.25 + .5 * i, .071, .93, .502, _stone, Ink.stone);
        }
      }
    }
    for (int i = 0; i < 7; i++) {
      final h = (7 - i) * .134;
      box(
        0,
        .115 + h / 2,
        1.63 + i * .24,
        3.13,
        h,
        .25,
        i.isEven ? _stone : 0xd6c8ac,
        Ink.stone,
      );
      box(0, .12 + h, 1.73 + i * .24, 3.15, .028, .056, 0xf4e5cd);
    }
    for (final s in [-1.0, 1.0]) {
      for (int i = 0; i < 7; i++) {
        box(
          1.71 * s,
          .615 - i * .06,
          1.62 + i * .24,
          .23,
          .96 - i * .12,
          .246,
          _stone,
          Ink.stone,
        );
      }
    }
    for (int i = 0; i < 10; i++) {
      final z = 3.47 + i * .575;
      box(
        noise(.04),
        .148,
        z,
        2.32 + noise(.13),
        .085,
        .535,
        i.isEven ? 0xb5b0a7 : 0xc9c1b3,
        Ink.stone,
      );
      for (final s in [-1.0, 1.0]) {
        box(1.37 * s, .148, z, .29, .079, .55, 0xb1a58b, Ink.stone);
      }
    }
    for (final s in [-1.0, 1.0]) {
      for (int i = 0; i < 10; i++) {
        lump(
          s * (1.7 + i * .45),
          .145,
          3.85 - i * (s > 0 ? .46 : .22) + noise(.17),
          .35,
          .055,
          .27,
          _stone,
        );
      }
      for (int i = 0; i < 12; i++) {
        final z = -3.1 + i * 1.04;
        box(8.58 * s, .59, z, .11, .94, .11, _cedar);
        box(8.58 * s, 1.09, z, .14, .08, .14, _dark);
        if (i < 11) {
          for (final y in [.49, .94]) {
            box(s * 8.58, y, z + .52, .085, .104, 1.06, _cedar);
          }
          for (int j = 1; j <= 3; j++) {
            box(8.58 * s, .7, z + j * .26, .05, .51, .053, 0xe3ac64);
          }
        }
      }
    }
  }

  void torii() {
    const z = 6.24;
    for (final s in [-1.0, 1.0]) {
      final x = s * 1.62;
      box(x, .27, z, .63, .26, .64, _stone, Ink.stone);
      post(x, z, .36, 3.79, .155, 0xcb321e);
      post(x, z, .34, .87, .18, _ridge);
      post(x, z, .84, .88, .184, _gold);
      post(x, z, 3.43, 3.59, .23, _dark);
    }
    box(0, 2.99, z, 4.28, .198, .18, _red);
    box(0, 3.59, z, 4.77, .22, .31, _red);
    for (int i = -10; i < 10; i++) {
      final a = i * .261;
      double y(double x) => 3.81 + .235 * math.pow(x / 2.61, 4);
      final p = V(a, y(a), z), q = V(a + .261, y(a + .261), z);
      rod(p, q, .169, _ink, sides: 8);
    }
    box(0, 3.32, z + .126, .54, .71, .081, _gold);
    box(0, 3.32, z + .179, .462, .635, .04, _ink);
    for (int i = -1; i <= 1; i++) {
      box(0, 3.32 + i * .169, z + .21, .115, .084, .012, _gold);
    }
    for (int i = -6; i <= 6; i++) {
      final x = i * .215, y = 2.69 + .17 * _sq(i / 6);
      rod(
        V(x, y, z),
        V(x + .215, 2.69 + .17 * _sq((i + 1) / 6), z),
        .026,
        _gold,
        sides: 5,
      );
      if (i.isEven) box(x, y - .1, z, .089, .18, .04, _paper);
    }
  }

  void furniture() {
    for (final s in [-1.0, 1.0]) {
      for (final z in [4.45, 7.82]) {
        final x = s * (z < 5 ? 2.82 : 2.24);
        anchored(x, .12, z, () {
          box(x, .24, z, .56, .24, .56, _stone, Ink.stone);
          post(x, z, .3, .98, .114, 0x988d7a);
          box(x, 1, z, .57, .116, .57, _stone);
          box(x, 1.23, z, .37, .38, .37, _paper, Ink.paper);
          for (final i in [-.19, .19]) {
            for (final j in [-.19, .19]) {
              box(x + i, 1.22, z + j, .072, .4, .072, _stone);
            }
          }
          rod(V(x, 1.41, z), V(x, 1.64, z), .5, 0x626857, tip: .112, sides: 6);
          lump(x, 1.7, z, .135, .162, .135, _stone);
        });
      }
    }
    anchored(6.89, .13, -3.11, () {
      box(6.95, .36, -3, 2.84, .44, 3.44, _cedar, Ink.cedar);
      box(6.95, 1.34, -3, 2.49, 1.55, 3.05, _ivory, Ink.plaster);
      for (final s in [-1.0, 1.0]) {
        shoji(6.95 + s * .58, 1.46, -1.435, 1.06, 1.02);
        shoji(6.95 + s * 1.27, 1.46, -3, 2.63, .95, side: true);
        for (final z in [-4.52, -1.47]) {
          box(6.95 + s * 1.25, 1.27, z, .135, 1.85, .135, _cedar);
        }
      }
      box(6.95, .88, -1.3, 2.89, .14, .55, _dark);
      roof(6.95, -3.15, 3.76, 2.06, 1.87, 2.21, .94);
    });
    anchored(-6.68, .13, 1.01, () {
      for (final x in [-7.79, -5.55]) {
        for (final z in [.31, 1.78]) {
          box(x, 1.38, z, .147, 2.52, .147, _cedar);
        }
      }
      box(-6.66, .58, 1.03, 1.95, .79, 1.26, _stone, Ink.stone);
      plane(-6.66, .984, 1.03, 1.68, 1.05, 0x62b5ac);
      for (final x in [-7.05, -6.77, -6.49, -6.21]) {
        box(x, 1.03, 1.02, .078, .066, 1.59, _gold);
      }
      roof(-6.68, 1, 3.38, 1.46, 1.28, 2.54, .79);
    });
    for (final s in [-1.0, 1.0]) {
      final x = s * 5.92, z = s < 0 ? 4.91 : 1.1;
      anchored(x, .13, z, () {
        for (final i in [-1.0, 1.0]) {
          box(x + i, 1.01, z, .13, 1.89, .13, _cedar);
        }
        box(x, 1.28, z, 2.39, 1.04, .121, _dark, Ink.cedar);
        roof(x, z, 2.78, .46, .46, 1.92, .31);
        for (int i = 0; i < 9; i++) {
          for (int j = 0; j < 3; j++) {
            box(
              x + (i - 4) * .211,
              1.27 + (j - 1) * .29 + noise(.04),
              z + .09,
              .18,
              .21,
              .047,
              rng.nextBool() ? _ivory : _gold,
              Ink.paper,
            );
          }
        }
      });
    }
    box(6.29, .62, 6.51, 1.79, .14, .61, _cedar, Ink.cedar);
    for (final x in [5.65, 6.96]) {
      box(x, .31, 6.51, .165, .54, .48, _dark);
    }
    box(2.95, .88, 7.62, .62, 1.46, .4, 0x837964, Ink.stone);
    box(2.95, .24, 7.62, .95, .2, .68, _stone);
    for (int i = 0; i < 5; i++) {
      box(2.95, 1.39 - .19 * i, 7.831, .135, .09, .02, _gold);
    }
    anchored(4, .12, -7.6, () {
      box(4, .89, -7.6, 1.25, 1.4, .82, _red, Ink.cedar);
      shoji(4, 1, -7.13, .81, .79);
      roof(4, -7.6, 1.73, .74, .69, 1.62, .6);
    });
  }
}

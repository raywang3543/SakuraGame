part of 'model.dart';

void _street(Workshop b) {
  b.box(0, -.94, 0, 13.89, .37, 13.89, 0x5c554b);
  b.box(0, -.51, 0, 14, .78, 14, 0xbcaa8a, Ink.stone);
  b.box(0, -.06, 0, 14, .12, 14, 0x565455, Ink.gravel);
  b.box(-1.75, .08, -1.75, 10.5, .16, 10.5, 0xddd2bc, Ink.stone);
  for (final a in [0.0, quarter]) {
    b.at(0, 0, 0, a, () {
      for (int j = 0; j < 8; j++) {
        b.box(1.58, .012, 3.79 + .413 * j, 1.03, .023, .226, 0xece5cf);
      }
      for (int j = -2; j <= 2; j++) {
        b.box(3.25 * j, .012, 5.34, 1.44, .024, .061, 0xe7d8b1);
      }
    });
  }
  for (int i = 0; i < 17; i++) {
    b.box(-6.68 + .61 * i, .159, 3.46, .593, .085, .14, 0xc6bca4);
    b.box(3.46, .159, -6.68 + .61 * i, .14, .085, .593, 0xc6bca4);
  }
  b.at(-2.95, 0, 4.78, .02, () {
    b.box(0, .39, 0, 3.3, .47, 1.43, 0xf6ecd7);
    b.box(0, .225, 0, 3.43, .11, 1.49, 0x89877b);
    b.box(-.14, .921, 0, 1.99, .694, 1.27, 0x40545a);
    b.box(-.14, 1.28, 0, 2.08, .129, 1.36, 0xf7eddf);
    for (final s in sides) {
      for (final x in [-1.12, -.12, .84]) {
        b.box(x, .93, .65 * s, .081, .67, .083, 0xf6ecd7);
      }
      b.box(0, .714, .651 * s, 2.03, .056, .043, 0xf6ecd7);
      for (final k in sides) {
        b.rod(
          V(1.08 * k, .267, .611 * s),
          V(1.08 * k, .267, .765 * s),
          .276,
          0x343335,
          sides: 14,
        );
        b.rod(
          V(1.08 * k, .267, .766 * s),
          V(1.08 * k, .267, .778 * s),
          .147,
          0xbeb9a3,
        );
        b.box(
          1.65 * k,
          .45,
          .51 * s,
          .06,
          .134,
          .286,
          k < 0 ? 0xc84625 : 0xffde88,
        );
      }
    }
  }, pin: true);
  b.at(-4.62, .16, 1.56, 0, () {
    b.box(0, .91, 0, 1.01, 1.82, .65, 0xc44129);
    b.panel(0, 1.23, .329, .87, .96, 0xffdda4);
    for (int j = 0; j < 3; j++) {
      b.box(0, .852 + .282 * j, .347, .87, .046, .07, 0x8d3729);
      for (int i = 0; i < 5; i++) {
        b.post(
          i * .163 - .326,
          .883 + j * .282,
          .358,
          .056,
          .181,
          i.isEven ? _green : 0xc95d26,
          n: 6,
        );
      }
    }
    b.panel(0, .296, .329, .57, .157, 0x3f312c);
  }, pin: true);
  b.at(.88, .16, 2.12, -.62, () {
    for (final s in sides) {
      b.wheel(.49 * s, .327, 0, .32, .026, 0x3f3830);
    }
    b.path(
      [
        V(-.49, .33, 0),
        V(-.21, .76, 0),
        V(0, .32, 0),
        V(.372, .737, 0),
        V(.49, .33, 0),
      ],
      .023,
      _green,
    );
    b.beam(V(-.49, .33, 0), V(0, .32, 0), .023, _green);
    b.box(-.21, .78, 0, .24, .064, .1, 0x5a3b2a);
  }, pin: true);
  for (final (x, z, h) in const [(-6.05, 2.68, 6.9), (2.58, 2.58, 3.7)]) {
    b.post(x, .16, z, .145, h, h > 5 ? 0xb6aa91 : _green, top: .085);
    b.post(x, .16, z, .184, .48, _green);
    if (h > 5) {
      for (int i = 0; i < 2; i++) {
        b.box(x, h - .56 * i, z, 1.58, .109, .135, _wood);
        for (final s in sides) {
          b.post(x + s * .56, h - .56 * i, z, .079, .26, 0xedd5a7);
        }
      }
      for (int j = 0; j < 6; j++) {
        b.post(x, .6 + j * .22, z, .158, .113, j.isEven ? 0x282731 : 0xedb037);
      }
    } else {
      b.ball(x, h, z, .227, .32, .227, 0xffdf8c);
      b.post(x, h + .26, z, .34, .23, _green, top: 0);
    }
  }
  final rand = Random(116);
  for (int j = 0; j < 362; j++) {
    final x = rand.nextDouble() * 13.4 - 6.7,
        z = rand.nextDouble() * 13.4 - 6.7;
    if (x < 1.32 && z < 1.32) continue;
    b.plane(x, x < 3.5 && z < 3.5 ? .178 : .025, z, .075, .124, _leaf[j % 5]);
  }
}

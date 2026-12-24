part of 'model.dart';

extension _Shops on _Station {
  void shops() {
    void wing(double w, double d) {
      masonry(w, d, 0, 2.95);
      masonry(w, d, 2.95, 2.5, brick: true);
      box(0, .14, 0, w + .16, .28, d + .16, _shadow);
      box(0, 2.95, 0, w + .2, .16, d + .2, _ivory);
      box(0, 5.45, 0, w + .28, .18, d + .28, _ivory);
    }

    place(-5.6, 0, -2, 0, () => wing(3.5, 10.7));
    place(-.25, 0, -5.6, 0, () => wing(7.2, 3.5));

    for (final (x, z, normal) in const [
      (-5.6, 3.35, 0.0),
      (3.35, -5.6, _quarter),
    ]) {
      place(x, 0, z, normal, () {
        for (final s in _both) {
          place(.78 * s, 0, 0, 0, () => doorway(1.42, door: false));
          window(s * .8, 4.19, .84, 1.42, shutters: true, flowers: true);
          beam(V(s * 1.95, 5.51, .2), V(0, 7.46, .2), .081, _ivory);
          post(s * 1.82, 0, .06, .045, .045, 5.45, _copper);
        }
        awning(0, 3.16, .9, .5);
        tri(
          V(-1.84, 5.47, .035),
          V(1.84, 5.47, .035),
          V(0, 7.42, .035),
          _brick,
        );
        rod(V(0, 6.31, .04), V(0, 6.31, .116), .36, _ivory, sides: 16);
        rod(V(0, 6.31, .119), V(0, 6.31, .142), .268, _amber, sides: 16);
        box(0, 6.31, .157, .53, .055, .03, _ivory);
        box(0, 6.31, .157, .055, .53, .03, _ivory);
      });
    }
    for (final (x, z, angle) in const [
      (-3.85, 1.76, _quarter),
      (1.76, -3.85, 0.0),
    ]) {
      place(x, 0, z, angle, () {
        for (final s in _both) {
          place(
            .72 * s,
            0,
            0,
            0,
            () => doorway(s > 0 ? 1.32 : 1.46, door: s > 0),
          );
          window(
            .73 * s,
            4.19,
            .84,
            1.4,
            shutters: true,
            flowers: true,
            balcony: true,
          );
        }
        if (angle == 0) {
          awning(-.72, 1.56, .94, .52);
          box(.72, 2.66, .59, 1.54, .065, 1.06, 0x9cb8ab);
          for (int i = -2; i <= 2; i++) {
            box(.72 + i * .376, 2.705, .59, .036, .05, 1.07, _green);
            if (i.abs() == 2) {
              beam(
                V(.72 + i * .376, 2.66, 1.09),
                V(.72 + i * .376, 3.03, .05),
                .026,
                _iron,
              );
            }
          }
          box(.72, 2.66, 1.12, 1.58, .122, .07, _green);
        } else {
          awning(0, 3, 1.02, .54);
        }
      });
    }
    for (final (x, z, a) in const [
      (-7.35, -2.0, -_quarter),
      (-2.0, -7.35, math.pi),
    ]) {
      place(x, 0, z, a, () {
        for (final dx in [-3.6, -1.2, 1.2, 3.6]) {
          window(dx, 1.52, .88, 1.5);
          window(
            dx,
            4.19,
            .84,
            1.36,
            arched: false,
            shutters: true,
            flowers: true,
          );
        }
      });
    }
    roofs();
  }

  void awning(double x, double width, double reach, double drop) {
    place(x, 2.74, .06, 0, () {
      final count = 2 * (width * 2.2).round() + 1;
      for (int i = 0; i < count; i++) {
        final stripe = width / count,
            l = -width / 2 + i * stripe,
            r = l + stripe;
        final color = i.isEven ? _red : _cream;
        quad(
          V(l, -drop, reach),
          V(r, -drop, reach),
          V(r, 0, 0),
          V(l, 0, 0),
          color,
        );
        panel((l + r) / 2, -drop - .075, reach, stripe, .15, color);
        tri(
          V(l, -drop - .15, reach),
          V((l + r) / 2, -drop - .21, reach),
          V(r, -drop - .15, reach),
          color,
        );
      }
      for (final s in _both) {
        final x = s * width * .48;
        beam(V(x, -drop - .23, 0), V(x, -drop, reach), .027, _green);
      }
    });
  }

  void roofs() {
    // Four mitred tile runs share the diagonal at the L-shaped roof corner.
    const eave = 5.49,
        ridge = 7.42,
        outer = -7.55,
        inner = -3.65,
        axis = -5.6,
        end = 3.55;
    final a = V(outer, eave, outer),
        b = V(axis, ridge, axis),
        c = V(inner, eave, inner);
    final d = V(axis, ridge, end), e = V(end, ridge, axis);
    quad(a, V(outer, eave, end), d, b, 0xe56a3c, Ink.tile);
    quad(b, d, V(inner, eave, end), c, 0xe56a3c, Ink.tile);
    quad(a, b, e, V(end, eave, outer), 0xe56a3c, Ink.tile);
    quad(b, c, V(end, eave, inner), e, 0xe56a3c, Ink.tile);
    for (final p in [a, d, e]) {
      beam(b, p, .105, _ridge);
    }
    for (final p in [b, d, e]) {
      post(p.x, 7.41, p.z, .042, .02, .44, _gold);
      lump(p.x, 7.87, p.z, .075, .085, .075, _gold);
    }
    for (final (x, z, angle) in const [
      (-4.35, 1.75, _quarter),
      (1.75, -4.35, 0.0),
      (-6.85, .55, -_quarter),
      (.55, -6.85, math.pi),
    ]) {
      place(x, 6.01, z, angle, () {
        box(0, .27, -.25, .88, .82, .64, _stone);
        window(0, .29, .59, .69, arched: false);
        for (final s in _both) {
          quad(
            V(0, 1, .18),
            V(s * .6, .53, .18),
            V(s * .6, .53, -.86),
            V(0, 1, -.86),
            _ridge,
          );
          beam(V(0, 1, .18), V(s * .6, .53, .18), .052, _brick);
        }
        tri(V(-.51, .53, .065), V(.51, .53, .065), V(0, 1, .065), _stone);
      });
    }
    for (final (x, z, a) in const [
      (-6.35, 2.05, 0.0),
      (2.05, -6.35, _quarter),
    ]) {
      place(x, 6.45, z, a, () {
        box(0, .71, 0, .74, 1.45, .54, _brick);
        box(0, 1.42, 0, .84, .15, .64, _stone);
        for (final s in _both) {
          post(s * .18, 1.49, 0, .11, .098, .34, _ridge);
        }
      });
    }
  }
}

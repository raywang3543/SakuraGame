import 'dart:math';

import 'geometry.dart';
export 'geometry.dart';

const tau = pi * 2, quarter = pi / 2;
const sides = [-1.0, 1.0];
typedef Site = (double, double, double);

/// All modeling and cutting parameters use the same source coordinate system.
/// Apply only a uniform scale and translation at the puzzle boundary.
abstract class Diorama implements PuzzleModel {
  const Diorama();
  double get scale;
  double get midY;
  List<Site> get sites;
  double get heightWeight => 1;
  double get ripple => .34;
  void build(Workshop b);

  @override
  List<Face> generate() {
    final b = Workshop(scale, midY);
    build(b);
    return b.faces;
  }

  @override
  Field get field {
    final cells = sites,
        k = scale,
        base = midY,
        weight = heightWeight,
        amplitude = ripple;
    // Warp distances, never mesh positions. Adjacent fragments still share
    // their exact vertices, including across the procedural texture seams.
    return (p) {
      final u =
          p.x +
          amplitude *
              (sin(p.z * 1.24 + .82 * p.y) + .4 * sin(2.73 * p.z - p.x));
      final v =
          p.z +
          amplitude *
              (cos(1.21 * p.x - .49 * p.y) + .47 * sin(p.y + 2.33 * p.x));
      final h =
          p.y -
          2 +
          amplitude * (sin(1.45 * p.x + p.z) + .35 * cos(2.65 * p.z - p.y));
      return List.generate(cells.length, (i) {
        final (x, y, z) = cells[i];
        final a = u - x * k, b = (h - (y - base) * k) * weight, c = v - z * k;
        return a * a + b * b + c * c;
      }, growable: false);
    };
  }
}

V radial(double radius, double y, double angle) =>
    V(radius * sin(angle), y, radius * cos(angle));

/// Local +Z is a facade's outward direction. Nested placements inherit the
/// parent transform. Pin only small, indivisible details to their support.
class Workshop extends Builder3D {
  Workshop(double scale, double midY)
    : _origin = V(0, 2 - midY * scale, 0),
      _scale = scale;
  V _origin;
  double _scale, _cos = 1, _sin = 0;
  V _world(V p) =>
      _origin +
      V(p.x * _cos + p.z * _sin, p.y, p.z * _cos - p.x * _sin) * _scale;

  void at(
    double x,
    double y,
    double z,
    double yaw,
    void Function() draw, {
    bool pin = false,
    double size = 1,
  }) {
    final origin = _origin, c = _cos, s = _sin, scale = _scale, anchor = foot;
    _origin = _world(V(x, y, z));
    _cos = c * cos(yaw) - s * sin(yaw);
    _sin = s * cos(yaw) + c * sin(yaw);
    _scale *= size;
    if (pin) foot = _origin;
    draw();
    _origin = origin;
    _cos = c;
    _sin = s;
    _scale = scale;
    foot = anchor;
  }

  @override
  void tri(V a, V b, V c, int color) =>
      super.tri(_world(a), _world(b), _world(c), color);
  @override
  void quad(
    V a,
    V b,
    V c,
    V d,
    int color, [
    Ink ink = Ink.solid,
    double u0 = 0,
    double v0 = 0,
    double u1 = 1,
    double v1 = 1,
  ]) => super.quad(
    _world(a),
    _world(b),
    _world(c),
    _world(d),
    color,
    ink,
    u0,
    v0,
    u1,
    v1,
  );

  void panel(
    double x,
    double y,
    double z,
    double w,
    double h,
    int color, [
    Ink ink = Ink.solid,
  ]) {
    quad(
      V(x - w / 2, y - h / 2, z),
      V(x + w / 2, y - h / 2, z),
      V(x + w / 2, y + h / 2, z),
      V(x - w / 2, y + h / 2, z),
      color,
      ink,
    );
  }

  void beam(V a, V b, double r, int color, {double? end, int n = 5}) {
    if (a.distanceToSquared(b) > 1e-12) rod(a, b, r, color, tip: end, sides: n);
  }

  void path(List<V> line, double r, int color, {int n = 5}) {
    for (int i = 1; i < line.length; i++) {
      beam(line[i - 1], line[i], r, color, n: n);
    }
  }

  /// A surface of revolution with elliptical sections. A zero radius closes
  /// a pole with a triangle fan instead of a ring of degenerate quads.
  void lathe(
    double x,
    double y,
    double z,
    List<(double, double)> profile,
    int color, {
    int n = 20,
    double aspect = 1,
    double start = 0,
    double sweep = tau,
  }) {
    V p(int j, int k) {
      final (r, h) = profile[j];
      final angle = start + sweep * k / n;
      return V(x + r * sin(angle), y + h, z + aspect * r * cos(angle));
    }

    for (int i = 0; i < n; i++) {
      for (int j = 1; j < profile.length; j++) {
        final a = p(j - 1, i),
            b = p(j - 1, i + 1),
            c = p(j, i + 1),
            d = p(j, i);
        if (profile[j - 1].$1 == 0) {
          tri(a, c, d, color);
        } else if (profile[j].$1 == 0) {
          tri(a, b, c, color);
        } else {
          quad(a, b, c, d, color);
        }
      }
    }
  }

  void post(
    double x,
    double y,
    double z,
    double r,
    double h,
    int color, {
    double? top,
    int n = 12,
    double aspect = 1,
    double angle = 0,
  }) {
    final t = top ?? r;
    lathe(
      x,
      y,
      z,
      [(0.0, 0.0), (r, 0.0), (t, h), if (t > 0) (0.0, h)],
      color,
      n: n,
      aspect: aspect,
      start: angle,
    );
  }

  void ball(
    double x,
    double y,
    double z,
    double rx,
    double ry,
    double rz,
    int color, {
    int n = 10,
  }) {
    final rows = max(3, n ~/ 2);
    lathe(
      x,
      y,
      z,
      [
        (0.0, -ry),
        for (int j = 1; j < rows; j++)
          (rx * sin(pi * j / rows), -ry * cos(pi * j / rows)),
        (0.0, ry),
      ],
      color,
      n: n,
      aspect: rz / rx,
    );
  }

  void wheel(
    double x,
    double y,
    double z,
    double r,
    double tube,
    int color, {
    int n = 20,
    double sweep = tau,
  }) {
    V point(int i, int j) {
      final a = sweep * i / n, b = j * tau / 6, rad = r + tube * cos(b);
      return V(x + cos(a) * rad, y + sin(a) * rad, z + tube * sin(b));
    }

    for (int i = 0; i < n; i++) {
      for (int j = 0; j < 6; j++) {
        quad(
          point(i, j),
          point(i + 1, j),
          point(i + 1, j + 1),
          point(i, j + 1),
          color,
        );
      }
    }
  }

  void disc(double x, double y, double z, double r, int color, {int n = 20}) {
    V p(int j) => V(x + cos(tau * j / n) * r, y + sin(tau * j / n) * r, z);
    for (int i = 0; i < n; i++) {
      tri(V(x, y, z), p(i), p(i + 1), color);
    }
  }

  void star(
    double x,
    double y,
    double z,
    double r,
    int color, {
    int points = 5,
  }) {
    V p(int i) {
      final a = pi * i / points, d = i.isEven ? r : r * .43;
      return V(x - sin(a) * d, y + cos(a) * d, z);
    }

    for (int i = 0; i < 2 * points; i++) {
      tri(V(x, y, z + r * .24), p(i), p(i + 1), color);
    }
  }

  void window(
    double x,
    double y,
    double z,
    double w,
    double h,
    int frame,
    int glass, {
    bool cross = true,
  }) {
    final t = min(w, h) * .09;
    box(x, y, z, w, h, t, frame);
    panel(x, y, z + t * .56, w - 2 * t, h - 2 * t, glass);
    if (cross) {
      box(x, y, z + t * .62, t * .62, h, .55 * t, frame);
      box(x, y + h * .075, z + t * .62, w, .62 * t, .55 * t, frame);
    }
    box(x, y - h / 2, z, w + t * 1.8, t, t * 2.7, frame);
  }

  /// Pointed window or portal in the local XY plane.
  void lancet(
    double x,
    double y,
    double z,
    double w,
    double h,
    int trim,
    int glass, {
    int bars = 1,
  }) {
    final r = w * .5, body = h - w * .77, t = w * .078;
    V edge(double s, int i, double a) {
      final f = i / 6;
      return V(
        x + s * (r + a) * (1 - f * f),
        y + body + f * (h - body + a),
        z + a * .17,
      );
    }

    panel(x, y + body / 2, z, w, body, glass);
    for (final s in sides) {
      box(x + s * (r + t / 2), y + body / 2, z, t, body, t * 1.4, trim);
      for (int j = 0; j < 6; j++) {
        final a = edge(s, j, 0), b = edge(s, j + 1, 0);
        tri(V(x, y + body, z), s > 0 ? a : b, s > 0 ? b : a, glass);
        quad(a, b, edge(s, j + 1, t), edge(s, j, t), trim);
      }
    }
    for (int i = 1; i <= bars; i++) {
      final u = i / (bars + 1) - .5;
      final l = body + (h - body) * sqrt(1 - 2 * u.abs());
      box(x + w * u, y + l * .5, z + t * .2, t * .54, l, t * .71, trim);
    }
    if (bars > 0) box(x, y + body * .8, z + t * .18, w, t * .5, t * .73, trim);
    box(x, y, z, w + t * 3, t, t * 2.6, trim);
  }

  void gable(
    double w,
    double d,
    double y,
    double rise,
    int wall,
    int roof, {
    double over = .12,
    double hip = 0,
    int? trim,
    Ink ink = Ink.tile,
  }) {
    final r = w / 2 + over, f = d / 2 + over;
    final a = V(0, y + rise, -f + hip), b = V(0, y + rise, f - hip);
    for (final s in sides) {
      final l = V(s * r, y, -f), h = V(s * r, y, f);
      if (s < 0) {
        quad(l, h, b, a, roof, ink);
      } else {
        quad(a, b, h, l, roof, ink);
      }
      final top = s > 0 ? b : a;
      if (hip > 0) {
        tri(V(-r * s, y, s * f), V(r * s, y, s * f), top, roof);
      } else {
        tri(
          V(-w * s / 2, y, s * d / 2),
          V(w * s / 2, y, s * d / 2),
          V(0, y + rise, s * d / 2),
          wall,
        );
      }
      for (final k in sides) {
        beam(V(k * r, y, s * f), top, w * .018, trim ?? roof);
      }
      box(s * r, y, 0, w * .035, w * .046, 2 * f, trim ?? roof);
    }
    beam(a, b, w * .024, trim ?? roof);
  }
}

/// Fluted jack-o'-lantern and crooked trees shared by the autumn night scenes.
extension Halloween on Workshop {
  void pumpkin(double x, double y, double z, double r, double yaw) {
    at(
      x,
      y,
      z,
      yaw,
      () {
        for (int j = 0; j < 9; j++) {
          final p = radial(.53, .76, tau * j / 9);
          ball(
            p.x,
            p.y,
            p.z,
            .49,
            .77,
            .49,
            j.isEven ? 0xe55a13 : 0xb84010,
            n: 7,
          );
        }
        beam(V(0, 1.25, 0), V(.17, 1.85, -.09), .18, 0x604130, end: .086);
        for (final s in sides) {
          tri(
            V(.18 * s, .86, 1.02),
            V(.62 * s, .85, .89),
            V(.41 * s, 1.23, .98),
            0xffed77,
          );
        }
        for (int i = -3; i <= 3; i++) {
          final k = i * .18, t = .42 + .62 * k * k;
          tri(
            V(k - .13, t + .12, 1 - k * k * .35),
            V(k + .13, t + .12, 1 - k * k * .35),
            V(k, t - .074, 1.05 - k * k * .35),
            0xffd151,
          );
        }
      },
      pin: true,
      size: r,
    );
  }

  void crookedTree(
    double x,
    double y,
    double z,
    double scale,
    int seed, {
    bool leaves = false,
  }) {
    final rng = Random(seed);
    at(
      x,
      y,
      z,
      seed * .73,
      () {
        void fork(V p, V dir, int level) {
          final q = p + dir, r = .019 * level * level;
          beam(p, q, r, 0x382831, end: r * .56, n: 6);
          if (level == 1) {
            if (leaves) {
              for (int j = 0; j < 4; j++) {
                final t =
                    q +
                    V(
                      rng.nextDouble() - .5,
                      rng.nextDouble() * .5,
                      rng.nextDouble() - .5,
                    );
                lump(
                  t.x,
                  t.y,
                  t.z,
                  .31,
                  .26,
                  .33,
                  [0xb64418, 0x81321a, 0xe67720, 0x933224][j],
                  n: 4,
                );
              }
            }
            return;
          }
          for (int i = 0; i < (level >= 3 ? 3 : 2); i++) {
            final v = radial(
              .64 + rng.nextDouble() * .48,
              .52 + rng.nextDouble(),
              i * 2.1 + rng.nextDouble() * 2.6,
            );
            fork(q, dir * .28 + v * (level * .21), level - 1);
          }
        }

        fork(V.zero(), V(.21, 1.82, 0), 4);
      },
      size: scale,
      pin: true,
    );
  }
}

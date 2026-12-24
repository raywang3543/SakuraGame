import 'dart:math' as math;

import 'package:vector_math/vector_math.dart' show Vector3;

typedef V = Vector3;
typedef Field = List<double> Function(V point);
typedef ViewAngle = ({String label, double yaw, double pitch, double span});

/// A model supplies surfaces in rest space. The interaction code knows only
/// the resulting cells, not the model's architecture or its cutting field.
abstract interface class PuzzleModel {
  String get name;
  List<ViewAngle> get cameras;
  List<Face> generate();
  Field get field;
}

class Vertex {
  final V p;
  final double u, v;
  Vertex(this.p, this.u, this.v);
  Vertex mix(Vertex b, double t) =>
      Vertex(p + (b.p - p) * t, u + (b.u - u) * t, v + (b.v - v) * t);
}

class Face {
  final Vertex a, b, c;
  final int color;
  final V? foot;
  const Face(this.a, this.b, this.c, this.color, this.foot);
  V get normal => (b.p - a.p).cross(c.p - a.p)..normalize();
}

/// Atlas slots. Texture coordinates are interpolated on a cut, so the two
/// neighboring pieces always sample the same grain at a shared edge.
enum Ink { solid, cedar, stone, moss, tile, gravel, plaster, bark, paper }

class Builder3D {
  final faces = <Face>[];
  V? foot;
  void anchored(double x, double y, double z, void Function() build) {
    final previous = foot;
    foot = V(x, y, z);
    build();
    foot = previous;
  }

  void tri(V a, V b, V c, int color) {
    faces.add(
      Face(
        Vertex(a, .1, .1),
        Vertex(b, .1, .1),
        Vertex(c, .1, .1),
        color,
        foot,
      ),
    );
  }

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
  ]) {
    Vertex at(V p, double u, double v) => Vertex(
      p,
      (ink.index % 3 + .008 + u * .984) / 3,
      (ink.index ~/ 3 + .008 + v * .984) / 3,
    );
    final va = at(a, u0, v0),
        vb = at(b, u1, v0),
        vc = at(c, u1, v1),
        vd = at(d, u0, v1);
    faces.add(Face(va, vb, vc, color, foot));
    faces.add(Face(va, vc, vd, color, foot));
  }

  void plane(
    double x,
    double y,
    double z,
    double w,
    double d,
    int color, [
    Ink ink = Ink.solid,
  ]) {
    quad(
      V(x - w / 2, y, z - d / 2),
      V(x - w / 2, y, z + d / 2),
      V(x + w / 2, y, z + d / 2),
      V(x + w / 2, y, z - d / 2),
      color,
      ink,
    );
  }

  void box(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
    int color, [
    Ink ink = Ink.solid,
  ]) {
    final l = x - w / 2,
        r = x + w / 2,
        bt = y - h / 2,
        t = y + h / 2,
        f = z + d / 2,
        b = z - d / 2;
    final a = V(l, bt, f),
        c = V(r, bt, f),
        e = V(r, t, f),
        g = V(l, t, f),
        i = V(l, bt, b),
        j = V(r, bt, b),
        k = V(r, t, b),
        m = V(l, t, b);
    quad(a, c, e, g, color, ink);
    quad(j, i, m, k, color, ink);
    quad(i, a, g, m, color, ink);
    quad(c, j, k, e, color, ink);
    quad(g, e, k, m, color, ink);
    quad(i, j, c, a, color, ink);
  }

  void rod(
    V a,
    V b,
    double rad,
    int color, {
    double? tip,
    int sides = 8,
    Ink ink = Ink.solid,
  }) {
    final axis = (b - a).normalized();
    final right = axis
            .cross(axis.y.abs() > .96 ? V(1, 0, 0) : V(0, 1, 0))
            .normalized(),
        up = axis.cross(right);
    V dir(int i) =>
        right * math.cos(2 * math.pi * i / sides) +
        up * math.sin(2 * math.pi * i / sides);
    var r = dir(0);
    for (int i = 1; i <= sides; i++) {
      final s = dir(i),
          p = a + r * rad,
          q = a + s * rad,
          u = b + r * (tip ?? rad),
          v = b + s * (tip ?? rad);
      quad(p, q, v, u, color, ink);
      tri(b, u, v, color);
      tri(a, q, p, color);
      r = s;
    }
  }

  void lump(
    double x,
    double y,
    double z,
    double w,
    double h,
    double d,
    int color, {
    int n = 7,
  }) {
    final a = V(x, y + h, z), b = V(x, y - h, z);
    V ring(int i, double t) {
      final u = (i + t * .7) * 2 * math.pi / n;
      final r = .82 + .11 * math.cos(i * 3.6 + x * 2 + z);
      return V(x + w * math.cos(u) * r, y + h * t, z + d * math.sin(u) * r);
    }

    var c = ring(0, .37), e = ring(0, -.38);
    for (int i = 1; i <= n; i++) {
      final f = ring(i % n, .37), g = ring(i % n, -.38);
      tri(a, f, c, color);
      tri(c, f, g, color);
      tri(c, g, e, color);
      tri(b, e, g, color);
      c = f;
      e = g;
    }
  }
}

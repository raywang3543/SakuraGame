import 'dart:math' as math;

import 'geometry.dart';

class Boundary {
  final int a, b;
  final V point;
  const Boundary(this.a, this.b, this.point);
}

class Part {
  final int id;
  final List<Face> faces = [];
  Part(this.id);
  final low = V.all(double.infinity), high = V.all(double.negativeInfinity);
  late final V center = (low + high) * .5;
  void add(Face f) {
    faces.add(f);
    for (final v in [f.a, f.b, f.c]) {
      V.min(low, v.p, low);
      V.max(high, v.p, high);
    }
  }
}

class Pieces {
  final List<Part> parts;
  final List<Boundary> links;
  Pieces(this.parts, this.links);
}

class _Sample {
  final Vertex vertex;
  final List<double> scores;
  _Sample(this.vertex, this.scores);
  late final int winner = _closest(scores);
  _Sample mix(_Sample b, double t) => _Sample(
    vertex.mix(b.vertex, t),
    List.generate(
      scores.length,
      (i) => scores[i] + (b.scores[i] - scores[i]) * t,
      growable: false,
    ),
  );
}

int _closest(List<double> d) {
  int k = 0;
  for (int i = 1; i < d.length; i++) {
    if (d[i] < d[k]) k = i;
  }
  return k;
}

class _Border {
  final V sum = V.zero();
  double length = 0;
  final List<V> points = [];
  void add(V a, V b) {
    final d = a.distanceTo(b);
    if (d < 1e-6) return;
    final middle = (a + b) * .5;
    length += d;
    sum.addScaled(middle, d);
    points.add(middle);
  }

  V get anchor {
    final mean = sum / length;
    return points.reduce(
      (a, b) => a.distanceToSquared(mean) < b.distanceToSquared(mean) ? a : b,
    );
  }
}

/// Clip each source triangle in its own plane. Even a cell that owns none of
/// the corners can cross a face. Cull it only if a single rival dominates
/// at all three corners. Never bridge the two lips of a surface cut.
class SurfaceCutter {
  final Field field;
  final List<Part> parts;
  final _borders = <(int, int), _Border>{};
  SurfaceCutter(this.field)
    : parts = List.generate(field(V.zero()).length, Part.new);

  Pieces run(List<Face> faces) {
    for (final f in faces) {
      if (f.foot != null) {
        parts[_closest(field(f.foot!))].add(f);
      } else {
        _split(f.a, f.b, f.c, f.color);
      }
    }
    if (parts.any((p) => p.faces.isEmpty)) throw StateError('切割产生了空碎片');
    return Pieces(parts, [
      for (final e in _borders.entries)
        if (e.value.length > 1e-5) Boundary(e.key.$1, e.key.$2, e.value.anchor),
    ]);
  }

  void _split(Vertex a, Vertex b, Vertex c, int color) {
    final ab = a.p.distanceToSquared(b.p),
        bc = b.p.distanceToSquared(c.p),
        ca = c.p.distanceToSquared(a.p);
    if (math.max(ab, math.max(bc, ca)) > 1.06) {
      if (bc > ab && bc >= ca) {
        (a, b, c) = (b, c, a);
      } else if (ca > ab && ca > bc) {
        (a, b, c) = (c, a, b);
      }
      final m = a.mix(b, .5);
      _split(a, m, c, color);
      _split(m, b, c, color);
      return;
    }
    final x = _Sample(a, field(a.p)),
        y = _Sample(b, field(b.p)),
        z = _Sample(c, field(c.p));
    if (x.winner == y.winner && y.winner == z.winner) {
      parts[x.winner].add(Face(a, b, c, color, null));
      return;
    }
    final options = <int>[];
    final owners = [x.winner, y.winner, z.winner];
    for (var i = 0; i < parts.length; i++) {
      if (!owners.any(
        (j) =>
            x.scores[i] > x.scores[j] &&
            y.scores[i] > y.scores[j] &&
            z.scores[i] > z.scores[j],
      )) {
        options.add(i);
      }
    }
    for (final i in options) {
      var poly = [x, y, z];
      for (final j in options) {
        if (i != j) poly = _clip(poly, i, j);
        if (poly.length < 3) break;
      }
      if (poly.length < 3) continue;
      for (int k = 2; k < poly.length; k++) {
        parts[i].add(
          Face(
            poly.first.vertex,
            poly[k - 1].vertex,
            poly[k].vertex,
            color,
            null,
          ),
        );
      }
      for (final j in options) {
        if (i >= j) continue;
        final line = poly
            .where((p) => (p.scores[i] - p.scores[j]).abs() < 1e-7)
            .toList();
        if (line.length != 2) continue;
        final l = line[0].vertex.p, r = line[1].vertex.p;
        (_borders[(i, j)] ??= _Border()).add(l, r);
      }
    }
  }

  List<_Sample> _clip(List<_Sample> poly, int i, int j) {
    final out = <_Sample>[];
    var a = poly.last, d = a.scores[i] - a.scores[j];
    for (final b in poly) {
      final e = b.scores[i] - b.scores[j];
      if (d * e < 0) out.add(a.mix(b, d / (d - e)));
      if (e <= 0) out.add(b);
      a = b;
      d = e;
    }
    return out;
  }
}

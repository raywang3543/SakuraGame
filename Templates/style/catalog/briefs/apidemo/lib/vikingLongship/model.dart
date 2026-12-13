import 'dart:math' as math;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

const tau = 2 * math.pi;
const sides = [-1.0, 1.0];

Vector4 pigment(int hex) {
  double channel(int shift) =>
      math.pow(((hex >> shift) & 255) / 255, 2.2).toDouble();
  return Vector4(channel(16), channel(8), channel(0), 1);
}

// The second UV set identifies a surface within a batch. Its second
// component is reserved for local shading (e.g. the base of a spruce).
enum Finish { paint, planks, rock, canvas, pennant, cascade, lamp, needles }

class Model {
  final data = GeometryBuilder(deduplicate: false);
  final finish = Vector2.zero();

  void use(Finish value, [double shade = 1]) {
    finish.setValues(value.index.toDouble(), shade);
    data.texCoord1(finish);
  }

  Node node(String name, PreprocessedMaterial material) =>
      Node(name: name, mesh: Mesh(data.build(retainCpuData: false), material));

  int point(Vector3 p, double u, double v) =>
      data.texCoord(Vector2(u, v)).addVertex(p);

  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d,
    int color, {
    double u = 0,
    double v = 0,
    double width = 1,
    double height = 1,
  }) {
    data.color(pigment(color)).normal((b - a).cross(d - a).normalized());
    final i = point(a, u, v);
    point(b, u + width, v);
    point(c, u + width, v + height);
    point(d, u, v + height);
    data.addTriangle(i, i + 1, i + 2).addTriangle(i, i + 2, i + 3);
  }

  void box(Vector3 p, double w, double h, double depth, int color) {
    final x = Vector3(w, 0, 0), y = Vector3(0, h, 0), z = Vector3(0, 0, depth);
    final a = p - (x + y + z) * .5;
    final b = a + x + y + z;
    for (final (v, t) in [(x, y), (y, z), (z, x)]) {
      quad(a, a + t, a + t + v, a + v, color);
      quad(b, b - t, b - t - v, b - v, color);
    }
  }

  void rod(
    Vector3 from,
    Vector3 to,
    double radius,
    int color, {
    double? end,
    int count = 8,
  }) {
    final axis = (to - from).normalized();
    final x = axis
        .cross(axis.y.abs() > .94 ? Vector3(1, 0, 0) : Vector3(0, 1, 0))
        .normalized();
    final y = axis.cross(x);
    data.color(pigment(color));
    for (int i = 0; i <= count; i++) {
      final angle = i * tau / count;
      final n = x * math.cos(angle) + y * math.sin(angle);
      data.normal(n);
      final j = point(from + n * radius, 0, i / count);
      point(to + n * (end ?? radius), 1, i / count);
      if (i > 0) data.addTriangle(j - 2, j, j - 1).addTriangle(j, j + 1, j - 1);
    }
  }

  void ball(
    Vector3 p,
    double x,
    double y,
    double z,
    int color, {
    int count = 10,
  }) {
    data.color(pigment(color));
    final rows = count ~/ 2;
    for (int r = 0; r <= rows; r++) {
      final a = math.pi * (r / rows - .5);
      for (int k = 0; k <= count; k++) {
        final b = tau * k / count;
        final n = Vector3(
          math.cos(b) * math.cos(a),
          math.sin(a),
          math.sin(b) * math.cos(a),
        );
        data.normal(n);
        final i = point(
          p + Vector3(n.x * x, n.y * y, n.z * z),
          k / count,
          r / rows,
        );
        if (k > 0 && r > 0) {
          final j = i - count - 1;
          data.addTriangle(j - 1, i - 1, j).addTriangle(i - 1, i, j);
        }
      }
    }
  }

  void rope(Vector3 a, Vector3 b, double sag, double radius, int color) {
    var previous = a;
    for (int i = 1; i <= 12; i++) {
      final t = i / 12;
      final next = a + (b - a) * t - Vector3(0, 4 * sag * t * (1 - t), 0);
      rod(previous, next, radius, color, count: 6);
      previous = next;
    }
  }
}

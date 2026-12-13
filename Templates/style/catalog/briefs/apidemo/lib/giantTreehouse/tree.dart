import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart'
    show Matrix4, Vector2, Vector3, Vector4, Quaternion;

import 'furnishings.dart';

const _x = -.75, _z = -.35;
double _smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _inner(double y) {
  final t = ((y - .68) / 9).clamp(0.0, 1.0);
  return 2.96 - .24 * t + sin(t * pi) * .06;
}

double _bark(double y, double a) {
  final foot = pow((1 - (y + .1) / 2.6).clamp(0.0, 1.0), 2.15) * .92;
  final crown = pow(((y - 8.2) / 2.5).clamp(0.0, 1.0), 1.85) * .52;
  return _inner(y) +
      .56 +
      foot +
      crown +
      sin(6 * a + .35 + .12 * y) * (.09 + .24 * foot) +
      cos(11 * a - .22 * y) * (.045 + .08 * foot) +
      sin(17 * a + .45 * y) * .022;
}

void _grid(
  GeometryBuilder b,
  int columns,
  int rows,
  bool reverse,
  void Function(double, double) emit,
) {
  for (int j = 0; j <= rows; j++) {
    for (int i = 0; i <= columns; i++) {
      emit(i / columns, j / rows);
      if (i == 0 || j == 0) continue;
      final d = b.vertexCount - 1, a = d - columns - 2;
      if (reverse) {
        b.addTriangle(a, d - 1, a + 1).addTriangle(a + 1, d - 1, d);
      } else {
        b.addTriangle(a, a + 1, d - 1).addTriangle(a + 1, d, d - 1);
      }
    }
  }
}

// A common angular profile keeps the sawn edges, inner lining and bark
// coincident even where the opening narrows beneath the crown.
Node buildTrunk(PreprocessedMaterial material) {
  final b = GeometryBuilder(deduplicate: false);
  for (final surface in ['outside', 'inside', 'right', 'left']) {
    final end = surface == 'right' || surface == 'left';
    final inside = surface == 'inside';
    b.texCoord1(
      Vector2(
        end
            ? 1
            : inside
            ? 2
            : 0,
        0,
      ),
    );
    _grid(b, end ? 1 : 56, 44, inside || surface == 'left', (u, v) {
      final y = -.15 + 10.18 * v;
      final taper = _smooth(8.4, 9.95, y) * .36;
      final left =
          tau - 1.16 + .045 * sin(y * .72 + .4) + .02 * cos(y * 1.45) + taper;
      final right =
          1.18 + .045 * cos(y * .68 - .3) + .02 * sin(y * 1.32) - taper;
      final a = surface == 'right'
          ? right
          : surface == 'left'
          ? left
          : right + (left - right) * u;
      final inner = _inner(y) * (1 - .28 * _smooth(9.03, 10.03, y));
      final r = inside || (end && u == 0)
          ? inner
          : max(inner + .36, _bark(y, a));
      final uv = end
          ? Vector2(u, -v * 6)
          : inside
          ? Vector2(9 * u, -5.2 * v)
          : Vector2(7.2 * u, -4.4 * v);
      b.texCoord(uv).addVertex(Vector3(_x + sin(a) * r, y, _z + cos(a) * r));
    });
  }
  b.texCoord1(Vector2.zero());
  _grid(b, 48, 12, false, (u, v) {
    final a = tau * u, y = 9.56 + 1.64 * v;
    final r = _bark(y, a) * (1 - pow(v, 2.2) * .22);
    b
        .texCoord(Vector2(9 * u, -1.4 * v))
        .addVertex(
          Vector3(
            _x + sin(a) * r,
            y + max(0.0, cos(a)) * (1 - v) * .32,
            _z + cos(a) * r,
          ),
        );
  });
  return Node(
    name: 'Heartwood',
    mesh: Mesh(b.build(retainCpuData: false), material),
  );
}

// Centre, radius, vertical compression and colour along the leaf ramp.
const _lobes = <(double, double, double, double, double, double)>[
  (_x - 0.1, 15.2, _z - 0.2, 2.35, 0.78, 0.92),
  (_x - 1.8, 14.5, _z - 0.4, 2.15, 0.8, 0.86),
  (_x + 1.8, 14.4, _z - 0.3, 2.15, 0.78, 0.82),
  (_x - 0.2, 14.3, _z + 1.5, 1.95, 0.76, 0.88),
  (_x + 0.2, 14.4, _z - 2.1, 2.15, 0.8, 0.76),
  (_x - 3.6, 13.4, _z + 0.6, 2.05, 0.76, 0.78),
  (_x - 4.8, 12.4, _z + 1.2, 1.72, 0.74, 0.68),
  (_x - 3.9, 13.2, _z - 1.7, 2.05, 0.76, 0.65),
  (_x - 5.2, 12.1, _z - 1.4, 1.65, 0.74, 0.56),
  (_x - 2.3, 13.3, _z - 3.4, 1.95, 0.78, 0.6),
  (_x + 0.8, 13.4, _z - 3.6, 2.0, 0.76, 0.58),
  (_x + 3.4, 13.2, _z - 2.2, 2.05, 0.76, 0.64),
  (_x + 5.1, 12.4, _z - 1.5, 1.75, 0.74, 0.58),
  (_x + 3.8, 13.0, _z + 0.6, 2.05, 0.75, 0.74),
  (_x + 5.7, 12.2, _z + 0.5, 1.85, 0.74, 0.68),
  (_x + 6.9, 11.7, _z + 0.1, 1.38, 0.72, 0.62),
  (_x - 2.3, 12.4, _z + 2.4, 1.75, 0.72, 0.74),
  (_x - 0.1, 12.6, _z + 3.1, 1.82, 0.7, 0.8),
  (_x + 2.1, 12.3, _z + 2.5, 1.72, 0.72, 0.72),
  (_x - 2.9, 11.55, _z - 0.5, 1.82, 0.62, 0.25),
  (_x + 2.8, 11.5, _z - 0.4, 1.82, 0.62, 0.28),
  (_x - 0.2, 11.75, _z - 2.3, 1.92, 0.64, 0.22),
  (_x - 4.2, 11.4, _z + 0.2, 1.48, 0.64, 0.34),
  (_x + 4.4, 11.3, _z + 0.1, 1.52, 0.64, 0.35),
  (_x + 1.5, 11.85, _z + 1.8, 1.32, 0.6, 0.42),
  (_x - 1.6, 11.85, _z + 1.7, 1.32, 0.6, 0.45),
  (7.42 + 0.95, 3.92 + 3.18, -.58 - 0.52, 1.32, 0.72, 0.76),
  (7.42 + 1.62, 3.92 + 2.68, -.58 - 0.85, 1.05, 0.7, 0.55),
  (7.42 + 0.25, 3.92 + 3.05, -.58 - 0.85, 0.98, 0.7, 0.68),
  (_x - 5.45, 9.05, _z - 0.32, 1.24, 0.72, 0.64),
  (_x - 4.75, 8.75, _z - 0.92, 0.98, 0.7, 0.42),
];

MeshGeometry _sprig() {
  final b = GeometryBuilder(deduplicate: false)..texCoord1(Vector2(11, 0));
  _grid(b, 2, 2, false, (u, v) {
    final x = 1.48 * (u - .5), y = 1.48 * (v - .5);
    b
        .texCoord(Vector2(u, 1 - v))
        .addVertex(Vector3(x, y, .16 - .18 * (x * x + y * y)));
  });
  return b.build(retainCpuData: false);
}

MeshGeometry _bud() {
  final b = GeometryBuilder(deduplicate: false)..texCoord1(Vector2(-1, 0));
  _grid(b, 7, 5, true, (u, v) {
    final a = u * tau, h = pi * v;
    b.addVertex(Vector3(sin(h) * sin(a), cos(h), sin(h) * cos(a)) * .11);
  });
  return b.build(retainCpuData: false);
}

Node buildCanopy(MeshGeometry shape, PreprocessedMaterial material) {
  // Match the original Mulberry32 sequence. Boughs, leaves and buds
  // consume it in separate passes so their silhouettes stay aligned.
  int state = 990817;
  double random() {
    state = (state + 0x6d2b79f5).toUnsigned(32);
    var value = ((state ^ (state >> 15)) * (1 | state)).toUnsigned(32);
    value ^= (value + (value ^ (value >> 7)) * (61 | value)).toUnsigned(32);
    return (value ^ (value >> 14)) / 4294967296;
  }

  final hues = [
    1724216,
    2780485,
    4625489,
    7715928,
    11524456,
  ].map(linearColor).toList();
  Vector4 shade(double t) {
    final f = t.clamp(0.0, 1.0) * 4;
    final j = min(3, f.floor());
    return hues[j] + (hues[j + 1] - hues[j]) * (f - j);
  }

  final pivot = Vector3(_x, 10.5, _z);
  final root = Node(name: 'Crown')..position = pivot;
  final branches = InstancedMesh(geometry: shape, material: material);
  final leaves = InstancedMesh(geometry: _sprig(), material: material);
  final blossoms = InstancedMesh(geometry: _bud(), material: material);
  final sun = Vector3(-.42, .76, .5).normalized();
  final vertical = Vector3(0, 0, 1);
  for (final (x, y, z, r, sy, hue) in _lobes) {
    final center = Vector3(x, y, z) - pivot;
    branches.addInstance(
      Matrix4.compose(
        center,
        Quaternion.axisAngle(Vector3(1, 0, 0), (random() - .5) * .4) *
            Quaternion.axisAngle(Vector3(0, 1, 0), random() * tau) *
            Quaternion.axisAngle(vertical, (random() - .5) * .4),
        Vector3(r * .94, r * sy * .94, r * .94),
      ),
      color: shade(hue * .84),
    );
  }
  for (final (x, y, z, r, sy, hue) in _lobes) {
    final center = Vector3(x, y, z) - pivot;
    final count = max(20, (r * 24).round());
    // A Fibonacci sphere distributes curved, alpha-cut sprigs around the core.
    for (int j = 0; j < count; j++) {
      final theta = acos(1 - 2 * (j + .5) / count) + (random() - .5) * .22;
      final a = j * 2.3999632 + random() * .45;
      final axis = Vector3(
        sin(theta) * cos(a),
        cos(theta),
        sin(theta) * sin(a),
      );
      final pos =
          center +
          Vector3(axis.x, axis.y * sy, axis.z) * (r * (.86 + random() * .24));
      final normal = Vector3(axis.x, axis.y * 1.15, axis.z).normalized();
      final rotation =
          Quaternion.axisAngle(normal, tau * random()) *
          Quaternion.fromTwoVectors(vertical, normal);
      final tiltX = (random() - .5) * .55;
      final tiltY = (random() - .5) * .55;
      final scale = (.58 + random() * .48) * min(1.15, .62 + r * .22);
      final m = Matrix4.compose(pos, rotation, Vector3.all(scale))
        ..rotateX(tiltX)
        ..rotateY(tiltY);
      final light =
          .42 * hue +
          .36 * (normal.dot(sun) * .5 + .5) +
          .16 * ((pos.y + .3) / 6.2).clamp(0.0, 1.0) +
          .14 * (random() - .5);
      leaves.addInstance(m, color: shade(light));
    }
  }
  for (int i = 0; i < 28; i++) {
    final (x, y, z, r, sy, _) = _lobes[i % 19];
    final a = random() * tau, b = .25 + .9 * random(), s = .7 + .6 * random();
    final pos =
        Vector3(
          x + cos(a) * cos(b) * r * 1.02,
          y + sin(b) * r * sy * 1.02,
          z + sin(a) * cos(b) * r * 1.02,
        ) -
        pivot;
    blossoms.addInstance(
      Matrix4.compose(pos, Quaternion.identity(), Vector3(s, s * .65, s)),
      color: linearColor(0xfff0cd),
    );
  }
  root.add(
    Node(name: 'Boughs')..addComponent(InstancedMeshComponent(branches)),
  );
  root.add(
    Node(name: 'Leaves')
      ..addComponent(InstancedMeshComponent(leaves))
      ..shadowCastingMode = ShadowCastingMode.off,
  );
  root.add(
    Node(name: 'Blossoms')
      ..addComponent(InstancedMeshComponent(blossoms))
      ..shadowCastingMode = ShadowCastingMode.off,
  );
  return root;
}

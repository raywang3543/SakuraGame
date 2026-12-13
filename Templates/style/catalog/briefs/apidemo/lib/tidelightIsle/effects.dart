import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart'
    show Matrix4, Quaternion, Vector2, Vector3, Vector4;

import 'island.dart';
import 'motion.dart';

double _river(double z) =>
    -2.35 - .82 * sin(((z - 1.9) / 4).clamp(0, 1) * 2.28) + .13 * sin(z * 2.3);
double _water(double z) {
  if (z < 2.2) return 3.22;
  final x = _river(z) / 8.5, v = z / 5.45;
  final dome = .08 + 2.88 * pow(max(0.0, 1 - x * x - v * v), .6);
  return min(3.22, max(.19, dome + .2) + max(0.0, .4 * (4 - z)));
}

// Two translucent, tapered light cones. The longitudinal UV controls
// attenuation independently of the varying radius of the beam.
MeshGeometry _beams() {
  final b = GeometryBuilder(deduplicate: false)
    ..texCoord1(Vector2(2, 0))
    ..color(Vector4(1, .93, .44, 1));
  const rings = [(.48, .18), (1.18, .26), (5.0, .67), (9.2, 1.24)];
  for (final dir in [-1, 1]) {
    for (final (i, (x, r)) in rings.indexed) {
      for (int j = 0; j <= 24; j++) {
        final a = j * pi / 12, n = b.vertexCount;
        b
            .texCoord(Vector2(i / 3, j / 24))
            .addVertex(Vector3(dir * x, r * sin(a), r * cos(a)));
        if (i > 0 && j > 0) {
          b.addTriangle(n - 26, n - 25, n).addTriangle(n - 26, n, n - 1);
        }
      }
    }
  }
  return b.build(retainCpuData: false);
}

MeshGeometry _sprite() {
  final b = GeometryBuilder(deduplicate: false)..texCoord1(Vector2(1, 0));
  for (final (x, y) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]) {
    b.texCoord(Vector2(.5 + x * .5, .5 + y * .5)).addVertex(Vector3(x, y, 0));
  }
  b.addTriangle(0, 1, 2).addTriangle(0, 2, 3);
  return b.build(retainCpuData: false);
}

class _Flake {
  _Flake(List row)
    : kind = row.first,
      size = point(row, 1),
      color = Vector4(
        row[4].toDouble(),
        row[5].toDouble(),
        row[6].toDouble(),
        1,
      ),
      origin = point(row, 7),
      args = row.skip(10).map<double>((n) => n.toDouble()).toList();
  final String kind;
  final Vector3 size, origin;
  final Vector4 color;
  final List<double> args;

  Matrix4 transform(double t) {
    final s = size.clone(), p = origin.clone();
    var q = Quaternion.identity();
    final a = args;
    switch (kind) {
      case 'glint':
        s.x *= .61 + .39 * sin(t * 1.43 + a[0]);
      case 'flow':
        final u = (a[1] + t * .39) % 1, z = 2.13 + 2.923 * u;
        p.setValues(
          _river(z) + a[0],
          _water(z) + .073 + .018 * cos(a[0] * 6),
          z,
        );
        q = rotX(-atan2(_water(z + .04) - _water(z), .04));
        s.scale(min(1.0, min(u, 1 - u) * 12));
      case 'drop':
        final u = (t * .48 + a[4]) % 1;
        p.setValues(a[0], a[1] + (a[3] - a[1]) * u, a[2]);
        s.scale(.35 + .65 * sin(u * pi));
      case 'leaf':
        final phase = a[4], u = (t * a[5] + phase / (2 * pi)) % 1;
        p.setValues(
          a[0] + .63 * sin(phase + u * 4) + u * .81,
          a[1] + a[3] * (2.43 - 2.31 * u),
          a[2] + .63 * cos(phase * .71 + u * 4.5),
        );
        q = rotX(u * 7 + phase) * rotY(u * 5) * rotZ(phase + t);
        s.scale(min(1.0, min(u, 1 - u) * 9));
    }
    return Matrix4.compose(p, q, s);
  }
}

class Effects {
  Effects(
    Scene scene,
    Island island,
    PreprocessedMaterial solid,
    PreprocessedMaterial glow,
  ) : hull = island['isle'],
      lamp = point(island.layout['lamp']) + Vector3(0, 5.89, 0),
      _motions = [for (final row in island.layout['motions']) _Flake(row)],
      lights = [for (final row in island.layout['lights']) point(row)],
      seeds = [
        for (final List row in island.layout['trail'])
          row.map<double>((n) => n.toDouble()).toList(),
      ],
      flakes = InstancedMesh(geometry: island.cube, material: solid),
      puffs = InstancedMesh(geometry: island.cube, material: glow),
      motes = InstancedMesh(geometry: _sprite(), material: glow) {
    for (final f in _motions) {
      flakes.addInstance(Matrix4.identity(), color: f.color);
    }
    hull.add(instanced('Stream and autumn leaves', flakes));
    rays = Node(name: 'Beacon', mesh: Mesh(_beams(), glow))
      ..position = lamp
      ..shadowCastingMode = ShadowCastingMode.off;
    hull.add(rays);
    final lantern = InstancedMesh(
      geometry: CylinderGeometry(
        topRadius: .315,
        bottomRadius: .29,
        height: .77,
        radialSegments: 8,
      ),
      material: glow,
    )..addInstance(Matrix4.identity(), color: Vector4(1, .91, .45, 1));
    rays.add(instanced('Lantern', lantern));
    final glass = InstancedMesh(
      geometry: CylinderGeometry(
        topRadius: .56,
        bottomRadius: .56,
        height: .79,
        radialSegments: 8,
        topCap: false,
        bottomCap: false,
      ),
      material: glow,
    )..addInstance(Matrix4.identity(), color: Vector4(1, .63, .19, .16));
    rays.add(instanced('Glass', glass));
    final lens = InstancedMesh(geometry: island.cube, material: glow)
      ..addInstance(
        Matrix4.compose(
          Vector3(.37, 0, 0),
          Quaternion.identity(),
          Vector3(.075, .43, .31),
        ),
        color: Vector4(1, .94, .58, 1),
      );
    rays.add(instanced('Lens', lens));
    final List cabin = island.layout['cabin'];
    final chimney = instanced('Smoke', puffs)
      ..position = point(cabin)
      ..rotation = rotY(cabin[3])
      ..scale = Vector3.all(cabin[4]);
    hull.add(chimney);
    for (int i = 0; i < 8; i++) {
      puffs.addInstance(Matrix4.identity());
    }
    for (int i = 0; i < seeds.length + lights.length + 11; i++) {
      motes.addInstance(Matrix4.identity());
    }
    scene.add(instanced('Stardust, lamps and spray', motes));
  }

  final Node hull;
  final Vector3 lamp;
  final List<Vector3> lights;
  final List<_Flake> _motions;
  final List<List<double>> seeds;
  final InstancedMesh flakes, puffs, motes;
  late final Node rays;
  final _stars = <(Vector3, double, Vector4)>[];
  double _time = 0;

  void animate(double t) {
    _time = t;
    rays.rotation = rotY(-.2 + t * .48);
    for (final (i, flake) in _motions.indexed) {
      flakes.setInstanceTransform(i, flake.transform(t));
    }
    for (int i = 0; i < 8; i++) {
      final u = (t * .19 + i / 8) % 1;
      final p = Vector3(
        .72 - u * .91 + .14 * sin(u * 8),
        2.81 + u * 2.29,
        -.28 - u * .39 + .095 * sin(u * 11),
      );
      puffs.setInstanceTransform(
        i,
        Matrix4.compose(p, rotY(.2 + u * .65), Vector3.all(.18 + .42 * u)),
      );
      puffs.setInstanceColor(i, Vector4(.71, .61, .47, .4 * pow(1 - u, .8)));
    }
    _stars.clear();
    for (final row in seeds) {
      final u = (row[0] + t * .088) % 1;
      final (p, q) = whalePose(t - u * 7.7);
      final offset = Vector3(
        -5.8 - u * .7 + row[1] * (.45 + u * 1.85),
        row[2] * (.24 + u * 1.56) - u * .44,
        row[3] * (.47 + u * 1.58),
      );
      final flash = .35 + .65 * pow(.5 + .5 * sin(t * 2.2 + row[4] * 190), 2);
      _stars.add((
        p + q.asRotationMatrix().transformed(offset),
        row[4] * (.6 + flash),
        Vector4(row[5], row[6], row[7], flash),
      ));
    }
  }

  // Keep facing the camera even when the flight clock is paused.
  void faceCamera(PerspectiveCamera camera) {
    final right = camera.right,
        forward = camera.forward,
        up = right.cross(forward);
    int i = 0;
    void place(Vector3 p, double r, Vector4 color) {
      final m = Matrix4.identity()
        ..setColumn(0, Vector4(right.x * r, right.y * r, right.z * r, 0))
        ..setColumn(1, Vector4(up.x * r, up.y * r, up.z * r, 0))
        ..setColumn(2, Vector4(forward.x, forward.y, forward.z, 0))
        ..setTranslation(p);
      motes.setInstanceTransform(i, m);
      motes.setInstanceColor(i++, color);
    }

    final factor = .96 * tan(camera.fovRadiansY / 2);
    for (final (p, r, color) in _stars) {
      place(p, r * factor, color);
    }
    final world = hull.globalTransform, t = _time;
    place(
      world.transformed3(lamp),
      1.325,
      Vector4(1, 1, 0, .84 + .1 * cos(-.4 + t * .96)),
    );
    for (final p in lights) {
      place(world.transformed3(p), .32, Vector4(1, 1, 0, .63));
    }
    for (int j = 0; j < 10; j++) {
      final u = (t * .3 + j * .174) % 1;
      final p = Vector3(
        _river(5.1) + sin(j * 3.8) * (.28 + .19 * u) + .28 * u,
        -3.1 - u * 1.62 + .16 * cos(j.toDouble()),
        5.05 + u * .38,
      );
      place(
        world.transformed3(p),
        .155 + u * .405,
        Vector4(.66, .86, .92, .21 * sin(u * pi)),
      );
    }
  }
}

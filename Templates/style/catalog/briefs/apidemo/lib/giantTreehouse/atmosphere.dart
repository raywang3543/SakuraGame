import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart'
    show Matrix4, Vector2, Vector3, Vector4;

import 'furnishings.dart';

class Atmosphere {
  Atmosphere(Scene scene, PreprocessedMaterial material) {
    final quad = GeometryBuilder(deduplicate: false);
    for (final (x, y) in [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]) {
      quad
          .texCoord(Vector2(x * .5 + .5, y * .5 + .5))
          .addVertex(Vector3(x, y, 0));
    }
    quad.addTriangle(0, 1, 2).addTriangle(0, 2, 3);
    particles = InstancedMesh(
      geometry: quad.build(retainCpuData: false),
      material: material,
    );
    scene.add(
      Node(name: 'Fireflies and chimney smoke')
        ..addComponent(InstancedMeshComponent(particles))
        ..shadowCastingMode = ShadowCastingMode.off,
    );
    final random = Random(70709).nextDouble;
    for (int i = 0; i < 68; i++) {
      final a = tau * random(), r = 3.8 + 3.6 * random();
      final at = i >= 24 && i < 44
          ? Vector3(
              2.6 + random() * 6.4,
              2.8 + 4.4 * random(),
              -.58 + (random() - .5) * 4,
            )
          : Vector3(
              -.75 + sin(a) * r,
              i < 24 ? .55 + random() * 2.2 : 4.5 + random() * 7.8,
              -.35 + cos(a) * r,
            );
      _flies.add((at, tau * random(), .85 + 1.15 * random()));
    }
    for (int i = 0; i < _flies.length + 7; i++) {
      particles.addInstance(Matrix4.identity());
    }
  }

  final _flies = <(Vector3, double, double)>[];
  late final InstancedMesh particles;

  void update(double t, PerspectiveCamera camera) {
    final right = camera.right, up = right.cross(camera.forward);
    void mote(int i, Vector3 pos, double r, Vector4 color) {
      final m = Matrix4.identity()
        ..setColumn(0, Vector4(right.x * r, right.y * r, right.z * r, 0))
        ..setColumn(1, Vector4(up.x * r, up.y * r, up.z * r, 0))
        ..setColumn(
          2,
          Vector4(camera.forward.x, camera.forward.y, camera.forward.z, 0),
        )
        ..setTranslation(pos);
      particles.setInstanceTransform(i, m);
      particles.setInstanceColor(i, color);
    }

    for (final (i, (center, phase, size)) in _flies.indexed) {
      final pos =
          center +
          Vector3(
            .24 * sin(.55 * t + phase),
            .30 * sin(.72 * t + phase * 1.37),
            .24 * cos(.48 * t + phase * .83),
          );
      final pulse = .52 + .48 * sin(1.85 * t + phase * 2.1);
      mote(i, pos, .077 * size, Vector4(1, .49, .092, pulse));
    }
    for (int i = 0; i < 7; i++) {
      final f = (.22 * t + i / 7) % 1;
      final pos = Vector3(
        -3.43 - .24 * sin(f * 1.5 * pi + i * 6 / 7) - .32 * f,
        10.97 + 2.35 * f,
        -3.21 - .28 * f + .12 * cos(4 * f),
      );
      final fade = min(1.0, min(f / .16, (1 - f) / .42));
      mote(
        _flies.length + i,
        pos,
        .22 * (.55 + 1.45 * f),
        Vector4(.88, .92, .93, .58 * fade),
      );
    }
  }
}

import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart'
    show Matrix4, Vector2, Vector3, Vector4;

import 'field.dart';

const _base = 'lib/infiniteReef';

class Reef {
  final scene = Scene()
    ..toneMapping = ToneMappingMode.linear
    ..antiAliasingMode = AntiAliasingMode.fxaa
    ..directionalLight = DirectionalLight(
      direction: Vector3(.54, -1, -.38).normalized(),
      castsShadow: true,
      shadowMapResolution: 2048,
      shadowCascadeCount: 1,
      shadowMaxDistance: 16,
      shadowSoftness: .035,
      shadowDepthBias: .002,
      shadowNormalBias: .009,
    );
  final camera =
      PerspectiveCamera(
          fovRadiansY: verticalFov(1.78),
          fovNear: .08,
          fovFar: 34,
        )
        ..position = Vector3(0, eyeHeight, 0)
        ..target = Vector3(0, 0, eyeHeight / tan(pitch));

  final _materials = <PreprocessedMaterial>[];
  final _batches = <Prop, InstancedMesh>{};
  final _garden = Node(name: 'Reef cells');
  (int, int)? _origin;
  double _time = 0;

  static Future<Reef> load() async {
    await Scene.initializeStaticResources();
    final reef = Reef();
    try {
      await reef._build();
      reef.update(Drift(), 0);
      await reef.scene.warmUp([RenderView(camera: reef.camera)]);
      return reef;
    } catch (_) {
      reef.scene.dispose();
      rethrow;
    }
  }

  Future<void> _build() async {
    final sand = await Texture2D.fromAsset('$_base/assets/floor1.webp');
    final relief = await Texture2D.fromAsset(
      '$_base/assets/floor1_n.webp',
      content: TextureContent.normal,
    );
    Future<PreprocessedMaterial> surface(
      double type,
      TextureSource texture,
    ) async {
      final mat = await loadFmatMaterial('$_base/reef.fmat');
      mat.parameters
        ..setFloat('kind', type)
        ..setTexture(
          'pigment',
          texture.sampledTexture!,
          sampler: texture.sampledSampler,
        )
        ..setTexture(
          'relief',
          relief.gpuTexture,
          sampler: relief.sampledSampler,
        );
      _materials.add(mat);
      return mat;
    }

    scene.add(
      Node(
          name: 'Sand',
          mesh: Mesh(
            PlaneGeometry(width: 32, depth: 16, segmentsX: 192, segmentsZ: 96),
            await surface(0, sand),
          ),
        )
        ..position = Vector3(0, 0, 8)
        ..shadowCastingMode = ShadowCastingMode.off,
    );
    scene.add(_garden);
    final dust = await loadFmatMaterial('$_base/plankton.fmat');
    _materials.add(dust);
    final quads = GeometryBuilder(deduplicate: false);
    final random = Random(194).nextDouble;
    for (int i = 0; i < 1100; i++) {
      final p = Vector3(16 * random(), 3.5 * random(), 10 * random());
      for (final (u, v) in [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]) {
        quads.texCoord(Vector2(u, v)).addVertex(p);
      }
      final a = i * 4;
      quads.addTriangle(a, a + 1, a + 2).addTriangle(a, a + 2, a + 3);
    }
    scene.add(
      Node(
          name: 'Suspended sand',
          mesh: Mesh(quads.build(retainCpuData: false), dust),
        )
        ..frustumCulled = false
        ..shadowCastingMode = ShadowCastingMode.off,
    );
    await Future.wait(
      Prop.values.map((prop) async {
        final root = await Node.fromGlbAsset('$_base/assets/${prop.file}.glb');
        final mesh = root.meshNodes.first.mesh!.primitives.first;
        final texture =
            (mesh.material as PhysicallyBasedMaterial).baseColorTexture!;
        final kind = switch (prop) {
          Prop.kelp || Prop.weed => 2.0,
          Prop.starfish => 3.0,
          _ => 1.0,
        };
        final batch = InstancedMesh(
          geometry: mesh.geometry,
          material: await surface(kind, texture),
        );
        _batches[prop] = batch;
        _garden.add(
          Node(name: prop.name)..addComponent(InstancedMeshComponent(batch)),
        );
      }),
    );
  }

  void update(Drift drift, double dt) {
    _time += dt;
    final flow = Vector4(drift.x, drift.z, _time, 0);
    for (final m in _materials) {
      m.parameters.setVec4('flow', flow);
    }
    final ix = (drift.x / cell).round(), iz = (drift.z / cell).round();
    final ox = ix * cell, oz = iz * cell;
    _garden.position = Vector3(ox - drift.x, 0, oz - drift.z);
    if (_origin == (ix, iz)) return;
    _origin = (ix, iz);
    for (final batch in _batches.values) {
      batch.clearInstances();
    }
    // The outer ring lies past the opaque water fog. Only the small
    // fractional camera offset changes between cell crossings.
    for (int i = ix - 7; i <= ix + 6; i++) {
      for (int j = iz - 1; j <= iz + 6; j++) {
        for (final item in cluster(i, j)) {
          final x = item.x - ox, z = item.z - oz;
          if (x * x + z * z > 15 * 15) continue;
          final m = Matrix4.identity()
            ..setTranslationRaw(
              x,
              item.prop == Prop.starfish ? 0 : -.16 * item.size,
              z,
            )
            ..rotateY(item.yaw)
            ..scaleByDouble(item.size, item.size, item.size, 1);
          _batches[item.prop]!.addInstance(m);
        }
      }
    }
  }
}

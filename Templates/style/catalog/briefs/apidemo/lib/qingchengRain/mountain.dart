import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Aabb3;

import 'geometry.dart';
import 'textures.dart';
import 'trail.dart';

List<Buffers> _build(int i) => ReachBuilder(i).build();

MeshGeometry _mesh(Buffers b, {Aabb3? bounds}) => MeshGeometry.fromArrays(
  positions: b.pos,
  normals: b.norm,
  texCoords: b.uv,
  texCoords1: b.attr,
  colors: b.rgb,
  indices: b.idx,
  retainCpuData: false,
  bounds: bounds,
);

class Mountain {
  final scene = Scene()
    ..toneMapping = ToneMappingMode.linear
    ..antiAliasingMode = AntiAliasingMode.msaa
    ..directionalLight = DirectionalLight(
      direction: Vector3(-.53, -1, .47).normalized(),
      castsShadow: true,
      shadowMapResolution: 2048,
      shadowCascadeCount: 1,
      shadowMaxDistance: 28,
      shadowSoftness: .041,
      shadowDepthBias: .003,
      shadowNormalBias: .011,
    );
  final camera = PerspectiveCamera(
    fovRadiansY: 62 * pi / 180,
    fovNear: .07,
    fovFar: 82,
  );
  late final PreprocessedMaterial earth, leaves, brook, particles;
  late final PreprocessedSky sky;
  final mirror = Node(name: 'Stream level')
    ..addComponent(PlanarReflectorComponent(resolutionScale: .52));
  final channel = Node(name: 'Riverbed');
  final sections = <int, List<Node>>{};
  final pending = <int>{};
  bool _disposed = false;
  int _section = 0;

  static Future<Mountain> load(Walk walk) async {
    await Scene.initializeStaticResources();
    final m = Mountain();
    try {
      const base = 'lib/qingchengRain';
      m.earth = await loadFmatMaterial('$base/earth.fmat');
      m.leaves = await loadFmatMaterial('$base/canopy.fmat');
      m.brook = await loadFmatMaterial('$base/brook.fmat');
      m.particles = await loadFmatMaterial('$base/particles.fmat');
      m.sky = await loadFmatSky('$base/sky.fmat');
      final rock = Texture2D.fromPixels(
        await compute((_) => mineral(), 0),
        512,
        512,
      );
      m.earth.parameters.setTexture(
        'mineral',
        rock.gpuTexture,
        sampler: rock.sampledSampler,
      );
      final flora = await foliage();
      m.leaves.parameters.setTexture(
        'branches',
        flora.gpuTexture,
        sampler: flora.sampledSampler,
      );
      m.scene.skybox = Skybox(m.sky);
      m.mirror.add(m.channel);
      m.scene.add(m.mirror);
      m._air();
      await Future.wait([for (int i = -2; i <= 2; i++) m._append(i)]);
      m.update(walk);
      await m.scene.warmUp([RenderView(camera: m.camera)]);
      return m;
    } catch (_) {
      m.dispose();
      rethrow;
    }
  }

  late final Node air;
  void _air() {
    final data = Batch(), r = Random(126);
    for (int i = 0; i < 2800; i++) {
      final kind = i < 2680
          ? 0
          : i < 2720
          ? 1
          : 2;
      final p = Vector3(
        r.nextDouble() * 18,
        r.nextDouble() * 8,
        r.nextDouble() * 18,
      );
      data.paint(
        [0xd9eeee, 0xad7636, 0xfff6ac][kind],
        kind,
        r.nextDouble() * 100,
      );
      data.quad(p, p, p, p, normal: up);
    }
    scene.add(
      air = Node(
        name: 'Drizzle and drifting leaves',
        mesh: Mesh(
          _mesh(
            data.pack(),
            bounds: Aabb3.minMax(Vector3(-10, -5, -10), Vector3(10, 5, 10)),
          ),
          particles,
        ),
      )..shadowCastingMode = ShadowCastingMode.off,
    );
  }

  Future<void> _append(int i) async {
    if (sections.containsKey(i) || !pending.add(i)) return;
    try {
      final data = await compute(_build, i);
      if (_disposed || (i - _section).abs() > 2) return;
      final nodes = [
        Node(name: 'Ravine $i', mesh: Mesh(_mesh(data[0]), earth)),
        Node(name: 'Woodland $i', mesh: Mesh(_mesh(data[1]), leaves)),
        Node(name: 'Creek $i', mesh: Mesh(_mesh(data[2]), brook))
          ..shadowCastingMode = ShadowCastingMode.off,
      ];
      sections[i] = nodes;
      scene
        ..add(nodes[0])
        ..add(nodes[1]);
      channel.add(nodes[2]);
    } finally {
      pending.remove(i);
    }
  }

  void update(Walk walk) {
    final section = (walk.station / reach).floor();
    if (section != _section) {
      _section = section;
      for (final id in sections.keys.toList()) {
        if ((id - section).abs() > 2) {
          final nodes = sections.remove(id)!;
          scene
            ..remove(nodes[0])
            ..remove(nodes[1]);
          channel.remove(nodes[2]);
        }
      }
      for (int i = section - 2; i <= section + 2; i++) {
        unawaited(_append(i));
      }
    }
    final eye = walk.eye;
    camera
      ..position = eye
      ..target = eye + walk.sight;
    // Follow the pool in front of the camera with one shared capture.
    // Counter-translate the water meshes to keep their world positions fixed.
    final level = Trail(walk.station + 4 * cos(walk.yaw)).water;
    mirror.position = Vector3(0, level, 0);
    channel.position = Vector3(0, -level, 0);
    air.position = eye;
    particles.parameters.setVec3('eye', eye);
    for (final params in [
      earth.parameters,
      leaves.parameters,
      brook.parameters,
      particles.parameters,
      sky.parameters,
    ]) {
      params
        ..setFloat('time', walk.time)
        ..setVec4('weather', walk.climate);
    }
  }

  void dispose() {
    _disposed = true;
    scene.dispose();
  }
}

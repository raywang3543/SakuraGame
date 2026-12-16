import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Matrix4;

import 'courier.dart';
import 'motion.dart';
import 'orbit_shadows.dart';
import 'paper.dart';

class CourierStage {
  final scene = Scene();
  final camera = PerspectiveCamera(fovNear: .06, fovFar: 235);
  final foot = Vector3(0, 0, 14);
  final blades = <Node>[];
  final fold = FoldMotion();
  late final CourierRig actor;
  late final PaperRenderer paper;
  double orbit = .21,
      elevation = .095,
      zoom = 1,
      _time = 0,
      _phase = 0,
      _speed = 0;
  bool ink = true, walking = false;

  static Future<CourierStage> load() async {
    await Scene.initializeStaticResources();
    final stage = CourierStage();
    try {
      await stage._build();
      stage.tick(0, 1.6, false);
      await stage.scene.warmUp([RenderView(camera: stage.camera)]);
      return stage;
    } catch (_) {
      stage.scene.dispose();
      rethrow;
    }
  }

  Future<void> _build() async {
    scene
      ..toneMapping = ToneMappingMode.linear
      ..antiAliasingMode = AntiAliasingMode.fxaa;
    scene.root.localTransform = Matrix4.diagonal3Values(-1, 1, 1);
    paper = await PaperRenderer.load(boxes: orbitShadows, mirrorX: true);
    final models = await Future.wait([
      for (final name in ['orbit', 'courier'])
        Node.fromGlbAsset(
          'lib/paperCourier/assets/$name.glb',
          maxTextureSize: 4096,
        ),
    ]);
    for (final node in models.first.meshNodes) {
      if (node.name == 'blade') {
        for (int i = 0; i < 5; i++) {
          final blade = paper.instance(node, PaperSurface.board);
          scene.add(blade);
          blades.add(blade);
        }
      } else {
        scene.add(
          paper.instance(node, switch (node.name) {
            'sky' => PaperSurface.sky,
            'glass' => PaperSurface.glass,
            _ => PaperSurface.board,
          }),
        );
      }
    }
    actor = CourierRig(paper, models.last);
    scene.add(actor.root);
  }

  void reset() {
    orbit = .21;
    elevation = .095;
    zoom = 1;
    ink = true;
    walking = false;
  }

  void tick(double dt, double aspect, bool folded) {
    _time += dt;
    _speed = (_speed + (walking ? 1 : -1) * dt * 5).clamp(0.0, 1.0);
    _phase += dt * 8;
    fold.advance(dt, folded: folded);
    final yaw = actor.pose(
      foot: foot,
      yaw: pi,
      fold: fold.value,
      time: _time,
      stride: _speed * sin(_phase),
    );
    paper.update(foot: foot, yaw: yaw, enabled: ink);
    for (int i = 0; i < blades.length; i++) {
      blades[i].localTransform = Matrix4.identity()
        ..setTranslationRaw(-17.5, 7, -14 + i * 7.0)
        ..rotateX(_time * .17 + i);
    }

    // Mirror both the camera and the GLB meshes like the original orbit scene.
    // Zoom optically so that the orbit cannot cross a nearby building.
    const distance = 3.52;
    final framing = max(1.0, .63 / aspect) * zoom;
    final radius = distance * cos(elevation);
    final target = Vector3(-foot.x, foot.y + .89, foot.z);
    camera
      ..target = target
      ..position =
          target +
          Vector3(
            -radius * sin(orbit),
            distance * sin(elevation),
            radius * cos(orbit),
          )
      ..fovRadiansY = 2 * atan(tan(23 * pi / 180) * framing);
  }
}

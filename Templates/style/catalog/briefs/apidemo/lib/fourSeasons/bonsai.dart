import 'dart:math';

import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

import 'cycle.dart';
import 'forms.dart';
import 'growth.dart';

class Bonsai {
  final scene = Scene();
  final camera = OrthographicCamera(
    target: Vector3(0, 1.79, 0),
    projection: OrthographicProjection(near: .1, far: 65),
  );
  final active = ValueNotifier(0);
  late final PreprocessedMaterial garden, pond, paper;
  late final Growth growth;
  late final Node backdrop;
  bool paused = false;
  double _t = stops.first;
  double _yaw = .17, _polar = 1.035, _zoom = 1;
  double _yawGoal = .17, _polarGoal = 1.035, _zoomGoal = 1;
  double _aspect = 1, _height = 9.72;

  static Future<Bonsai> load() async {
    await Scene.initializeStaticResources();
    final model = Bonsai();
    try {
      await model._build();
      model.select(0);
      await model.scene.warmUp([RenderView(camera: model.camera)]);
      return model;
    } catch (_) {
      model.dispose();
      rethrow;
    }
  }

  Future<void> _build() async {
    garden = await loadFmatMaterial('$root/garden.fmat');
    pond = await loadFmatMaterial('$root/pond.fmat');
    paper = await loadFmatMaterial('$root/paper.fmat');
    scene
      ..toneMapping = ToneMappingMode.linear
      ..antiAliasingMode = AntiAliasingMode.fxaa
      ..directionalLight = DirectionalLight(
        direction: Vector3(4.7, -8.1, -5.1).normalized(),
        intensity: 2.18,
        castsShadow: true,
        shadowCascadeCount: 1,
        shadowMaxDistance: 22,
        shadowMapResolution: 2048,
        shadowDepthBias: .002,
        shadowNormalBias: .009,
        shadowFilter: DirectionalShadowFilter.fixedPcf,
        shadowCasterFaces: ShadowCasterFaces.back,
      );
    final plane = GeometryBuilder(deduplicate: false);
    for (final (x, z) in [
      (-150.0, -150.0),
      (-150.0, 150.0),
      (150.0, 150.0),
      (150.0, -150.0),
    ]) {
      plane.addVertex(Vector3(x, 0, z));
    }
    plane.addTriangle(0, 1, 2).addTriangle(0, 2, 3);
    backdrop = Node(
      name: 'Paper',
      mesh: Mesh(plane.build(retainCpuData: false), paper),
    )..shadowCastingMode = ShadowCastingMode.off;
    scene.add(backdrop);
    final forms = await Forms.read();
    forms.assemble(scene, garden, pond);
    growth = Growth(forms);
  }

  void dispose() {
    active.dispose();
    scene.dispose();
  }

  void resize(double width, double height) {
    if (height <= 0 || width <= 0) return;
    _aspect = width / height;
    _height = max(
      height < 490 ? 10.4 : 9.72,
      (width <= 600 ? 7.18 : 7.53) / _aspect,
    );
    camera.projection.size = OrthographicSize.height(_height);
    _position();
  }

  void rotate(double yaw, double pitch) {
    _yawGoal += yaw;
    _polarGoal = (_polarGoal + pitch).clamp(.38, 1.43);
  }

  void zoom(double factor) => _zoomGoal = (_zoomGoal * factor).clamp(.76, 2.35);

  void select(int index) {
    _t = stops[index];
    _update();
    _position();
  }

  void tick(Duration elapsed, double dt) {
    if (!paused) {
      _t = (_t + dt) % year;
      _update();
    }
    final k = 1 - exp(-dt * 8);
    _yaw += (_yawGoal - _yaw) * k;
    _polar += (_polarGoal - _polar) * k;
    _zoom += (_zoomGoal - _zoom) * k;
    _position();
  }

  void _update() {
    final s = Season(_t);
    growth.update(s);
    garden.parameters.setVec4('cycle', s.cycle);
    pond.parameters.setVec4('cycle', s.cycle);
    for (final key in [
      'clay',
      'bark',
      'blade',
      'grassShade',
      'grassSun',
      'sand',
    ]) {
      garden.parameters.setVec3(key, s.colors[key]!);
    }
    for (final key in ['water', 'edge']) {
      pond.parameters.setVec3(key, s.colors[key]!);
    }
    active.value = s.active;
  }

  void _position() {
    final phase = 2 * pi * _t / year;
    final yaw = _yaw + .245 * sin(phase - .43);
    final polar = (_polar + .048 * cos(phase + .64)).clamp(.38, 1.43);
    final arm = Vector3(
      sin(polar) * sin(yaw),
      cos(polar),
      sin(polar) * cos(yaw),
    );
    camera.position = camera.target + arm * 13;
    camera.projection.zoom = _zoom;
    final right = Vector3(cos(yaw), 0, -sin(yaw));
    final up = arm.cross(right);
    // Keep the paper inside the clip range at grazing camera angles.
    backdrop
      ..position = camera.target - arm * 8
      ..rotation = Quaternion.fromTwoVectors(Vector3(0, 1, 0), arm);
    paper.parameters
      ..setVec3('right', right * (_zoom / (_height * _aspect)))
      ..setVec3('up', up * (_zoom / _height));
  }
}

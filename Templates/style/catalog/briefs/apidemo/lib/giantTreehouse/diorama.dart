import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Quaternion;

import 'atmosphere.dart';
import 'furnishings.dart';
import 'tree.dart';

class Diorama {
  final scene = Scene();
  final camera = PerspectiveCamera(
    fovRadiansY: 26 * pi / 180,
    fovNear: .5,
    fovFar: 240,
  );
  late final Node crown;
  late final PreprocessedSky sky;
  late final PreprocessedMaterial timber;
  late final Atmosphere air;
  late final List<Motion> motions;

  static Future<Diorama> load(double aspect) async {
    await Scene.initializeStaticResources();
    final model = Diorama();
    try {
      await model._build();
      model.reset(aspect);
      model.tick(Duration.zero, 0);
      await model.scene.warmUp([RenderView(camera: model.camera)]);
      return model;
    } catch (_) {
      model.scene.dispose();
      rethrow;
    }
  }

  Future<void> _build() async {
    const path = 'lib/giantTreehouse';
    sky = await loadFmatSky('$path/mist.fmat');
    timber = await loadFmatMaterial('$path/timber.fmat');
    final particles = await loadFmatMaterial('$path/air.fmat');
    final atlas = await Texture2D.fromAsset(
      '$assets/atlas.webp',
      sampling: const TextureSampling(maxMipmapLevels: 4),
    );
    timber.parameters.setTexture(
      'atlas',
      atlas.gpuTexture,
      sampler: atlas.sampledSampler,
    );

    scene
      ..skybox = Skybox(sky)
      ..toneMapping = ToneMappingMode.linear
      ..antiAliasingMode = AntiAliasingMode.fxaa
      ..directionalLight = DirectionalLight(
        direction: Vector3(13.7, -16.8, -17.5).normalized(),
        intensity: 1.88,
        castsShadow: true,
        shadowCascadeCount: 1,
        shadowMaxDistance: 104,
        shadowMapResolution: 4096,
        shadowDepthBias: .014,
        shadowNormalBias: .024,
        shadowFilter: DirectionalShadowFilter.fixedPcf,
        shadowCasterFaces: ShadowCasterFaces.back,
      );
    scene.postProcess.bloom
      ..enabled = true
      ..threshold = .94
      ..intensity = .16;
    final library = await Furnishings.read();
    motions = await library.assemble(scene, timber);
    crown = buildCanopy(library.crownCore(), timber);
    scene
      ..add(buildTrunk(timber))
      ..add(crown);
    air = Atmosphere(scene, particles);
  }

  final _target = Vector3.zero();
  double _yaw = 0, _pitch = 0, _radius = 0;
  double _toYaw = 0, _toPitch = 0, _toRadius = 0;

  double _fit(double aspect) => 47.45 * max(1.0, 1.25 / max(.68, aspect));

  void reset(double aspect) {
    _yaw = _toYaw = 17.5 * pi / 180;
    _pitch = _toPitch = 18 * pi / 180;
    _radius = _toRadius = _fit(aspect);
    _target.setValues(.52, 6.95, -.15);
    camera.target = _target.clone();
    _positionCamera();
  }

  void resize(double previous, double next) {
    _toRadius = (_toRadius * _fit(next) / _fit(previous)).clamp(14, 88);
  }

  void orbit(double dx, double dy, double height) {
    _toYaw -= dx * tau * .72 / height;
    _toPitch = (_toPitch + dy * tau * .72 / height).clamp(
      -pi * .1,
      pi * 76 / 180,
    );
  }

  void zoom(double factor) {
    _toRadius = (_toRadius * factor).clamp(14, 88);
  }

  void pan(double dx, double dy, double height) {
    final scale = 2 * _radius * tan(camera.fovRadiansY / 2) * .65 / height;
    final right = Vector3(cos(_yaw), 0, -sin(_yaw));
    final up = right.cross(camera.forward);
    _target.add((up * dy - right * dx) * scale);
  }

  void _positionCamera() {
    final r = _radius * cos(_pitch);
    camera.position =
        camera.target +
        Vector3(r * sin(_yaw), _radius * sin(_pitch), r * cos(_yaw));
    sky.parameters.setVec3('forward', camera.forward);
  }

  void tick(Duration elapsed, double dt) {
    final t = elapsed.inMicroseconds / 1e6;
    final k = 1 - exp(-dt * 8);
    _yaw += (_toYaw - _yaw) * k;
    _pitch += (_toPitch - _pitch) * k;
    _radius += (_toRadius - _radius) * k;
    camera.target = camera.target + (_target - camera.target) * k;
    _positionCamera();
    crown.rotation = Quaternion.euler(
      0,
      .008 * cos(t * .52 + .8),
      .011 * sin(t * .65),
    );
    for (final item in motions) {
      item.tick(t);
    }
    timber.parameters.setFloat(
      'fire',
      1 + .042 * sin(t * 5.2) + .025 * sin(t * 9.7) + .017 * cos(t * 2.8),
    );
    air.update(t, camera);
  }
}

import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart'
    show Vector3, Vector4, Quaternion, Aabb3;

import 'longship.dart';
import 'fjord.dart';
import 'model.dart';

class Voyage {
  final scene = Scene()..toneMapping = ToneMappingMode.linear;
  final camera = PerspectiveCamera(
    fovRadiansY: 50 * pi / 180,
    fovNear: .13,
    fovFar: 2750,
  );
  late final PreprocessedMaterial surface, water;
  late final PreprocessedSky sky;
  late final Longship ship;
  late final _Wake _wake;
  final weather = Vector3(1, 0, 0);
  int lighting = 0, lens = 0;
  double x = 10, z = -24, yaw = -.33, speed = 1.97, targetSpeed = 1.97;
  double _rate = 0, _time = 0, _phase = .9, _lastFoam = 0;
  double orbit = 0, pitch = 0, zoom = 1, aspect = 1.77;
  bool auto = true, paused = false, _returning = false;
  bool _snap = true;

  static Future<Voyage> load() async {
    await Scene.initializeStaticResources();
    final v = Voyage();
    try {
      const base = 'lib/vikingLongship';
      v.surface = await loadFmatMaterial('$base/surface.fmat');
      v.water = await loadFmatMaterial('$base/water.fmat');
      v.sky = await loadFmatSky('$base/sky.fmat');
      v._wake = _Wake(await loadFmatMaterial('$base/foam.fmat'));
      await Future.wait(
        {
          'timber': 'weathered_planks',
          'granite': 'rock_face_03',
          'earth': 'forest_floor',
          'cliff': 'cliff_side',
        }.entries.map((e) async {
          final texture = await Texture2D.fromAsset(
            '$base/textures/${e.value}.webp',
          );
          v.surface.parameters.setTexture(
            e.key,
            texture.gpuTexture,
            sampler: texture.sampledSampler,
          );
        }),
      );
      v.scene.skybox = Skybox(v.sky);
      await addFjord(v.scene, v.surface);
      v.ship = Longship(v.surface);
      v.scene.add(v.ship.root);
      v.scene.add(
        Node(
          name: 'Hrafnsund',
          mesh: Mesh(PlaneGeometry(width: 1800, depth: 3000), v.water),
        )..addComponent(PlanarReflectorComponent(resolutionScale: .66)),
      );
      v.scene.add(v._wake.node);
      v.reset();
      v.tick(0, 0, 0);
      await v.scene.warmUp([RenderView(camera: v.camera)]);
      return v;
    } catch (_) {
      v.scene.dispose();
      rethrow;
    }
  }

  void setLens(int value) {
    lens = value;
    orbit = pitch = 0;
    zoom = 1;
  }

  void reset() {
    x = 10;
    z = -24;
    yaw = -.33;
    _phase = .9;
    _time = _rate = _lastFoam = 0;
    speed = targetSpeed = 1.97;
    paused = _returning = false;
    auto = _snap = true;
    lighting = 0;
    weather.setValues(1, 0, 0);
    setLens(0);
    _wake.trails.clear();
    for (int j = 0; j < 25; j++) {
      final t = j / 25;
      for (final s in sides) {
        _wake.add(
          _world(s * (.72 + t * 2.1), -6.7 - t * 13.6),
          yaw + s * .21,
          6.6 * t,
          7,
          drift: s * .035,
        );
      }
    }
  }

  Vector3 _world(double dx, double dz) => Vector3(
    x + dx * cos(yaw) + dz * sin(yaw),
    0,
    z - dx * sin(yaw) + dz * cos(yaw),
  );

  bool _clear(double nx, double nz, double angle) {
    for (final q in [-8.75, -4.0, 0.0, 4.0, 9.56]) {
      final a = nx + sin(angle) * q, b = nz + cos(angle) * q;
      if (b < -150 ||
          b > 777 ||
          a > coast(b, 1) - 5.1 ||
          a < coast(b, -1) + 5.1) {
        return false;
      }
    }
    return true;
  }

  void _sail(double dt, double turn, double throttle) {
    targetSpeed = (targetSpeed + throttle * dt * 1.27).clamp(0, 4.25);
    speed = mix(speed, targetSpeed, 1 - exp(-1.8 * dt));
    if (auto) {
      if (z > 746) _returning = true;
      if (z < -121) _returning = false;
      final aim = _returning ? -24.0 : 24.0;
      final delta = atan2(channel(z + aim) - x, aim) - yaw;
      turn = (atan2(sin(delta), cos(delta)) * 2.4).clamp(-1, 1);
    }
    _rate = mix(_rate, turn * (.25 + .035 * speed), 1 - exp(-dt * 2.7));
    final angle = yaw + _rate * dt;
    final nx = x + sin(angle) * speed * dt, nz = z + cos(angle) * speed * dt;
    if (_clear(nx, nz, angle)) {
      x = nx;
      z = nz;
      yaw = angle;
    } else {
      speed = max(0, speed - dt * 5);
      if (_clear(x, z, angle)) yaw = angle;
    }
    _phase += dt * (.58 + speed * .3) * 1.56;
    ship.root.position = Vector3(
      x,
      .012 + .045 * sin(_time * .91) + .024 * sin(_time * 1.57),
      z,
    );
    ship.root.rotation = Quaternion.euler(
      yaw,
      .008 * sin(_time * .78) + .005 * sin(_time * 1.23),
      .011 * sin(_time * 1.07) + _rate * .052,
    );
    ship.update(_phase, (at) {
      if (dt > 0) _wake.add(at, yaw, 0, 2.7);
    });
    if (_time - _lastFoam > .14 && speed > .16) {
      _lastFoam = _time;
      for (final s in sides) {
        _wake.add(_world(.72 * s, -6.7), yaw + s * .21, 0, 7, drift: s * .32);
        _wake.add(_world(.7 * s, 7.18), yaw - s * .21, 0, 3.4);
      }
    }
    _wake.update(dt, weather.z);
    water.parameters.setVec4('keel', Vector4(x, z, sin(yaw), cos(yaw)));
  }

  void tick(double dt, double turn, double throttle) {
    if (!paused) {
      _time += dt;
      _sail(dt, turn, throttle);
    }
    for (int i = 0; i < 3; i++) {
      weather[i] = mix(weather[i], i == lighting ? 1 : 0, 1 - exp(-dt * 2.1));
    }
    for (final params in [
      surface.parameters,
      water.parameters,
      sky.parameters,
    ]) {
      params
        ..setFloat('time', _time)
        ..setVec3('weather', weather);
    }
    final angle =
        yaw + orbit + [-2.22, -2.19, -2.16 + .68 * sin(_time * .048)][lens];
    final tilt = (pitch + [.195, .26, .21 + .078 * sin(_time * .055)][lens])
        .clamp(.042, 1.33);
    final distance =
        (lens == 2 ? 25.3 : 21.8) *
        zoom *
        (aspect < 1 ? 1.34 / pow(aspect, .55) : 1);
    final eye = Vector3(
      x + sin(angle) * cos(tilt) * distance,
      1 + sin(tilt) * distance,
      z + cos(angle) * cos(tilt) * distance,
    );
    final s = eye.x > channel(eye.z) ? 1.0 : -1.0;
    eye.y = max(
      eye.y,
      elevation((eye.x - coast(eye.z, s)) * s, eye.z, s) + 1.8,
    );
    final target = _world(0, aspect < 1 ? .45 : 3.4)..y = 3.64;
    final blend = _snap ? 1.0 : 1 - exp(-dt * 5.1);
    camera.position = camera.position + (eye - camera.position) * blend;
    camera.target = camera.target + (target - camera.target) * blend;
    _snap = false;
  }
}

class _Trail {
  _Trail(this.at, this.angle, this.age, this.life, this.drift);
  final Vector3 at;
  final double angle, life, drift;
  double age;
}

class _Wake {
  final trails = <_Trail>[];
  static const _limit = 220;
  final _xyz = Float32List(12 * _limit),
      _uv = Float32List(8 * _limit),
      _colors = Float32List(16 * _limit),
      _normals = Float32List(12 * _limit);
  final _indices = Uint32List(6 * _limit);
  late final MeshGeometry _geometry;
  late final Node node;

  _Wake(PreprocessedMaterial mat) {
    for (int i = 0; i < _limit; i++) {
      final k = i * 4;
      _indices.setAll(6 * i, [k, k + 1, k + 2, k, k + 2, k + 3]);
      _uv.setAll(8 * i, [0, 0, 1, 0, 1, 1, 0, 1]);
      for (int j = k; j < k + 4; j++) {
        _normals[j * 3 + 1] = 1;
      }
    }
    _geometry = MeshGeometry.fromArrays(
      positions: Float32List.sublistView(_xyz, 0, 12),
      normals: Float32List.sublistView(_normals, 0, 12),
      indices: Uint32List.sublistView(_indices, 0, 6),
      storage: GeometryStorage.updatable,
      bounds: Aabb3.minMax(Vector3(-140, -1, -190), Vector3(140, 1, 810)),
    );
    node = Node(name: 'Wake and oar rings', mesh: Mesh(_geometry, mat));
  }

  void add(
    Vector3 at,
    double angle,
    double age,
    double life, {
    double drift = 0,
  }) {
    if (trails.length == _limit) trails.removeAt(0);
    trails.add(_Trail(at, angle, age, life, drift));
  }

  void update(double dt, double night) {
    trails.removeWhere((t) => (t.age += dt) > t.life);
    node.visible = trails.isNotEmpty;
    if (!node.visible) return;
    for (final (i, t) in trails.indexed) {
      final f = t.age / t.life;
      final oar = t.life < 3;
      final r = oar ? .25 + f * .75 : .47 + f * .8;
      final size = oar ? r : 1.06;
      final a = sin(t.angle), b = cos(t.angle);
      final drift = t.drift * t.age;
      for (int j = 0; j < 4; j++) {
        final k = i * 4 + j;
        final u = (_uv[2 * k] * 2 - 1) * r, v = (_uv[2 * k + 1] * 2 - 1) * size;
        _xyz[k * 3] = t.at.x + (u + drift) * b + v * a;
        _xyz[k * 3 + 1] = .033;
        _xyz[k * 3 + 2] = t.at.z - (u + drift) * a + v * b;
        _colors[k * 4] = .57;
        _colors[k * 4 + 1] = .78;
        _colors[k * 4 + 2] = .86;
        _colors[k * 4 + 3] = (1 - f) * (oar ? .49 : .097) * (1 - night * .74);
      }
    }
    final n = trails.length;
    _geometry.rebuild(
      positions: Float32List.sublistView(_xyz, 0, n * 12),
      normals: Float32List.sublistView(_normals, 0, n * 12),
      texCoords: Float32List.sublistView(_uv, 0, n * 8),
      colors: Float32List.sublistView(_colors, 0, n * 16),
      indices: Uint32List.sublistView(_indices, 0, n * 6),
    );
  }
}

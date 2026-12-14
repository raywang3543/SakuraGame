import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

import 'folds.dart';

const _dir = 'lib/paperCity';

class PaperCity {
  final scene = Scene();
  final view = BookView();
  late final FoldBook book;

  static Future<PaperCity> load() async {
    await Scene.initializeStaticResources();
    final model = PaperCity();
    try {
      await model._build();
      model.view.resize(const Size(1000, 600));
      await model.scene.warmUp([RenderView(camera: model.view.camera)]);
      return model;
    } catch (_) {
      model.scene.dispose();
      rethrow;
    }
  }

  Future<void> _build() async {
    final paper = await loadFmatMaterial('$_dir/cardstock.fmat');
    final ink = await Texture2D.fromAsset(
      '$_dir/assets/press.webp',
      sampling: const TextureSampling(maxMipmapLevels: 4),
    );
    paper.parameters.setTexture(
      'press',
      ink.gpuTexture,
      sampler: ink.sampledSampler,
    );
    scene
      ..toneMapping = ToneMappingMode.linear
      ..antiAliasingMode = AntiAliasingMode.msaa
      ..directionalLight = DirectionalLight(
        direction: Vector3(1, -2, -1).normalized(),
        castsShadow: true,
        shadowMapResolution: 2048,
        shadowCascadeCount: 1,
        shadowMaxDistance: 34,
        shadowSoftness: .055,
        shadowDepthBias: .003,
        shadowNormalBias: .009,
        shadowCasterFaces: ShadowCasterFaces.back,
      );

    final Map<String, dynamic> index = jsonDecode(
      await rootBundle.loadString('$_dir/assets/sheets.json'),
    );
    final data = await rootBundle.load('$_dir/assets/sheets.bin');
    final cuts = <String, MeshGeometry>{};
    // Planar buffers let repeated tree leaves and furniture share one upload.
    MeshGeometry geometry(List spec) {
      final int base = data.offsetInBytes + (spec[0] as int), n = spec[1];
      Float32List plane(int start, int width) =>
          Float32List.view(data.buffer, base + 4 * n * start, n * width);
      return MeshGeometry.fromArrays(
        positions: plane(0, 3),
        normals: plane(3, 3),
        colors: plane(6, 4),
        texCoords: plane(10, 2),
        indices: Uint32List.view(data.buffer, base + 48 * n, spec[2]),
        retainCpuData: false,
      );
    }

    Node cut(String key) => Node(
      name: key,
      mesh: Mesh(cuts.putIfAbsent(key, () => geometry(index[key])), paper),
    );
    book = FoldBook(cut);
    scene
      ..add(cut('desk')..shadowCastingMode = ShadowCastingMode.off)
      ..add(book.root);
  }
}

/// The tab hit target uses the same orthographic basis as the artwork. Keep
/// the entire path in frame so dragging never changes the camera magnification.
class BookView {
  final camera = OrthographicCamera(
    projection: OrthographicProjection(near: .1, far: 85),
  );
  Size _size = Size.zero;
  bool _portrait = false;
  double _yaw = 0, _pitch = 0;
  late Offset _zero, rail;
  late double _pixels;

  void resize(Size size) {
    if (size == _size || size.isEmpty) return;
    final portrait = size.width < 660 && size.height > size.width;
    if (_portrait != portrait) {
      _portrait = portrait;
      _yaw = _pitch = 0;
    }
    _size = size;
    _fit();
  }

  void reset() {
    _yaw = _pitch = 0;
    if (!_size.isEmpty) _fit();
  }

  void orbit(Offset delta) {
    _yaw = (_yaw - delta.dx * .0045).clamp(-.48, .43);
    _pitch = (_pitch + delta.dy * .003).clamp(-.14, .18);
    _fit();
  }

  Offset grip(double p) => _zero + rail * p;
  double pullDelta(Offset delta) =>
      (delta.dx * rail.dx + delta.dy * rail.dy) / rail.distanceSquared;

  Rect tabBounds(double p) => Rect.fromCenter(
    center: grip(p),
    width: math.max(56, 1.7 * _pixels),
    height: math.max(50, 1.08 * _pixels),
  );

  void _fit() {
    final yaw = (_portrait ? -.77 : .385) + _yaw;
    final pitch = (_portrait ? .79 : .51) + _pitch;
    final arm = Vector3(
      math.sin(yaw) * math.cos(pitch),
      math.sin(pitch),
      math.cos(yaw) * math.cos(pitch),
    );
    final right = Vector3(math.cos(yaw), 0, -math.sin(yaw));
    final up = arm.cross(right);
    double l = double.infinity, r = -l, b = l, t = r;
    for (final v in [
      for (final x in [-6.6, 6.6])
        for (final z in [-3.93, 3.93]) Vector3(x, 0, z),
      Vector3(9.51, .35, railZ),
      Vector3(3.1, 5.49, -1.74),
      Vector3(-4.48, 3.74, -1.12),
      Vector3(-5.44, 2.8, -1.61),
    ]) {
      final u = right.dot(v), y = up.dot(v);
      l = math.min(l, u);
      r = math.max(r, u);
      b = math.min(b, y);
      t = math.max(t, y);
    }
    final w = _size.width, h = _size.height;
    _pixels = math.min(
      w * (_portrait ? .94 : .845) / (r - l),
      h * (_portrait ? .69 : .82) / (t - b),
    );
    final cx = (l + r) / 2 - (_portrait ? 0 : .026 * w / _pixels);
    final cy = (b + t) / 2 + (_portrait ? .044 : .055) * h / _pixels;
    camera.target = right * cx + up * cy;
    camera.position = camera.target + arm * 20;
    camera.projection.size = OrthographicSize.height(h / _pixels);
    final hole = Vector3(railStart + .19, railY + .057, railZ);
    _zero = Offset(
      w / 2 + (right.dot(hole) - cx) * _pixels,
      h / 2 - (up.dot(hole) - cy) * _pixels,
    );
    rail = Offset(right.x, -up.x) * (travel * _pixels);
  }
}

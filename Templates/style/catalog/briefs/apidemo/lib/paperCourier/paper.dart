import 'dart:math';

import 'package:flutter_scene/gpu.dart' as gpu;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

/// X, Z, half width, half depth, top Y. Box bases are on the ground.
typedef PaperBox = (double, double, double, double, double);

enum PaperSurface { board, actor, sky, glass }

/// Shared by the print atlases in one scene. No dependency on the demo map.
class PaperRenderer {
  PaperRenderer._(this._shader, this._lighting);

  final gpu.Shader _shader;
  final List<double> _lighting;
  final _materials = <(PaperSurface, Object), ShaderMaterial>{};

  static Future<PaperRenderer> load({
    List<PaperBox> boxes = const [],
    bool mirrorX = false,
    double grain = 1,
    (double, double, double) sun = (12, 18, 8),
  }) async {
    if (boxes.length > 18 || sun.$2 <= 0) {
      throw ArgumentError(
        'Expected at most 18 boxes and light above the ground',
      );
    }
    final key = await gpu.resolveShaderBundleKey('paper_courier');
    final shader = (await gpu.loadShaderLibraryAsync(key))?['PressFragment'];
    if (shader == null) throw StateError('Missing PressFragment in $key');
    return PaperRenderer._(shader, [
      0,
      boxes.length.toDouble(),
      mirrorX ? -1 : 1,
      grain,
      sun.$1,
      sun.$2,
      sun.$3,
      1,
      ...List.filled(8, 0.0),
      for (final (x, z, w, d, h) in boxes) ...[x, z, w, d, h, 0, 0, 0],
      ...List.filled((18 - boxes.length) * 8, 0.0),
    ]);
  }

  /// Create an instance without changing the source GLB or cloning its texture.
  Node instance(Node source, PaperSurface surface) {
    final primitive = source.mesh!.primitives.single;
    final ink =
        (primitive.material as PhysicallyBasedMaterial).baseColorTexture!;
    final mat = _materials.putIfAbsent(
      (surface, ink),
      () => ShaderMaterial(
        fragmentShader: _shader,
        isOpaqueOverride: surface != PaperSurface.glass,
      )..setTexture('print_texture', ink),
    );
    return Node(name: source.name, mesh: Mesh(primitive.geometry, mat));
  }

  /// Call after instancing and before warm-up. Omit [foot] for scene-only use.
  void update({Vector3? foot, double yaw = 0, bool enabled = true}) {
    _lighting[7] = enabled ? 1 : 0;
    _lighting.setRange(8, 14, [
      foot?.x ?? 0.0,
      foot?.y ?? 0.0,
      foot?.z ?? 0.0,
      foot == null ? 0.0 : 1.0,
      cos(yaw),
      -sin(yaw),
    ]);
    for (final entry in _materials.entries) {
      _lighting[0] = entry.key.$1.index.toDouble();
      entry.value.setUniformBlockFromFloats('Paper', _lighting);
    }
  }
}

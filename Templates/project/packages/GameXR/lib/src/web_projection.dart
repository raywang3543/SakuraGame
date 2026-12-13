import 'package:kinetic_engine_3d/engine_3d.dart';
import 'package:vector_math/vector_math.dart';

/// Convert a WebXR eye's right-handed OpenGL matrix to Flutter Scene's
/// positive-forward, zero-to-one clip depth. Preserve asymmetric lens offsets.
final class XRWebProjection extends CameraProjection {
  XRWebProjection(Matrix4 device) : _matrix = device.clone() {
    for (var row = 0; row < 4; row++) {
      _matrix[8 + row] = -_matrix[8 + row];
    }
    for (var i = 2; i < 16; i += 4) {
      _matrix[i] = (_matrix[i] + _matrix[i + 1]) / 2;
    }
  }
  final Matrix4 _matrix;

  @override
  Matrix4 getProjectionMatrix(double aspectRatio, {Vector2? jitter}) {
    final result = _matrix.clone();
    if (jitter != null) {
      result[8] += jitter.x;
      result[9] += jitter.y;
    }
    return result;
  }
}

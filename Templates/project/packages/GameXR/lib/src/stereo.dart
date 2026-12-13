import 'dart:math' as math;
import 'dart:ui';

import 'package:kinetic_engine_3d/engine_3d.dart';
import 'package:vector_math/vector_math.dart';

import 'frame.dart';

/// Parallel eye axes with asymmetric frusta. No toe-in or vertical disparity.
final class XRStereo {
  XRStereo({
    this.ipd = .064,
    this.convergence = 2,
    this.fovY = math.pi / 2,
    this.near = .05,
    this.far = 1000,
  }) {
    if (!ipd.isFinite || ipd <= 0) throw ArgumentError.value(ipd, 'ipd');
    if (!(fovY > 0 && fovY < math.pi)) throw ArgumentError.value(fovY, 'fovY');
    if (!(near > 0 && far > near && far.isFinite)) {
      throw ArgumentError('Expected 0 < near < far, both finite.');
    }
    if (!(convergence > near)) {
      throw ArgumentError.value(convergence, 'convergence');
    }
  }

  final double ipd;

  /// Distance to zero parallax. Use infinity for symmetric frusta.
  final double convergence;
  final double fovY;
  final double near;
  final double far;

  List<RenderView> views(XRPose head) {
    final basis = head.rotation.asRotationMatrix();
    final right = basis.getColumn(0);
    final up = basis.getColumn(1);
    final forward = basis.getColumn(2);
    return [
      for (final sign in [-1, 1])
        RenderView(
          camera: XREyeCamera(
            head.position + right * (sign * ipd / 2),
            forward,
            up,
            _EyeProjection(this, sign * ipd / 2),
          ),
          viewport: Rect.fromLTWH(sign < 0 ? 0 : .5, 0, .5, 1),
        ),
    ];
  }
}

final class _EyeProjection extends PerspectiveProjection {
  _EyeProjection(XRStereo rig, double offset)
    : shift = offset / rig.convergence,
      super(fovRadiansY: rig.fovY, near: rig.near, far: rig.far);
  final double shift;

  @override
  Matrix4 getProjectionMatrix(double aspectRatio, {Vector2? jitter}) {
    final m = super.getProjectionMatrix(aspectRatio, jitter: jitter);
    m[8] += shift * m[0];
    return m;
  }
}

/// A camera with a calibrated lens, shared by stereo and headset rendering.
final class XREyeCamera extends Camera {
  XREyeCamera(Vector3 eye, Vector3 direction, Vector3 up, this.lens)
    : _view = PerspectiveCamera(position: eye, target: eye + direction, up: up);

  final PerspectiveCamera _view;
  @override
  Vector3 get position => _view.position;
  @override
  Vector3 get forward => _view.forward;
  @override
  Vector3 get up => _view.up;
  @override
  Matrix4 getViewMatrix() => _view.getViewMatrix();
  final CameraProjection lens;
  @override
  CameraProjection get projection => lens;
}

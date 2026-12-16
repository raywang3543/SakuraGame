import 'dart:math';

double _angle(double a) => atan2(sin(a), cos(a));

/// Use cameraYaw for distant actors. Leave null to inspect a fixed model.
double paperYaw(double yaw, double fold, {double? cameraYaw}) {
  var rest = yaw;
  if (cameraYaw != null) {
    final rel = _angle(yaw - cameraYaw);
    final face = cos(rel) < 0 ? pi : 0.0;
    rest = cameraYaw + face + .31 * sin(rel - face);
  }
  return rest + _angle(yaw + pi / 2 - rest) * fold;
}

/// An interruptible turn. Keep linear progress separate from the eased pose.
class FoldMotion {
  double _progress = 0;
  double get value => _progress * _progress * (3 - 2 * _progress);
  void advance(double dt, {required bool folded}) {
    _progress = (_progress + (folded ? dt / .10 : -dt / .16)).clamp(0.0, 1.0);
  }
}

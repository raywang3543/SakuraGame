import 'dart:js_interop';
import 'dart:math' as math;

import 'package:vector_math/vector_math.dart';

@JS('screen.orientation')
external _Orientation? get _orientation;

extension type _Orientation(JSObject _) implements JSObject {
  external int get angle;
}

@JS('window.orientation')
external int? get _legacyAngle;

// Browser sensor events are relative to the device's natural orientation.
Quaternion displayRotation(Quaternion rotation) {
  final angle = _orientation?.angle ?? _legacyAngle ?? 0;
  if (angle == 0) return rotation;
  return rotation *
      Quaternion.axisAngle(Vector3(0, 0, 1), -angle * math.pi / 180);
}

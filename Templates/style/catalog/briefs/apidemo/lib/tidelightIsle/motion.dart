import 'dart:math';

import 'package:vector_math/vector_math.dart' show Quaternion, Vector3;

Quaternion rotX(double a) => Quaternion.axisAngle(Vector3(1, 0, 0), a);
Quaternion rotY(double a) => Quaternion.axisAngle(Vector3(0, 1, 0), a);
Quaternion rotZ(double a) => Quaternion.axisAngle(Vector3(0, 0, 1), a);

// Pose and tangent come from the same orbit, including the slow change
// in its radius. Trail samples use this function at earlier times.
(Vector3, Quaternion) whalePose(double t) {
  final phase = t * .135 + .03, wave = sin(phase), crest = cos(phase);
  final a = t * .047 + 2.85 - .275 * wave, r = 1 + .17 * wave;
  final dr = .17 * .135 * crest, da = .047 - .275 * .135 * crest;
  final vx = 17.7 * (dr * cos(a) - r * sin(a) * da);
  final vz = 14.1 * (dr * sin(a) + r * cos(a) * da);
  final vy = .8775 * cos(phase + .84);
  final pos = Vector3(
    17.7 * r * cos(a),
    -2.1 + 6.5 * sin(phase + .84),
    14.1 * r * sin(a) - 1.87,
  );
  return (
    pos,
    rotY(atan2(-vz, vx)) *
        rotZ(.73 * atan2(vy, sqrt(vx * vx + vz * vz))) *
        rotX(.43 + .16 * sin(t * .12)),
  );
}

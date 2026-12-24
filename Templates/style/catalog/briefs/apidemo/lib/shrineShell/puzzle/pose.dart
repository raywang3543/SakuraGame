import 'dart:math';
import 'dart:ui' show Offset;

import 'package:vector_math/vector_math.dart' show Matrix4;

import 'geometry.dart';

class Pose {
  final V pivot;
  Offset at;
  double yaw, pitch;
  Pose(this.pivot, this.at, this.yaw, this.pitch);
  Pose copy() => Pose(pivot, at, yaw, pitch);
  Offset project(V p) {
    final x = p.x - pivot.x, y = p.y - pivot.y, z = p.z - pivot.z;
    return at +
        Offset(
          x * cos(yaw) + z * sin(yaw),
          -y * cos(pitch) + (z * cos(yaw) - x * sin(yaw)) * sin(pitch),
        );
  }

  Matrix4 matrix(double layer, [V? offset]) =>
      Matrix4.translationValues(at.dx, -at.dy, layer)
        ..rotateX(pitch)
        ..rotateY(yaw)
        ..translateByVector3(offset == null ? -pivot : offset - pivot);

  Pose blend(Pose other, V seam, double f) {
    final pose = copy()
      ..yaw += atan2(sin(other.yaw - yaw), cos(other.yaw - yaw)) * f
      ..pitch += atan2(sin(other.pitch - pitch), cos(other.pitch - pitch)) * f;
    pose.at +=
        Offset.lerp(project(seam), other.project(seam), f)! -
        pose.project(seam);
    return pose;
  }
}

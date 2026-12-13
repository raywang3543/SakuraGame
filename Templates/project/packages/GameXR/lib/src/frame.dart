import 'package:vector_math/vector_math.dart';

enum XRMode { vr, ar, mr }

/// Rigid pose in Flutter Scene coordinates. One unit is one metre.
/// X points right, Y up, and an unrotated viewer looks down positive Z.
final class XRPose {
  XRPose({Vector3? position, Quaternion? rotation})
    : _position = position?.clone() ?? Vector3.zero(),
      _rotation = rotation?.clone() ?? Quaternion.identity() {
    if (!_position.length2.isFinite) {
      throw ArgumentError.value(position, 'position');
    }
    if (!_rotation.length2.isFinite || _rotation.length2 < 1e-12) {
      throw ArgumentError.value(rotation, 'rotation');
    }
    _rotation.normalize();
  }

  /// Reflect the Z axis of a right-handed, negative-Z-forward device pose.
  factory XRPose.fromDevice(Vector3 position, Quaternion rotation) => XRPose(
    position: Vector3(position.x, position.y, -position.z),
    rotation: Quaternion(-rotation.x, -rotation.y, rotation.z, rotation.w),
  );

  final Vector3 _position;
  final Quaternion _rotation;
  Vector3 get position => _position.clone();
  Quaternion get rotation => _rotation.clone();
  Vector3 get right => _rotation.asRotationMatrix().getColumn(0);
  Vector3 get up => _rotation.asRotationMatrix().getColumn(1);
  Vector3 get forward => _rotation.asRotationMatrix().getColumn(2);
  Ray get ray => Ray.originDirection(position, forward);

  XRPose transform(XRPose local) => XRPose(
    position:
        _position + _rotation.asRotationMatrix().transform(local.position),
    rotation: _rotation * local._rotation,
  );

  XRPose get inverse {
    final q = _rotation.conjugated();
    return XRPose(
      position: q.asRotationMatrix().transform(-_position),
      rotation: q,
    );
  }
}

/// Tracked controller, pointing hand or touchscreen. Joint names follow WebXR.
final class XRInput {
  XRInput({
    required this.aim,
    this.grip,
    this.selecting = false,
    this.handedness = 'none',
    Map<String, XRPose> joints = const {},
  }) : joints = Map.unmodifiable(joints);

  final XRPose aim;
  final XRPose? grip;
  final bool selecting;
  final String handedness;
  final Map<String, XRPose> joints;
}

/// One coherent tracking sample shared between simulation and all eyes.
final class XRFrame {
  XRFrame({
    required this.head,
    Iterable<XRInput> inputs = const [],
    Iterable<XRPose> hits = const [],
    Map<String, XRPose> anchors = const {},
  }) : inputs = List.unmodifiable(inputs),
       hits = List.unmodifiable(hits),
       anchors = Map.unmodifiable(anchors);

  final XRPose head;
  final List<XRInput> inputs;

  /// Real-world hit-test results, nearest first when supplied by the device.
  final List<XRPose> hits;

  /// Poses of currently tracked reference spaces, keyed by application ID.
  final Map<String, XRPose> anchors;
}

typedef XRFrameCallback = void Function(
  XRFrame frame,
  Duration elapsed,
  double dt,
);

import 'dart:async';

import 'package:flutter_rotation_sensor/flutter_rotation_sensor.dart' as sensor;
import 'package:vector_math/vector_math.dart';

import 'display.dart' if (dart.library.js_interop) 'display_web.dart';
import 'frame.dart';

/// Inline tracking adapters. Each listen must own a cancellable subscription.
/// A backend must explicitly opt into AR/MR, including its camera presentation.
abstract interface class XRBackend {
  bool supports(XRMode mode);
  Stream<XRFrame> frames(XRMode mode);
}

/// Use a fresh stream on each resume, e.g. a platform bridge or replay.
final class XRStreamBackend implements XRBackend {
  const XRStreamBackend(this.open, {this.modes = const {XRMode.vr}});
  final Stream<XRFrame> Function(XRMode mode) open;
  final Set<XRMode> modes;
  @override
  bool supports(XRMode mode) => modes.contains(mode);
  @override
  Stream<XRFrame> frames(XRMode mode) => open(mode);
}

/// Mobile 3DoF. The first reading defines forward. No camera is opened.
final class XRMobileVR implements XRBackend {
  XRMobileVR({this.origin, this.orientations});
  final XRPose? origin;
  final Stream<Quaternion> Function()? orientations;
  Quaternion? _reference;

  /// Call directly from a user gesture on browsers requiring permission.
  static Future<bool> requestPermission() async {
    if (!sensor.RotationSensor.isPlatformSupported) return false;
    if (!sensor.RotationSensor.shouldRequestPermission) return true;
    return await sensor.RotationSensor.requestPermission() == .granted;
  }

  void recenter() => _reference = null;

  @override
  bool supports(XRMode mode) =>
      mode == XRMode.vr &&
      (orientations != null || sensor.RotationSensor.isPlatformSupported);

  @override
  Stream<XRFrame> frames(XRMode mode) {
    if (!supports(mode)) {
      throw UnsupportedError('Mobile VR unavailable for $mode');
    }
    return (orientations?.call() ?? _readings()).map((rotation) {
      final current = XRPose.fromDevice(Vector3.zero(), rotation).rotation;
      _reference ??= current.conjugated();
      final local = XRPose(rotation: _reference! * current);
      return XRFrame(head: origin?.transform(local) ?? local);
    });
  }

  // RotationSensor shares the sampling interval across subscribers. Restore
  // only our own setting after the last XR listener, preserving faster rates.
  static int _listeners = 0;
  static Duration? _previous;
  static Stream<Quaternion> _readings() async* {
    const game = sensor.SensorInterval.gameInterval;
    try {
      if (_listeners++ == 0 && sensor.RotationSensor.samplingPeriod > game) {
        _previous = sensor.RotationSensor.samplingPeriod;
        sensor.RotationSensor.samplingPeriod = game;
      }
      yield* sensor.RotationSensor.orientationStream.map((event) {
        final q = event.quaternion;
        return displayRotation(Quaternion(q.x, q.y, q.z, q.w));
      });
    } finally {
      if (--_listeners == 0 && _previous != null) {
        if (sensor.RotationSensor.samplingPeriod == game) {
          sensor.RotationSensor.samplingPeriod = _previous!;
        }
        _previous = null;
      }
    }
  }
}

/// Owns one tracking subscription. Pausing invalidates the last sample.
final class XRSession {
  XRSession(this.backend, this.mode);
  final XRBackend backend;
  final XRMode mode;
  StreamSubscription<XRFrame>? _subscription;
  Timer? _firstSample;
  XRFrame? _latest;
  XRFrame? get latest => _latest;
  int _generation = 0;
  bool _disposed = false;
  Future<void> _stopping = Future.value();

  Future<void> start({
    required void Function(Object) onError,
    void Function()? onReady,
  }) async {
    if (_disposed) throw StateError('XRSession disposed');
    final generation = ++_generation;
    final stopped = _cancel();
    void fail(Object error) {
      if (_generation != generation) return;
      unawaited(pause());
      onError(error);
    }

    try {
      await stopped;
      if (_generation != generation) return;
      if (!backend.supports(mode)) {
        throw UnsupportedError('Unsupported XR mode: $mode');
      }
      final stream = backend.frames(mode);
      _firstSample = Timer(
        const Duration(seconds: 5),
        () => fail(
          TimeoutException(
            'No XR pose received. Check device support and motion permission.',
          ),
        ),
      );
      _subscription = stream.listen(
        (frame) {
          if (_generation != generation) return;
          final first = _latest == null;
          _latest = frame;
          if (first) {
            _firstSample?.cancel();
            onReady?.call();
          }
        },
        onError: fail,
        onDone: () => fail(StateError('XR tracking stopped')),
        cancelOnError: true,
      );
    } catch (error) {
      fail(error);
    }
  }

  Future<void> _cancel() {
    _firstSample?.cancel();
    final old = _subscription;
    _subscription = null;
    _latest = null;
    if (old != null) _stopping = old.cancel();
    return _stopping;
  }

  Future<void> pause() {
    _generation++;
    return _cancel();
  }

  Future<void> dispose() {
    _disposed = true;
    return pause();
  }
}

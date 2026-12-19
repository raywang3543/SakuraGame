import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:kinetic_engine_3d/engine_3d.dart';
import 'package:vector_math/vector_math.dart';
import 'package:web/web.dart' as web;

import 'frame.dart';
import 'stereo.dart';
import 'web_layer.dart';
import 'web_projection.dart';

@JS('navigator.xr')
external _System? get _xr;

extension type _System(JSObject _) implements JSObject {
  external JSPromise<JSBoolean> isSessionSupported(String mode);
  external JSPromise<_Session> requestSession(String mode, JSObject options);
}

extension type _Session(JSObject _) implements web.EventTarget {
  external JSPromise<web.XRReferenceSpace> requestReferenceSpace(String type);
  external JSPromise<_Source> requestHitTestSource(JSObject options);
  external void updateRenderState(JSObject options);
  external int requestAnimationFrame(JSFunction callback);
  external JSPromise<JSAny?> end();
  external _Inputs get inputSources;
  external JSArray<JSString>? get enabledFeatures;
  external String get visibilityState;
  external String get environmentBlendMode;
}

// XRInputSourceArray is an indexed Web IDL collection, not a JS Array.
extension type _Inputs(JSObject _) implements JSObject {
  external int get length;
  external web.XRInputSource operator [](int index);
}

extension type _Frame(JSObject _) implements JSObject {
  external web.XRViewerPose? getViewerPose(web.XRReferenceSpace space);
  external web.XRPose? getPose(web.XRSpace space, web.XRReferenceSpace base);
  external JSArray<_Hit> getHitTestResults(_Source source);
  external web.XRJointPose? getJointPose(
    web.XRJointSpace space,
    web.XRReferenceSpace base,
  );
}

extension type _View(JSObject _) implements JSObject {
  external web.XRRigidTransform get transform;
  external JSFloat32Array get projectionMatrix;
}

extension type _Source(JSObject _) implements JSObject {
  external void cancel();
}

extension type _Hit(JSObject _) implements JSObject {
  external web.XRPose? getPose(web.XRReferenceSpace base);
  external JSPromise<_Anchor> createAnchor();
}

extension type _Anchor(JSObject _) implements JSObject {
  external web.XRSpace get anchorSpace;
  external void delete();
}

XRPose _pose(web.XRRigidTransform t) {
  final p = t.position;
  final q = t.orientation;
  return XRPose.fromDevice(
    Vector3(p.x, p.y, p.z),
    Quaternion(q.x, q.y, q.z, q.w),
  );
}

String _mode(XRMode mode) =>
    mode == XRMode.vr ? 'immersive-vr' : 'immersive-ar';

/// WebXR owns the frame clock. Pass an initialized, unmounted scene and
/// dispose it after [done]. Never tick it from SceneHost at the same time.
final class XRWebSession {
  XRWebSession._(this._session, this._scene, this._onFrame);

  final _Session _session;
  final Scene _scene;
  final XRFrameCallback _onFrame;
  final _done = Completer<void>();
  Future<void> get done => _done.future;
  late final web.XRReferenceSpace _space;
  XRPresenter? _presenter;
  _Source? _source;
  final _anchors = <String, _Anchor>{};
  final _hits = <_Hit>[];
  final _selected = <web.XRInputSource>{};
  final _pending = <String, Object>{};
  double? _last;
  Duration _elapsed = Duration.zero;
  late final JSFunction _callback = _render.toJS;
  late final JSFunction _end = ((web.Event _) => _finish()).toJS;
  late final JSFunction _press = ((web.XRInputSourceEvent e) {
    _selected.add(e.inputSource);
  }).toJS;
  late final JSFunction _release = ((web.XRInputSourceEvent e) {
    _selected.remove(e.inputSource);
  }).toJS;

  static Future<bool> supported(XRMode mode) async {
    final xr = _xr;
    if (xr == null) return false;
    return (await xr.isSessionSupported(_mode(mode)).toDart).toDart;
  }

  /// Invoke directly in a click/tap handler, after Scene initialization.
  /// MR requires real-world hit testing. AR requests it when available.
  static Future<XRWebSession> start({
    required XRMode mode,
    required Scene scene,
    required XRFrameCallback onFrame,
  }) async {
    final xr = _xr;
    if (xr == null) throw UnsupportedError('WebXR unavailable');
    if (!Scene.isReadyToRender || scene.isDisposed) {
      throw StateError('Initialize the scene before requesting WebXR');
    }
    final session = await xr
        .requestSession(
          _mode(mode),
          {
                'requiredFeatures': [
                  'local',
                  if (mode == XRMode.mr) 'hit-test',
                ],
                'optionalFeatures': [
                  'hand-tracking',
                  if (mode == XRMode.ar) 'hit-test',
                  if (mode != XRMode.vr) 'anchors',
                ],
              }.jsify()!
              as JSObject,
        )
        .toDart;
    final host = XRWebSession._(session, scene, onFrame);
    session.addEventListener('end', host._end);
    try {
      if (mode != XRMode.vr && session.environmentBlendMode == 'opaque') {
        throw UnsupportedError('No transparent or passthrough presentation');
      }
      host._space = await session.requestReferenceSpace('local').toDart;
      if (mode == XRMode.mr || host._enabled('hit-test')) {
        final viewer = await session.requestReferenceSpace('viewer').toDart;
        host._source = await session
            .requestHitTestSource(JSObject()..setProperty('space'.toJS, viewer))
            .toDart;
      }
      final presenter = await XRPresenter.create(session);
      if (host._done.isCompleted) {
        presenter.dispose();
        throw StateError('Session ended during setup');
      }
      host._presenter = presenter;
      session.updateRenderState(
        JSObject()..setProperty('baseLayer'.toJS, presenter.layer),
      );
      session.addEventListener('selectstart', host._press);
      session.addEventListener('selectend', host._release);
      session.requestAnimationFrame(host._callback);
      return host;
    } catch (_) {
      await host.stop();
      rethrow;
    }
  }

  bool _enabled(String feature) =>
      _session.enabledFeatures?.toDart.any((e) => e.toDart == feature) ?? false;
  bool get supportsAnchors => _enabled('anchors');

  /// Call within onFrame for an index into that sample's hits.
  Future<void> anchor(String id, int hitIndex) async {
    if (!supportsAnchors) throw UnsupportedError('WebXR anchors unavailable');
    final hit = _hits[hitIndex];
    final request = _pending[id] = Object();
    try {
      final anchor = await hit.createAnchor().toDart;
      if (_pending[id] != request) {
        anchor.delete();
        return;
      }
      _anchors.remove(id)?.delete();
      _anchors[id] = anchor;
    } finally {
      if (_pending[id] == request) _pending.remove(id);
    }
  }

  void removeAnchor(String id) {
    _pending.remove(id);
    _anchors.remove(id)?.delete();
  }

  Iterable<XRInput> _inputs(_Frame frame) sync* {
    final sources = _session.inputSources;
    for (var i = 0; i < sources.length; i++) {
      final source = sources[i];
      final aim = frame.getPose(source.targetRaySpace, _space);
      if (aim == null) continue;
      final grip = source.gripSpace;
      final hand = source.hand;
      final joints = <String, XRPose>{};
      if (hand != null) {
        hand.callMethod<JSAny?>(
          'forEach'.toJS,
          ((web.XRJointSpace joint) {
            final p = frame.getJointPose(joint, _space);
            if (p != null) joints[joint.jointName] = _pose(p.transform);
          }).toJS,
        );
      }
      yield XRInput(
        aim: _pose(aim.transform),
        grip: grip == null ? null : _tracked(frame, grip),
        handedness: source.handedness,
        selecting: _selected.contains(source),
        joints: joints,
      );
    }
  }

  XRPose? _tracked(_Frame frame, web.XRSpace space) {
    final p = frame.getPose(space, _space);
    return p == null ? null : _pose(p.transform);
  }

  void _render(double time, _Frame frame) {
    if (_done.isCompleted) return;
    try {
      final viewer = frame.getViewerPose(_space);
      if (_session.visibilityState == 'visible' && viewer != null) {
        final dt = ((time - (_last ?? time)) / 1000).clamp(0.0, .05);
        _last = time;
        _elapsed += Duration(microseconds: (dt * 1e6).round());
        final hits = <XRPose>[];
        if (_source case final source?) {
          for (final hit in frame.getHitTestResults(source).toDart) {
            final p = hit.getPose(_space);
            if (p == null) continue;
            _hits.add(hit);
            hits.add(_pose(p.transform));
          }
        }
        final sample = XRFrame(
          head: _pose(viewer.transform),
          inputs: _inputs(frame),
          hits: hits,
          anchors: {
            for (final entry in _anchors.entries)
              entry.key: ?_tracked(frame, entry.value.anchorSpace),
          },
        );
        _onFrame(sample, _elapsed, dt);
        if (_done.isCompleted) return;
        final presenter = _presenter!;
        final eyes = <Eye>[];
        for (final raw in viewer.views.toDart) {
          final view = _View(raw);
          final viewport = presenter.layer.getViewport(raw);
          if (viewport == null) continue;
          final pose = _pose(view.transform);
          final lens = XRWebProjection(
            Matrix4.fromFloat32List(view.projectionMatrix.toDart),
          );
          eyes.add((
            camera: XREyeCamera(pose.position, pose.forward, pose.up, lens),
            viewport: viewport,
          ));
        }
        if (eyes.isNotEmpty) presenter.draw(_scene, eyes);
      } else {
        _last = null;
      }
      _session.requestAnimationFrame(_callback);
    } catch (error, stack) {
      _finish(error, stack);
      unawaited(_session.end().toDart);
    } finally {
      _hits.clear();
    }
  }

  Future<void> stop() async {
    if (_done.isCompleted) return;
    _finish();
    await _session.end().toDart;
  }

  void _finish([Object? error, StackTrace? stack]) {
    if (_done.isCompleted) return;
    _session.removeEventListener('end', _end);
    _session.removeEventListener('selectstart', _press);
    _session.removeEventListener('selectend', _release);
    _pending.clear();
    _source?.cancel();
    for (final anchor in _anchors.values) {
      anchor.delete();
    }
    _anchors.clear();
    _selected.clear();
    _presenter?.dispose();
    if (error == null) {
      _done.complete();
    } else {
      _done.completeError(error, stack);
    }
  }
}

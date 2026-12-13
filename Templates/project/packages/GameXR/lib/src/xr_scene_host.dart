import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

import 'frame.dart';
import 'stereo.dart';
import 'tracking.dart';

/// Flutter-surface XR. For a headset compositor use the WebXR entry point.
class XRSceneHost extends StatefulWidget {
  const XRSceneHost({
    super.key,
    required this.createScene,
    this.backend,
    this.mode = XRMode.vr,
    this.stereo,
    this.views,
    this.sceneKey,
    this.prepareScene,
    this.releaseScene,
    this.onFrame,
    this.onTick,
    this.running = true,
    this.maxFrameRate,
    this.loadingBuilder,
    this.errorBuilder,
    this.viewBuilder,
  });

  final Scene Function() createScene;
  final XRBackend? backend;
  final XRMode mode;
  final XRStereo? stereo;

  /// Supply device-calibrated views for inline AR/MR.
  final List<RenderView> Function(XRFrame)? views;
  final Object? sceneKey;
  final FutureOr<void> Function(Scene)? prepareScene;
  final void Function(Scene)? releaseScene;
  final XRFrameCallback? onFrame;
  final SceneTickCallback? onTick;
  final bool running;
  final double? maxFrameRate;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext, Object)? errorBuilder;
  final Widget Function(BuildContext, Widget)? viewBuilder;

  @override
  State<XRSceneHost> createState() => _XRSceneHostState();
}

class _XRSceneHostState extends State<XRSceneHost> with WidgetsBindingObserver {
  final _mobile = XRMobileVR();
  final _stereo = XRStereo();
  late XRSession _session;
  XRFrame? _display;
  Object? _error;
  bool _listening = false;
  bool _foreground = true;
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _session = XRSession(widget.backend ?? _mobile, widget.mode);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didUpdateWidget(XRSceneHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((_error != null && widget.sceneKey != oldWidget.sceneKey) ||
        widget.backend != oldWidget.backend ||
        widget.mode != oldWidget.mode ||
        (widget.views == null) != (oldWidget.views == null)) {
      unawaited(_session.dispose());
      _session = XRSession(widget.backend ?? _mobile, widget.mode);
      _display = null;
      _error = null;
      _listening = false;
    }
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    setState(_sync);
  }

  void _sync() {
    final active = widget.running && _foreground && _enabled;
    if (_listening == active) return;
    _listening = active;
    if (!active) {
      unawaited(_session.pause());
      return;
    }
    if (widget.mode != XRMode.vr && widget.views == null) {
      _error = UnsupportedError('Inline AR/MR requires calibrated views');
      return;
    }
    _error = null;
    unawaited(
      _session.start(
        onReady: () => setState(() => _display = _session.latest),
        onError: (error) => setState(() => _error = error),
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_session.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) {
      return widget.errorBuilder?.call(context, error) ??
          Center(child: Text('XR: $error'));
    }
    if (_display == null) {
      return widget.loadingBuilder?.call(context) ?? const SizedBox.expand();
    }
    return SceneHost(
      sceneKey: widget.sceneKey,
      createScene: widget.createScene,
      prepareScene: widget.prepareScene,
      releaseScene: widget.releaseScene,
      running: _listening && _session.latest != null,
      maxFrameRate: widget.maxFrameRate,
      viewsBuilder: (_) {
        final frame = _display!;
        return widget.views?.call(frame) ??
            (widget.stereo ?? _stereo).views(frame.head);
      },
      onTick: (elapsed, dt) {
        final frame = _session.latest;
        if (frame == null) return;
        _display = frame;
        widget.onFrame?.call(frame, elapsed, dt);
        widget.onTick?.call(elapsed, dt);
      },
      loadingBuilder: widget.loadingBuilder,
      errorBuilder: widget.errorBuilder,
      viewBuilder: widget.viewBuilder,
    );
  }
}

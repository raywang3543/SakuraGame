import 'dart:async';

import 'package:material_ui/material_ui.dart' show TextButton;
import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';

/// Owns a scene, bounds simulation deltas and pauses rendering in background.
/// The host calls [createScene] once for each [sceneKey] or retry.
class SceneHost extends StatefulWidget {
  const SceneHost({
    super.key,
    required this.createScene,
    this.prepareScene,
    this.releaseScene,
    this.sceneKey,
    this.camera,
    this.viewsBuilder,
    this.onTick,
    this.webPresentation = ScenePresentation.flutterCanvas,
    this.maxFrameRate,
    this.adaptiveResolution = true,
    this.minRenderScale = 0.70,
    this.running = true,
    this.loadingBuilder,
    this.errorBuilder,
    this.viewBuilder,
  }) : assert(camera == null || viewsBuilder == null),
       assert(minRenderScale > 0 && minRenderScale <= 1),
       assert(
         maxFrameRate == null ||
             (maxFrameRate > 0 && maxFrameRate < double.infinity),
       );

  final Scene Function() createScene;

  /// Loads dependencies after GPU initialization and before revealing the view.
  final FutureOr<void> Function(Scene scene)? prepareScene;

  /// Releases application resources after nodes detach and before scene disposal.
  /// Each scene keeps the callback supplied when that scene was created.
  final void Function(Scene scene)? releaseScene;

  /// Change this value to replace the current scene or retry a failed load.
  final Object? sceneKey;
  final Camera? camera;

  /// Optional multi-view rendering. All views share the scene and one tick.
  /// Leave unset for the usual single-camera path.
  final SceneViewsBuilder? viewsBuilder;
  final SceneTickCallback? onTick;

  /// Forward the web presentation choice to SceneView.
  final ScenePresentation webPresentation;

  /// Optional render cap. By default the host does not skip refreshes to limit FPS.
  final double? maxFrameRate;

  /// Let Flutter Scene adjust the 3D target size independently of Flutter UI.
  /// The target is [maxFrameRate], or 60 when the view is uncapped.
  final bool adaptiveResolution;

  /// Minimum multiplier of Scene.renderScale, in (0, 1].
  final double minRenderScale;

  /// Applies the host's resolution policy before [prepareScene] and when the
  /// policy changes. Leaves the base scale, quality tier and lighting intact.
  void applyResolutionSettings(RenderQualitySettings quality) {
    quality.adaptive = adaptiveResolution;
    if (!adaptiveResolution) return;
    quality
      ..targetFrameRate = maxFrameRate ?? 60
      ..minRenderScale = minRenderScale
      ..maxRenderScale = 1
      ..adaptiveTiers = false
      ..adaptiveGlobalIllumination = false;
  }

  final bool running;
  final WidgetBuilder? loadingBuilder;
  final Widget Function(BuildContext, Object)? errorBuilder;

  /// Wraps the active SceneView while preserving the host's loading and retry UI.
  final Widget Function(BuildContext context, Widget view)? viewBuilder;

  @override
  State<SceneHost> createState() => _SceneHostState();
}

class _SceneHostState extends State<SceneHost> with WidgetsBindingObserver {
  Scene? _scene;
  void Function(Scene scene)? _releaseSceneResources;
  int _generation = 0;
  Object? _error;
  bool _ready = false;
  bool _foreground = true;

  void _onSceneTick(Duration elapsed, double delta) {
    widget.onTick?.call(elapsed, delta.clamp(0.0, 1 / 20));
  }

  @override
  void didUpdateWidget(SceneHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sceneKey != widget.sceneKey) {
      _replaceScene();
    } else if (oldWidget.adaptiveResolution != widget.adaptiveResolution ||
        oldWidget.minRenderScale != widget.minRenderScale ||
        oldWidget.maxFrameRate != widget.maxFrameRate) {
      final scene = _scene;
      if (scene != null) widget.applyResolutionSettings(scene.renderQuality);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    _initialize();
  }

  Future<void> _initialize() async {
    final generation = ++_generation;
    try {
      await Scene.initializeStaticResources();
      if (!mounted || generation != _generation) return;
      final scene = _scene = widget.createScene();
      _releaseSceneResources = widget.releaseScene;
      widget.applyResolutionSettings(scene.renderQuality);
      if (widget.prepareScene case final prepare?) {
        await prepare(scene);
      }
      if (!mounted || generation != _generation) return;
      setState(() => _ready = true);
    } catch (error) {
      if (!mounted || generation != _generation) return;
      try {
        _releaseScene();
      } finally {
        setState(() => _error = error);
      }
    }
  }

  void _replaceScene() {
    _releaseScene(afterViewUnmounts: _ready);
    _ready = false;
    _error = null;
    _initialize();
  }

  void _releaseScene({bool afterViewUnmounts = false}) {
    final scene = _scene;
    final releaseResources = _releaseSceneResources;
    _scene = null;
    _releaseSceneResources = null;
    if (scene == null) return;

    void release() {
      try {
        scene.root.removeAll();
      } finally {
        try {
          releaseResources?.call(scene);
        } finally {
          scene.dispose();
        }
      }
    }

    if (afterViewUnmounts) {
      WidgetsBinding.instance.addPostFrameCallback((_) => release());
    } else {
      release();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() => _foreground = state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _generation++;
    try {
      _releaseScene();
    } finally {
      super.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error case final error?) {
      return widget.errorBuilder?.call(context, error) ??
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('3D scene load failed: $error'),
                TextButton(
                  onPressed: () => setState(_replaceScene),
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
    }
    if (!_ready) {
      return widget.loadingBuilder?.call(context) ?? const SizedBox.expand();
    }
    final view = TickerMode(
      enabled: _foreground && widget.running,
      child: SceneView(
        _scene!,
        camera: widget.camera,
        viewsBuilder: widget.viewsBuilder,
        warmUp: true,
        loadingBuilder: (context, _) =>
            widget.loadingBuilder?.call(context) ?? const SizedBox.expand(),
        autoTick: true,
        webPresentation: widget.webPresentation,
        maxFrameRate: widget.maxFrameRate,
        onTick: _onSceneTick,
      ),
    );
    return widget.viewBuilder?.call(context, view) ?? view;
  }
}

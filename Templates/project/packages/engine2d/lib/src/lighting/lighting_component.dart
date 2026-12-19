// Adapted from Bonfire 4.2.2. Copyright (c) 2018 Rafaelbarbosatec. See LICENSE.
part of '../../lighting.dart';

/// Draw after the scene's lit objects and before any emissive foreground.
/// Attach directly to a World so its camera transform is applied exactly once.
class LightingComponent extends Component {
  final _paintLighting = Paint();
  final _layerPaint = Paint();
  final _lightSources = <LightSource>{};
  final _shadows = _Shadows();
  final _surfaces = <NormalSurface>{};

  /// Toggle all normal-mapped lighting without reloading any resources.
  bool normalLightingEnabled = true;

  /// Number of light/surface draws in the last render.
  int get normalPasses => _normalPasses;
  int _normalPasses = 0;
  late _LightingMembers _members;

  /// Number of visibility polygons actually computed by the last render.
  int get shadowComputations => _shadows.computations;
  LightingQuality quality = LightingQuality.medium;
  bool debug = false;
  Color? color;

  ColorTween? _tween;
  Rect? get _bounds => CameraComponent.currentCamera?.visibleWorldRect;
  double _elapsed = 0;
  double _duration = 0;
  Curve _curve = Curves.linear;
  LightingComponent({this.color, super.priority = 1000000});

  @override
  void onMount() {
    super.onMount();
    if (parent is! World) {
      throw StateError('Mount LightingComponent directly in a World');
    }
    _members = _LightingMembers.of(this);
  }

  List<LightSource> get lightSources => List.unmodifiable(_lightSources);
  List<LightingOccluder> get occluders =>
      List.unmodifiable(_shadows.index.walls);

  /// Adds a static wall in world coordinates. Replace it to change its shape.
  LightingOccluder addOccluder(LightingOccluder occluder) {
    _shadows.index.add(occluder);
    _shadows.invalidate();
    return occluder;
  }

  bool removeOccluder(LightingOccluder occluder) {
    if (!_shadows.index.remove(occluder)) return false;
    _shadows.invalidate();
    return true;
  }

  void applyPreset(
    LightingPreset preset, {
    Duration duration = const Duration(milliseconds: 900),
    Curve curve = Curves.decelerate,
  }) {
    preset.apply(this, duration: duration, curve: curve);
  }

  LightSource addLight(LightSource light) {
    _lightSources.add(light);
    return light;
  }

  bool removeLight(LightSource light) => _lightSources.remove(light);

  @override
  void render(Canvas canvas) {
    _shadows.computations = 0;
    _normalPasses = 0;
    if (kIsWeb) {
      for (final surface in _surfaces) {
        surface._drawIndex = 0;
      }
    }
    final ambient = isEnabled();
    final visible = _bounds;
    final additive = <_PendingLight>[];
    final cutout = <_PendingLight>[];
    // Evaluate dynamic geometry once per render and only if needed.
    late final moving = [
      for (final component in _members.blockers)
        if (_LightingMembers.visible(component)) ...component.lightingOccluders,
    ];

    void collect(
      Object owner,
      LightingConfig config,
      Vector2 position,
      double angle,
    ) {
      if (config.intensity <= 0 ||
          (!ambient && config.mode == LightingMode.cutout && !debug)) {
        return;
      }
      final center = position + config.align;
      final radius = config.radiusWithEffects;
      if (radius <= 0) return;
      final shapeRadius = _shapeRadius(config, radius);
      final reach = _shadowClipRadius(config, shapeRadius);
      if (shapeRadius <= 0 ||
          (visible != null && !_withinRadius(center, visible, reach))) {
        return;
      }
      Path? clip;
      if (config.castShadows) {
        final shadow = _shadows.resolve(owner, center, reach, quality, moving);
        if (shadow.blocked) return;
        clip = shadow.clip;
      }
      final light = _PendingLight(
        config: config,
        center: center,
        clip: clip,
        shape: _buildShapePath(config, center, angle, radius),
        gradientArea: Rect.fromCircle(
          center: center.toOffset(),
          radius: shapeRadius,
        ),
      );
      (config.mode == LightingMode.additive ? additive : cutout).add(light);
    }

    for (final lamp in _members.lights) {
      final api = lamp.lighting;
      final config = api.config;
      if (config != null && api.enabled && _LightingMembers.visible(lamp)) {
        collect(lamp, config, lamp.absoluteCenter, api.angle);
      }
    }
    for (final lamp in _lightSources) {
      if (lamp.enabled) collect(lamp, lamp.config, lamp.position, lamp.angle);
    }

    // Blend emissive lights directly into the scene. Only dstOut needs an
    // isolated layer, otherwise it would also erase the underlying world.
    for (final light in additive) {
      _renderLight(canvas, light, cutout: false);
    }
    _renderSurfaces(canvas, visible, additive, 1);
    if (ambient && cutout.isEmpty) {
      canvas.drawColor(color!, BlendMode.srcOver);
    } else if (ambient) {
      canvas.saveLayer(_layerBounds(cutout), _layerPaint);
      canvas.drawColor(color!, BlendMode.srcOver);
      for (final light in cutout) {
        _renderLight(canvas, light, cutout: true);
      }
      canvas.restore();
      _renderSurfaces(canvas, visible, cutout, color!.a);
    }
    if (debug) {
      _renderDebug(
        canvas,
        [...additive, ...cutout],
        [..._shadows.index.walls, ...moving],
      );
    }
  }

  void _renderSurfaces(
    Canvas canvas,
    Rect? visible,
    List<_PendingLight> lights,
    double opacity,
  ) {
    if (!normalLightingEnabled || _surfaces.isEmpty || lights.isEmpty) return;
    for (final surface in _surfaces) {
      if (!surface.enabled) continue;
      final region = visible?.intersect(surface.bounds) ?? surface.bounds;
      if (!region.isEmpty) {
        _normalPasses += surface._draw(canvas, region, lights, opacity);
      }
    }
  }

  /// Bounds for the layer that composites the given lights.
  ///
  /// The [MaskFilter.blur] used by [LightFalloff.blur] extends the light
  /// beyond its shape. When the layer is limited to the viewport, the blur is
  /// truncated at the screen edge, which makes the soft edge shimmer as the
  /// light moves (more visible near the map edges). Inflating the layer by the
  /// practical blur reach keeps the Gaussian tail intact.
  Rect? _layerBounds(List<_PendingLight> lights) {
    final base = _bounds;
    if (base == null) {
      return null;
    }

    var inflation = 0.0;
    for (final light in lights) {
      final config = light.config;
      if (config.falloff == LightFalloff.blur && config.maskFilter != null) {
        inflation = math.max(inflation, config.blurSigma * 3);
      }
    }

    return inflation > 0 ? base.inflate(inflation) : base;
  }

  @override
  void update(double dt) {
    if (_tween != null) {
      _elapsed += dt;
      final progress = (_elapsed / _duration).clamp(0.0, 1.0);
      color = _tween!.transform(_curve.transform(progress));
      if (progress >= 1) _tween = null;
    }
    for (final light in _lightSources) {
      if (light.enabled) {
        light.config.update(dt);
      }
    }

    super.update(dt);
  }

  bool isEnabled() => (color?.a ?? 0) > 0;

  void animateToColor(
    Color color, {
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.decelerate,
  }) {
    _tween = ColorTween(
      begin: this.color ?? const Color(0x00000000),
      end: color,
    );

    _elapsed = 0;
    _duration = duration.inMicroseconds / 1e6;
    _curve = curve;
    if (_duration <= 0) {
      this.color = color;
      _tween = null;
    }
  }

  void fadeIn(
    Color color, {
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.decelerate,
  }) {
    this.color = color.withValues(alpha: 0);
    animateToColor(color, duration: duration, curve: curve);
  }

  void fadeOut({
    Duration duration = const Duration(milliseconds: 500),
    Curve curve = Curves.decelerate,
  }) {
    final current = color;
    if (current == null) {
      return;
    }
    animateToColor(
      current.withValues(alpha: 0),
      duration: duration,
      curve: curve,
    );
  }

  /// Radius used to compute the shadow silhouette.
  ///
  /// The [LightFalloff.blur] falloff extends beyond the nominal shape radius,
  /// so clipping the light at the shape radius would cut its soft edge and
  /// produce a hard polygonal border even when nothing is blocking it.
  /// Extending the silhouette by the practical reach of the Gaussian blur
  /// (3σ) preserves the gradient in open areas.
  double _shadowClipRadius(LightingConfig config, double shapeRadius) {
    if (config.falloff != LightFalloff.blur || config.maskFilter == null) {
      return shapeRadius;
    }
    return shapeRadius + config.blurSigma * 3;
  }

  /// Reach of the light shape, in world units.
  double _shapeRadius(LightingConfig config, double radius) {
    final type = config.type;

    if (type is RectLightingType) {
      final scale = config.radius > 0 ? radius / config.radius : 1.0;
      final halfWidth = type.size.x / 2;
      final halfHeight = type.size.y / 2;
      return math.sqrt(halfWidth * halfWidth + halfHeight * halfHeight) * scale;
    }

    if (type is PolygonLightingType) {
      final scale = config.radius > 0 ? radius / config.radius : 1.0;
      var maxLength = 0.0;
      for (final point in type.points) {
        maxLength = math.max(maxLength, point.length);
      }
      return maxLength * scale;
    }

    return radius;
  }

  Path _buildShapePath(
    LightingConfig config,
    Vector2 center,
    double angle,
    double radius,
  ) {
    final type = config.type;

    if (type is ArcLightingType) {
      return Path()
        ..moveTo(center.x, center.y)
        ..arcTo(
          Rect.fromCircle(center: center.toOffset(), radius: radius),
          // Rotating the arc is the same as offsetting its start angle.
          type.startRadAngle + angle,
          type.endRadAngle,
          false,
        )
        ..close();
    }

    if (type is RectLightingType || type is PolygonLightingType) {
      final scale = config.radius > 0 ? radius / config.radius : 1.0;
      final List<Offset> points;

      if (type is RectLightingType) {
        final halfWidth = type.size.x * scale / 2;
        final halfHeight = type.size.y * scale / 2;
        points = [
          _rotate(Offset(-halfWidth, -halfHeight), angle),
          _rotate(Offset(halfWidth, -halfHeight), angle),
          _rotate(Offset(halfWidth, halfHeight), angle),
          _rotate(Offset(-halfWidth, halfHeight), angle),
        ];
      } else {
        points = [
          for (final point in (type as PolygonLightingType).points)
            _rotate(Offset(point.x * scale, point.y * scale), angle),
        ];
      }

      return Path()..addPolygon([
        for (final point in points)
          Offset(point.dx + center.x, point.dy + center.y),
      ], true);
    }

    return Path()
      ..addOval(Rect.fromCircle(center: center.toOffset(), radius: radius));
  }

  Offset _rotate(Offset point, double angle) {
    if (angle == 0) {
      return point;
    }
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    return Offset(
      point.dx * cos - point.dy * sin,
      point.dx * sin + point.dy * cos,
    );
  }

  void _renderLight(
    Canvas canvas,
    _PendingLight light, {
    required bool cutout,
  }) {
    final clip = light.clip;
    if (clip != null) {
      canvas.save();
      canvas.clipPath(clip);
    }

    if (cutout) {
      canvas.drawPath(
        light.shape,
        _buildPaint(
          light.config,
          light.gradientArea,
          cutout: true,
          erase: true,
        ),
      );
    }

    if (light.config.color.a > 0) {
      canvas.drawPath(
        light.shape,
        _buildPaint(light.config, light.gradientArea, cutout: cutout),
      );
    }

    if (clip != null) {
      canvas.restore();
    }
  }

  /// Builds the paint for a light.
  ///
  /// When [erase] is true the paint cuts the ambient darkness instead of
  /// tinting it. With a gradient [LightFalloff] the cut is proportional to the
  /// gradient alpha (`BlendMode.dstOut`), which produces a soft edge without
  /// the cost of `MaskFilter.blur`.
  Paint _buildPaint(
    LightingConfig config,
    Rect area, {
    required bool cutout,
    bool erase = false,
  }) {
    final paint = _paintLighting;
    final color = erase
        ? const Color(0xFFFFFFFF).withValues(alpha: config.intensity)
        : config.effectiveColor;
    final blendMode = erase
        ? null
        : cutout
        ? BlendMode.srcOver
        : config.additiveBlendMode;

    if (config.falloff == LightFalloff.blur) {
      paint
        ..shader = null
        ..color = color
        ..maskFilter = config.maskFilter
        // `BlendMode.clear` is not supported by every backend (notably web
        // and Impeller), where it renders the shape's bounding box instead of
        // the blurred shape, producing a flickering square around the light.
        // `dstOut` erases using the blurred alpha and is portable.
        ..blendMode = erase ? BlendMode.dstOut : blendMode!;
    } else {
      paint
        ..color = const Color(0xFFFFFFFF)
        ..shader = _falloffShader(config, area, color)
        ..maskFilter = null
        ..blendMode = erase ? BlendMode.dstOut : blendMode!;
    }
    return paint;
  }

  ui.Shader _falloffShader(LightingConfig config, Rect area, Color color) {
    final inner = config.innerRadius.clamp(0.0, 1.0);

    // No falloff: the whole shape has full intensity.
    if (inner >= 1) {
      return ui.Gradient.radial(
        area.center,
        area.width / 2,
        [color, color],
        [0, 1],
      );
    }

    final transparent = color.withValues(alpha: 0);
    final colors = <Color>[];
    final stops = <double>[];

    if (inner > 0) {
      colors
        ..add(color)
        ..add(color);
      stops
        ..add(0)
        ..add(inner);
    } else {
      colors.add(color);
      stops.add(0);
    }

    if (config.falloff == LightFalloff.linear) {
      colors.add(transparent);
      stops.add(1);
    } else {
      const samples = 6;
      for (var i = 1; i <= samples; i++) {
        final t = i / samples;
        // 1 - smoothstep(t)
        final alpha = 1 - (t * t * (3 - 2 * t));
        colors.add(color.withValues(alpha: color.a * alpha));
        stops.add(inner + (1 - inner) * t);
      }
    }

    return ui.Gradient.radial(area.center, area.width / 2, colors, stops);
  }

  void _renderDebug(
    Canvas canvas,
    List<_PendingLight> lights,
    List<LightingOccluder> occluders,
  ) {
    final zoom = CameraComponent.currentCamera?.viewfinder.zoom ?? 1.0;
    final strokeWidth = 1.5 / zoom;

    final shapePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFF00E676);
    final occluderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFFFF1744);
    final clipPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFFFFFF00);
    final centerPaint = Paint()..color = const Color(0xFF00E676);

    canvas.save();

    for (final occluder in occluders) {
      canvas.drawPath(_polygonPath(occluder._points), occluderPaint);
    }

    for (final light in lights) {
      canvas.drawPath(light.shape, shapePaint);
      final clip = light.clip;
      if (clip != null) {
        canvas.drawPath(clip, clipPaint);
      }
      canvas.drawCircle(light.center.toOffset(), 2 / zoom, centerPaint);
    }

    canvas.restore();
  }

  Path _polygonPath(List<Vector2> points) {
    final path = Path();
    if (points.isEmpty) {
      return path;
    }
    path.moveTo(points.first.x, points.first.y);
    for (var i = 1; i < points.length; i++) {
      path.lineTo(points[i].x, points[i].y);
    }
    return path..close();
  }
}

/// A light resolved to world coordinates, ready to be rendered.
class _PendingLight {
  final LightingConfig config;
  final Vector2 center;
  final Path shape;
  final Rect gradientArea;
  final Path? clip;

  const _PendingLight({
    required this.config,
    required this.center,
    required this.shape,
    required this.gradientArea,
    required this.clip,
  });
}

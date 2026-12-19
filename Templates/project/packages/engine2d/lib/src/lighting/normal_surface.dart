part of '../../lighting.dart';

enum NormalEncoding {
  /// Conventional XYZ tangent-space normal, encoded as RGB in [0, 1].
  rgb,

  /// XY in red and green, specular mask in blue. Reconstruct positive Z.
  rgSpecular,
}

/// An axis-aligned world-space material for the scene under a lighting layer.
/// Add directly to [LightingComponent]. Alpha masks the material. The caller
/// owns [image] and must keep it alive until the surface is removed.
class NormalSurface extends Component {
  NormalSurface({
    required this.image,
    this._program,
    required this.bounds,
    this.encoding = NormalEncoding.rgb,
    this.flipY = false,
    this.normalStrength = 1,
    this.specularStrength = .35,
    this.shininess = 40,
    this.enabled = true,
  }) : assert(!bounds.isEmpty && bounds.isFinite),
       assert(normalStrength >= 0),
       assert(specularStrength >= 0),
       assert(shininess > 0);

  final ui.Image image;
  final Rect bounds;
  final NormalEncoding encoding;

  /// By default positive green points down, along the world's positive Y.
  final bool flipY;
  final double normalStrength;
  final double specularStrength;
  final double shininess;
  bool enabled;

  static const _asset = 'packages/kinetic_engine_2d/shaders/normal_light.frag';

  /// Preload the packaged shader alongside the map and pass it as [program].
  static Future<ui.FragmentProgram> loadProgram() =>
      ui.FragmentProgram.fromAsset(_asset);

  ui.FragmentProgram? _program;
  // CanvasKit can retain the uniform buffer until the picture is replayed.
  // Reuse one shader per visible light across frames, never within a Web frame.
  final _shaders = <ui.FragmentShader>[];
  int _drawIndex = 0;
  final _paint = Paint();

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _program ??= await loadProgram();
  }

  @override
  void onMount() {
    super.onMount();
    final layer = parent;
    if (layer is! LightingComponent) {
      throw StateError('Add NormalSurface directly to a LightingComponent');
    }
    layer._surfaces.add(this);
  }

  ui.FragmentShader _createShader() => _program!.fragmentShader()
    ..setFloat(0, bounds.left)
    ..setFloat(1, bounds.top)
    ..setFloat(2, 1 / bounds.width)
    ..setFloat(3, 1 / bounds.height)
    ..setFloat(4, normalStrength)
    ..setFloat(5, flipY ? -normalStrength : normalStrength)
    ..setFloat(6, specularStrength)
    ..setFloat(7, shininess)
    ..setFloat(8, encoding == NormalEncoding.rgSpecular ? 1 : 0);

  ui.FragmentShader _nextShader() {
    final index = kIsWeb ? _drawIndex++ : 0;
    final fresh = index == _shaders.length;
    if (fresh) _shaders.add(_createShader());
    final shader = _shaders[index];
    // CanvasKit may collect the sampler between frames.
    if (fresh || kIsWeb) {
      shader.setImageSampler(0, image, filterQuality: FilterQuality.low);
    }
    return shader;
  }

  @override
  void onRemove() {
    (parent! as LightingComponent)._surfaces.remove(this);
    _paint.shader = null;
    for (final shader in _shaders) {
      shader.dispose();
    }
    _shaders.clear();
    _drawIndex = 0;
    super.onRemove();
  }

  int _draw(
    Canvas canvas,
    Rect region,
    List<_PendingLight> lights,
    double opacity,
  ) {
    var count = 0;
    for (final light in lights) {
      final config = light.config;
      if (!config.normalLighting || !region.overlaps(light.gradientArea)) {
        continue;
      }
      final color = config.color;
      final power =
          opacity *
          config.intensity *
          (config.mode == LightingMode.additive ? color.a : 1);
      if (power <= 0) continue;

      // A transparent cutout is an untinted light. Its alpha controls the
      // ambient tint, independently of its strength.
      final white = color.a == 0;
      _paint.shader = _nextShader()
        ..setFloat(9, light.center.x)
        ..setFloat(10, light.center.y)
        ..setFloat(11, config.height)
        ..setFloat(12, 2 / light.gradientArea.width)
        ..setFloat(13, white ? 1 : color.r)
        ..setFloat(14, white ? 1 : color.g)
        ..setFloat(15, white ? 1 : color.b)
        ..setFloat(16, power)
        ..setFloat(
          17,
          config.falloff == LightFalloff.blur ? 1 : config.innerRadius,
        )
        ..setFloat(18, config.falloff == LightFalloff.smooth ? 1 : 0);

      canvas.save();
      canvas.clipRect(region, doAntiAlias: false);
      if (light.clip != null) canvas.clipPath(light.clip!);
      canvas.drawPath(light.shape, _paint);
      canvas.restore();
      count++;
    }
    return count;
  }
}

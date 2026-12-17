part of 'main.dart';

// Both the drawing and the occlusion hulls use the artwork's pixel space.
const _lanterns = [Offset(617, 76), Offset(1057, 76)];
const _pillars = [
  Offset(552, 249),
  Offset(1120, 249),
  Offset(389, 464),
  Offset(1279, 464),
  Offset(547, 698),
  Offset(1124, 698),
];
const _hull = [
  Offset(-26, -61),
  Offset(26, -61),
  Offset(54, -37),
  Offset(54, 30),
  Offset(26, 57),
  Offset(-26, 57),
  Offset(-54, 30),
  Offset(-54, -37),
];

class CourtGame extends EngineGame {
  static const _night = Color(0xd0041231);
  final lights = LightingComponent(color: _night);
  bool auto = true, cone = false, shadows = true, night = true;
  double lightHeight = 120;

  void cycleHeight() {
    lightHeight = switch (lightHeight) {
      120 => 300,
      300 => 45,
      _ => 120,
    };
    _key.config = _key.config.copyWith(height: lightHeight);
  }

  final _target = Vector2(645, 396);
  final _position = Vector2(645, 396);
  final _flight = Vector2(645, 396);
  late final LightSource _key = LightSource(
    position: _position,
    config: _keyConfig(),
  );
  double time = 0;
  double _phase = -.82;
  bool _ready = false;

  LightingConfig _keyConfig() => LightingConfig(
    height: lightHeight,
    radius: cone ? 815 : 580,
    type: cone
        ? LightingType.arc(startRadAngle: -.62, endRadAngle: 1.24)
        : LightingType.circle,
    color: const Color(0x50ffac44),
    innerRadius: .16,
    castShadows: shadows,
  );

  void toggleNight() {
    night = !night;
    lights.animateToColor(
      night ? _night : const Color(0x00041231),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOut,
    );
  }

  void toggleCone() {
    cone = !cone;
    _key.config = _keyConfig();
  }

  void toggleShadows() {
    shadows = !shadows;
    _key.config = _keyConfig();
  }

  Future<ui.Image> _decode(String file) async {
    final bytes = await rootBundle.load('lib/lighting2D/assets/$file');
    final codec = await ui.instantiateImageCodec(Uint8List.sublistView(bytes));
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final (floor, normals, program) = await (
      _decode('court.webp'),
      _decode('court_normal.webp'),
      NormalSurface.loadProgram(),
    ).wait;
    world.add(_Floor(floor, normals));
    lights.add(
      NormalSurface(
        image: normals,
        program: program,
        bounds: Rect.fromLTWH(
          0,
          0,
          floor.width.toDouble(),
          floor.height.toDouble(),
        ),
        encoding: NormalEncoding.rgSpecular,
        normalStrength: .8,
        specularStrength: 2.1,
        shininess: 22,
      ),
    );
    for (final center in _pillars) {
      lights.addOccluder(
        LightingOccluder([
          for (final p in _hull) Vector2(center.dx + p.dx, center.dy + p.dy),
        ]),
      );
    }
    void accent(
      Offset p,
      double radius,
      Color color,
      double intensity, {
      bool flame = false,
    }) {
      lights.addLight(
        LightSource(
          position: Vector2(p.dx, p.dy),
          config: LightingConfig(
            normalLighting: false,
            radius: radius,
            color: color,
            intensity: intensity,
            flicker: flame
                ? LightFlicker(
                    amplitude: .048,
                    frequency: 1.6,
                    seed: p.dx.round(),
                  )
                : null,
          ),
        ),
      );
    }

    for (final p in _lanterns) {
      accent(p, 226, const Color(0x90ff9c30), .94, flame: true);
    }
    for (final p in const [
      Offset(115, 502),
      Offset(1520, 526),
      Offset(1315, 67),
      Offset(198, 744),
    ]) {
      accent(p, 257, const Color(0x8821cdee), .51);
    }
    lights.addLight(_key);
    // Emission below the darkness and a small local pool even in cone mode.
    lights.addLight(
      LightSource(
        position: _position,
        config: LightingConfig(
          mode: LightingMode.additive,
          normalLighting: false,
          radius: 165,
          color: const Color(0x87ff9123),
        ),
      ),
    );
    lights.addLight(
      LightSource(
        position: _position,
        config: LightingConfig(
          normalLighting: false,
          radius: 100,
          color: const Color(0x38ffdf68),
          withPulse: true,
          pulseVariation: .12,
        ),
      ),
    );
    world.addAll([lights, _Fireflies(this)]);
    _ready = true;
    _fit();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_ready) _fit();
  }

  void _fit() {
    if (size.x <= 0 || size.y <= 0) return;
    camera.viewfinder
      ..zoom = math.max(size.x / 1672, size.y / 941)
      ..position = Vector2(836, 470.5);
    _frameLight();
  }

  void moveTo(Offset local) {
    if (!_ready) return;
    final point = Vector2(
      local.dx.clamp(0.0, size.x),
      local.dy.clamp(0.0, size.y),
    );
    _target.setFrom(camera.globalToLocal(point));
  }

  // Keep the emitter above the paving instead of letting it go inside a wall.
  void _avoidStone(Vector2 point) {
    for (final c in _pillars) {
      final x = point.x - c.dx, y = point.y - c.dy;
      final d = math.sqrt(x * x + y * y);
      if (d < 72) {
        if (d < .1) {
          point.setValues(c.dx, c.dy - 72);
        } else {
          point.setValues(c.dx + 72 * x / d, c.dy + 72 * y / d);
        }
      }
    }
  }

  @override
  void update(double dt) {
    if (_ready) {
      time += dt;
      if (auto) {
        _phase += dt * .42;
        _target.setValues(
          836 + 277 * math.sin(_phase),
          475 + 130 * math.sin(_phase * 2),
        );
      }
      _flight.addScaled(_target - _flight, 1 - math.exp(-dt * 11));
      if (_flight.distanceToSquared(_target) < .0001) _flight.setFrom(_target);
      _position.setFrom(_flight);
      _avoidStone(_position);
      _key.angle = time * .64;
      if (auto) _frameLight();
    }
    super.update(dt);
  }

  // Lead the light slightly in portrait so the pillar beyond it and the
  // beginning of its shadow both fit on screen. Lock the camera while dragging.
  void _frameLight() {
    final zoom = camera.viewfinder.zoom;
    final dx = math.max(0.0, (1672 - size.x / zoom) / 2);
    final dy = math.max(0.0, (941 - size.y / zoom) / 2);
    final lead = size.x < size.y ? 1.32 : .85;
    camera.viewfinder.position = Vector2(
      836 + ((_position.x - 836) * lead).clamp(-dx, dx),
      470.5 + ((_position.y - 470.5) * .75).clamp(-dy, dy),
    );
  }
}

class _Floor extends Component {
  _Floor(this.image, this.normals);
  final ui.Image normals;
  final ui.Image image;
  final _paint = Paint()..filterQuality = FilterQuality.low;

  @override
  void render(Canvas canvas) => canvas.drawImage(image, Offset.zero, _paint);

  @override
  void onRemove() {
    image.dispose();
    normals.dispose();
    super.onRemove();
  }
}

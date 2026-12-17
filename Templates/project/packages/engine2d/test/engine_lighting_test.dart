import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' show HasVisibility;
import 'package:flame_test/flame_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

const white = Color(0xffffffff);
const dark = Color(0xff101010);
const clear = Color(0x00000000);

class Floor extends Component {
  Floor([this.color = white]);
  final Color color;
  @override
  void render(Canvas c) => c.drawColor(color, BlendMode.src);
}

class Hud extends Component {
  @override
  void render(Canvas c) =>
      c.drawRect(const Rect.fromLTWH(6, 6, 20, 20), Paint()..color = white);
}

class Lamp extends PositionComponent with WithLighting {}

class Block extends PositionComponent with WithLightingOcclusion {
  @override
  List<LightingOccluder> get lightingOccluders => [
    LightingOccluder.rect(toAbsoluteRect()),
  ];
}

Future<int Function(int, int)> render(EngineGame g) async {
  await g.ready();
  g.update(.016);
  final r = PictureRecorder();
  final c = Canvas(r);
  g.renderTree(c);
  expect(c.getSaveCount(), 1);
  final picture = r.endRecording();
  final image = await picture.toImage(800, 600);
  final bytes = (await image.toByteData())!;
  image.dispose();
  picture.dispose();
  return (int x, int y) => bytes.getUint8(4 * (800 * y + x));
}

LightSource lamp({
  bool shadows = true,
  LightFalloff falloff = LightFalloff.smooth,
}) => LightSource(
  position: Vector2.zero(),
  config: LightingConfig(
    color: clear,
    radius: 120,
    innerRadius: .65,
    castShadows: shadows,
    falloff: falloff,
    blurBorder: 10,
  ),
);
void main() {
  testWithGame(
    'night persists with no visible lights or disabled last light',
    EngineGame.new,
    (g) async {
      final l = LightingComponent(color: dark);
      g.world.addAll([Floor(), l]);
      expect((await render(g))(400, 300), 16);
      final a = l.addLight(lamp());
      expect((await render(g))(400, 300), 255);
      a.position.x = 3000;
      expect((await render(g))(400, 300), 16);
      a.position.x = 0;
      a.enabled = false;
      expect((await render(g))(400, 300), 16);
    },
  );
  testWithGame('hard shadow, moving blocker and removal', EngineGame.new, (
    g,
  ) async {
    final l = LightingComponent(color: dark)..addLight(lamp());
    final b = Block()
      ..position = Vector2(20, -15)
      ..size = Vector2(8, 30);
    g.world.addAll([Floor(), b, l]);
    var red = await render(g);
    expect(red(410, 300), 255);
    expect(red(450, 300), 16);
    expect(red(350, 300), 255);
    b.position.y = 35;
    red = await render(g);
    expect(red(450, 300), 255);
    final wall = l.addOccluder(
      LightingOccluder.rect(const Rect.fromLTWH(-5, -5, 10, 10)),
    );
    expect((await render(g))(400, 300), 16);
    l.removeOccluder(wall);
    expect((await render(g))(400, 300), 255);
  });
  testWithGame(
    'translated zoomed rotated camera, nested lamp and viewport HUD',
    EngineGame.new,
    (g) async {
      final l = LightingComponent(color: dark);
      final parent = PositionComponent(position: Vector2(200, 50));
      final a = Lamp()
        ..position = Vector2(90, 20)
        ..lighting.setup(lamp().config.copyWith(radius: 26));
      parent.add(a);
      g.world.addAll([Floor(), parent, l]);
      g.camera.viewport.add(Hud());
      g.camera.viewfinder
        ..position = Vector2(200, 50)
        ..zoom = 1.6
        ..angle = math.pi / 3;
      final red = await render(g);
      final p = g.camera.localToGlobal(a.absoluteCenter);
      expect(red(p.x.round(), p.y.round()), 255);
      expect(red(400, 300), 16);
      expect(red(12, 12), 255);
      a.removeFromParent();
      expect((await render(g))(p.x.round(), p.y.round()), 16);
    },
  );
  testWithGame(
    'night to day to night using EngineGame.switchScene',
    () => EngineGame(
      initialScene: 'night',
      scenes: {
        'night': () => World(
          children: [
            Floor(),
            LightingComponent(color: dark)..addLight(lamp()),
          ],
        ),
        'day': () => World(children: [Floor()]),
      },
    ),
    (g) async {
      final red = await render(g);
      final old = g.world;
      expect(red(400, 300), 255);
      expect(red(10, 300), 16);
      g.switchScene('day');
      expect((await render(g))(10, 300), 255);
      expect(old.isMounted, isFalse);
      g.switchScene('night');
      expect((await render(g))(10, 300), 16);
      expect(g.world, same(g.camera.world));
      expect(g.world, isNot(same(old)));
    },
  );
  testWithGame(
    'smooth gradient, blur, then smooth with shared paint',
    EngineGame.new,
    (g) async {
      final l = LightingComponent(color: dark);
      g.world.addAll([Floor(), l]);
      final a = l.addLight(lamp());
      final red = await render(g);
      expect(red(500, 300), inExclusiveRange(20, 250));
      a.config = lamp(falloff: LightFalloff.blur).config;
      expect((await render(g))(400, 300), greaterThan(250));
      a.config = lamp().config;
      expect((await render(g))(400, 300), 255);
    },
  );
  testWithGame('ambient fade and additive light', EngineGame.new, (g) async {
    final l = LightingComponent(color: dark);
    g.world.addAll([Floor(), l]);
    await render(g);
    l.fadeOut(duration: const Duration(seconds: 1));
    g.update(.4);
    expect((await render(g))(400, 300), inExclusiveRange(16, 255));
    g.update(.7);
    expect((await render(g))(400, 300), 255);
    g.world.add(Floor(const Color(0xff304050)));
    l.addLight(
      LightSource(
        position: Vector2.zero(),
        config: LightingConfig(
          radius: 50,
          color: const Color(0xff6000ff),
          mode: LightingMode.additive,
        ),
      ),
    );
    final red = await render(g);
    expect(red(400, 300), 0x90);
    expect(red(460, 300), 0x30);
  });

  testWithGame(
    'cache follows pose, quality, cutoff, moving and removed walls',
    EngineGame.new,
    (game) async {
      final layer = LightingComponent(color: dark);
      final source = layer.addLight(lamp());
      for (var i = 0; i < 40; i++) {
        layer.addOccluder(
          LightingOccluder.rect(Rect.fromLTWH(2000.0 + i * 32, 0, 8, 8)),
        );
      }
      final wall = layer.addOccluder(
        LightingOccluder.rect(const Rect.fromLTRB(-35, -20, -25, 20)),
      );
      game.world.addAll([Floor(), layer]);
      expect((await render(game))(345, 300), 16);
      expect(layer.shadowComputations, 1);
      expect((await render(game))(345, 300), 16);
      expect(layer.shadowComputations, 0);
      source.position.x = 3;
      await render(game);
      expect(layer.shadowComputations, 1);
      layer.quality = LightingQuality.high;
      await render(game);
      expect(layer.shadowComputations, 1);
      final block = Block()
        ..position = Vector2(20, -10)
        ..size = Vector2(10, 20);
      game.world.add(block);
      expect((await render(game))(450, 300), 16);
      block.position.x = 500;
      expect((await render(game))(450, 300), 255);
      expect(layer.shadowComputations, 0);
      layer.removeOccluder(wall);
      expect((await render(game))(345, 300), 255);
      expect(layer.shadowComputations, 0);
      final huge = layer.addOccluder(
        LightingOccluder.rect(const Rect.fromLTRB(-35, -100000, -25, 100000)),
      );
      expect((await render(game))(345, 300), 16);
      layer.removeOccluder(huge);
      expect((await render(game))(345, 300), 255);
    },
  );

  testWithGame(
    'mixed-in lamp respects hidden parents, zero intensity and late mounting',
    EngineGame.new,
    (game) async {
      final layer = LightingComponent(color: dark);
      final group = _Group();
      final light = Lamp()..lighting.setup(lamp().config);
      group.add(light);
      game.world.addAll([Floor(), group]);
      await render(game);
      game.world.add(layer);
      expect((await render(game))(400, 300), 255);
      group.isVisible = false;
      expect((await render(game))(400, 300), 16);
      group.isVisible = true;
      light.lighting.setup(lamp().config.copyWith(intensity: 0));
      expect((await render(game))(400, 300), 16);
      light.lighting.setup(lamp().config.copyWith(intensity: .5));
      expect((await render(game))(400, 300), inInclusiveRange(134, 137));
    },
  );
  test('light height interpolates independently of footprint', () {
    final start = lamp().config.copyWith(height: 30);
    final end = start.copyWith(height: 150, normalLighting: false);
    expect(start.lerpTo(end, .25).height, 60);
    expect(start.lerpTo(end, .25).normalLighting, isTrue);
    expect(start.lerpTo(end, .5).normalLighting, isFalse);
    expect(end.copyWith(color: white).height, 150);
    expect(end.radius, start.radius);
    expect(() => start.copyWith(height: 0), throwsAssertionError);
  });

  // The Chrome unit-test server does not serve compiled .frag assets.
  // Exercise this path in the standalone release build of lighting2D.
  const shaderPlatforms = {
    'browser': Skip('Requires a bundled runtime shader'),
  };

  // The shader is a root asset when testing the package itself.
  Future<NormalSurface> material(
    Color left,
    Color right, {
    bool packed = false,
    double specular = 0,
  }) async {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawColor(left, BlendMode.src);
    canvas.drawRect(
      const Rect.fromLTWH(1, 0, 1, 1),
      Paint()
        ..color = right
        ..blendMode = BlendMode.src,
    );
    final picture = recorder.endRecording();
    final map = await picture.toImage(2, 1);
    picture.dispose();
    addTearDown(map.dispose);
    return NormalSurface(
      program: await FragmentProgram.fromAsset('shaders/normal_light.frag'),
      image: map,
      bounds: const Rect.fromLTWH(-90, -90, 180, 180),
      encoding: packed ? NormalEncoding.rgSpecular : NormalEncoding.rgb,
      specularStrength: specular,
    );
  }

  testWithGame(
    'RGB normal response tracks light and respects culling, shadows and toggle',
    EngineGame.new,
    (g) async {
      const tilted = Color(0xffe580cc);
      final surface = await material(tilted, tilted);
      final layer = LightingComponent(color: dark)..add(surface);
      final source = layer.addLight(lamp());
      source.config = source.config.copyWith(height: 35);
      g.world.addAll([Floor(const Color(0xff808080)), layer]);
      var red = await render(g);
      expect(layer.normalPasses, 1);
      expect(red(345, 300), greaterThan(153));
      expect(red(455, 300), lessThan(95));
      layer.normalLightingEnabled = false;
      red = await render(g);
      expect(layer.normalPasses, 0);
      expect(red(345, 300), 128);
      expect(red(455, 300), 128);
      layer.normalLightingEnabled = true;
      source.config = source.config.copyWith(height: 500);
      expect((await render(g))(345, 300), lessThan(110));
      layer.addOccluder(
        LightingOccluder.rect(const Rect.fromLTWH(-24, -30, 8, 60)),
      );
      expect((await render(g))(345, 300), 16);
      source.config = source.config.copyWith(normalLighting: false);
      await render(g);
      expect(layer.normalPasses, 0);
      source.config = source.config.copyWith(normalLighting: true);
      source.position.x = 230;
      await render(g);
      expect(layer.normalPasses, 0);
      source.position.x = 0;
      surface.removeFromParent();
      await render(g);
      expect(layer.normalPasses, 0);
      layer.add(surface);
      await render(g);
      expect(layer.normalPasses, 1);

      // Two draws on one surface must snapshot different light uniforms.
      source.position.x = -55;
      source.config = source.config.copyWith(radius: 30, height: 12);
      final second = layer.addLight(
        LightSource(position: Vector2(55, 0), config: source.config.copyWith()),
      );
      red = await render(g);
      expect(layer.normalPasses, 2);
      expect(red(330, 300), greaterThan(155));
      expect(red(360, 300), lessThan(95));
      expect(red(440, 300), greaterThan(155));
      expect(red(470, 300), lessThan(95));
      second.enabled = false;
      surface.enabled = false;
      await render(g);
      expect(layer.normalPasses, 0);
    },
    onPlatform: shaderPlatforms,
  );

  testWithGame(
    'packed specular mask stays registered through camera zoom and rotation',
    EngineGame.new,
    (g) async {
      final surface = await material(
        const Color(0xff808000),
        const Color(0xff8080ff),
        packed: true,
        specular: 1,
      );
      final layer = LightingComponent(color: dark)..add(surface);
      final source = layer.addLight(lamp());
      source.config = source.config.copyWith(height: 300);
      g.world.addAll([Floor(const Color(0xff404040)), layer]);
      g.camera.viewfinder
        ..zoom = 1.5
        ..angle = math.pi / 3
        ..position = Vector2(18, 15);
      var red = await render(g);
      int sample(double x) {
        final p = g.camera.localToGlobal(Vector2(x, 0));
        return red(p.x.round(), p.y.round());
      }

      expect(sample(-55), inInclusiveRange(62, 68));
      expect(sample(55), greaterThan(180));
      source.config = source.config.copyWith(
        type: LightingType.arc(startRadAngle: 2, endRadAngle: 2),
      );
      red = await render(g);
      expect(sample(55), 16);
      layer.color = clear;
      await render(g);
      expect(layer.normalPasses, 0);
    },
    onPlatform: shaderPlatforms,
  );
}

class _Group extends PositionComponent with HasVisibility {}

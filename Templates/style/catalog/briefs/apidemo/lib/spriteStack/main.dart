import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/sprite_stack.dart';

const accent = Color(0xffffa641);

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark(useMaterial3: true),
    home: const SpriteStackDemo(),
  ),
);

class SpriteStackDemo extends StatefulWidget {
  const SpriteStackDemo({super.key});
  @override
  State<SpriteStackDemo> createState() => _SpriteStackDemoState();
}

class _SpriteStackDemoState extends State<SpriteStackDemo> {
  final game = Showroom();
  double initialZoom = 1;

  Widget control(
    IconData icon,
    String title,
    bool active,
    VoidCallback action,
  ) => TextButton.icon(
    onPressed: () => setState(action),
    icon: Icon(icon, size: 19),
    label: Text(title),
    style: TextButton.styleFrom(
      foregroundColor: active ? const Color(0xff112034) : Colors.white,
      backgroundColor: active ? accent : const Color(0xff203550),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: game.background,
    body: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          top: 82,
          bottom: 98,
          child: ClipRect(
            child: Listener(
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  game.zoom = (game.zoom * math.exp(-e.scrollDelta.dy * .0015))
                      .clamp(.6, 2);
                }
              },
              child: GestureDetector(
                onScaleStart: (_) => initialZoom = game.zoom,
                onScaleUpdate: (e) {
                  if (game.auto) setState(() => game.auto = false);
                  game.yaw += e.focalPointDelta.dx * .012;
                  game.pitch = (game.pitch - e.focalPointDelta.dy * .005).clamp(
                    .24,
                    1.56,
                  );
                  if (e.scale != 1) {
                    game.zoom = (initialZoom * e.scale).clamp(.6, 2);
                  }
                },
                child: EngineHost(createGame: () => game),
              ),
            ),
          ),
        ),
        const Positioned(
          top: 24,
          left: 24,
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'SPRITE STACK    /    01',
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Dune Rally',
                  style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    const Text(
                      'Drag to orbit and tilt    ·    Scroll or pinch to zoom',
                      style: TextStyle(color: Color(0xffadbed3)),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: [
                        control(
                          game.auto ? Icons.pause : Icons.play_arrow,
                          game.auto ? 'Pause' : 'Orbit',
                          game.auto,
                          () => game.auto = !game.auto,
                        ),
                        control(
                          Icons.wb_sunny_outlined,
                          'Normals',
                          game.lighting,
                          () => game.lighting = !game.lighting,
                        ),
                        control(
                          Icons.layers_outlined,
                          'Layers',
                          game.split,
                          () => game.split = !game.split,
                        ),
                        control(Icons.restart_alt, 'Reset', false, game.reset),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class Showroom extends EngineGame {
  Showroom()
    : super(
        atlasFilterQuality: FilterQuality.none,
        background: const Color(0xff0e1b2d),
      );
  bool _closed = false;
  SpriteStackAsset? _asset;
  SpriteStackComponent? _car;
  bool auto = true, lighting = true, split = false;
  double yaw = .62, pitch = .62, zoom = 1;

  void reset() {
    auto = false;
    lighting = true;
    split = false;
    yaw = .62;
    pitch = .62;
    zoom = 1;
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    final asset = await SpriteStackAsset.load(
      'lib/spriteStack/assets/stack.json',
    );
    if (_closed) {
      asset.dispose();
      return;
    }
    _asset = asset;
    final car = SpriteStackComponent(asset: asset, groupSize: 6);
    _car = car;
    world.add(_Stage(car));
    world.add(car);
  }

  @override
  void update(double dt) {
    final car = _car;
    if (car != null) {
      if (auto) yaw = (yaw + dt * .52) % (math.pi * 2);
      final unit = math.min(size.x / 120, size.y / 108) * zoom;
      car
        ..yaw = yaw
        ..pitch = split ? .29 : pitch
        ..groupGap = split ? 16 : 0
        ..light = lighting
            ? const SpriteStackLight(ambient: .72, power: .6)
            : null;
      car.scale.setValues(unit, unit);
      car.position.y = unit * (split ? 30 : 10 * math.cos(pitch));
    }
    super.update(dt);
  }

  @override
  void onDispose() {
    _closed = true;
    super.onDispose();
    _asset?.dispose();
  }
}

class _Stage extends Component {
  _Stage(this.car) : super(priority: -10000);
  final SpriteStackComponent car;
  @override
  void render(Canvas c) {
    final paint = Paint()..color = const Color(0xff19304a);
    c.save();
    c.translate(0, car.position.y);
    c.scale(car.scale.x, car.scale.x * math.sin(car.pitch));
    c.drawCircle(Offset.zero, 56, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = .35
      ..color = const Color(0xff47637e);
    c.drawCircle(Offset.zero, 56, paint);
    c.drawCircle(Offset.zero, 50, paint);
    c.rotate(car.yaw);
    for (int i = 0; i < 60; i++) {
      paint.color = i % 5 == 0 ? accent : const Color(0xff7492ad);
      c.drawLine(Offset(i % 5 == 0 ? 51 : 53, 0), const Offset(55, 0), paint);
      c.rotate(math.pi / 30);
    }
    c.restore();
  }
}

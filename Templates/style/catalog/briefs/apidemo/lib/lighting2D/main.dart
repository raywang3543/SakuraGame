import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

part 'court.dart';
part 'fireflies.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '萤火遗庭 · 2D 光照',
    home: LightingDemo(),
  ),
);

class LightingDemo extends StatefulWidget {
  const LightingDemo({super.key});

  @override
  State<LightingDemo> createState() => _LightingDemoState();
}

class _LightingDemoState extends State<LightingDemo> {
  final game = CourtGame();

  void move(Offset local) {
    if (game.auto) setState(() => game.auto = false);
    game.moveTo(local);
  }

  @override
  Widget build(BuildContext context) {
    final normals = game.lights.normalLightingEnabled;
    final buttons = [
      (
        game.auto ? Icons.pause_rounded : Icons.play_arrow_rounded,
        '巡游',
        game.auto,
        () => game.auto = !game.auto,
      ),
      (
        Icons.layers_rounded,
        '法线光照',
        normals,
        () => game.lights.normalLightingEnabled = !normals,
      ),
      (
        Icons.height_rounded,
        '灯高 ${game.lightHeight.round()}',
        normals,
        normals && game.night ? game.cycleHeight : null,
      ),
      (Icons.flashlight_on_rounded, '扇形', game.cone, game.toggleCone),
      (Icons.tonality_rounded, '投影', game.shadows, game.toggleShadows),
      (
        game.night ? Icons.nightlight_round : Icons.wb_sunny_rounded,
        '夜色',
        game.night,
        game.toggleNight,
      ),
      (
        Icons.polyline_outlined,
        '轮廓',
        game.lights.debug,
        () => game.lights.debug = !game.lights.debug,
      ),
    ];
    return Material(
      color: const Color(0xff061426),
      child: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (event) => move(event.localPosition),
            onPanStart: (event) => move(event.localPosition),
            onPanUpdate: (event) => move(event.localPosition),
            child: EngineHost(createGame: () => game),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 15),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        game.auto ? '轻触或拖动，带领光蝶飞行' : '拖动光蝶  ·  点巡游恢复自动飞行',
                        style: const TextStyle(
                          fontSize: 13,
                          letterSpacing: 1,
                          color: Color(0xfffff4d2),
                          shadows: [
                            Shadow(blurRadius: 5),
                            Shadow(blurRadius: 3),
                            Shadow(blurRadius: 10),
                          ],
                        ),
                      ),
                      const SizedBox(height: 9),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: const Color(0xed09182a),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(color: const Color(0x6681b2ab)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x55000000),
                              blurRadius: 16,
                              offset: Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: SizedBox(
                            width: MediaQuery.sizeOf(context).width < 675
                                ? 365
                                : 650,
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              children: [
                                for (final (icon, label, active, action)
                                    in buttons)
                                  Semantics(
                                    toggled: icon == Icons.height_rounded
                                        ? null
                                        : active,
                                    child: TextButton.icon(
                                      onPressed: action == null
                                          ? null
                                          : () => setState(action),
                                      icon: Icon(icon, size: 18),
                                      label: Text(label),
                                      style: TextButton.styleFrom(
                                        backgroundColor: active
                                            ? const Color(0xff1d3943)
                                            : Colors.transparent,
                                        foregroundColor: active
                                            ? const Color(0xffffda8a)
                                            : const Color(0xffbccecd),
                                        disabledForegroundColor: const Color(
                                          0xff76858a,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 11,
                                        ),
                                        minimumSize: Size(
                                          icon == Icons.height_rounded
                                              ? 106
                                              : 76,
                                          42,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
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
}

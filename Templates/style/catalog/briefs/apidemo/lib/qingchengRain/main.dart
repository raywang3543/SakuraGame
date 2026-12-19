import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'mountain.dart';
import 'trail.dart';
import 'sound.dart';

void main() => runApp(
  const MaterialApp(
    title: '雨后青城山',
    debugShowCheckedModeBanner: false,
    home: QingchengRain(),
  ),
);

class QingchengRain extends StatefulWidget {
  const QingchengRain({super.key});
  @override
  State<QingchengRain> createState() => _QingchengRainState();
}

class _QingchengRainState extends State<QingchengRain> {
  Walk walk = Walk();
  final sounds = Soundscape();
  final keys = <LogicalKeyboardKey>{};
  Mountain? world;
  late final loading = Mountain.load(walk).then((value) {
    if (mounted) {
      world = value;
    } else {
      value.dispose();
    }
    return value;
  });
  Timer? hold;
  int? pointer;
  Offset origin = Offset.zero;
  bool menu = false, hidden = false, hint = true;
  static const icons = [
    Icons.cloud_done_outlined,
    Icons.wb_sunny_outlined,
    Icons.foggy,
    Icons.water_drop_outlined,
  ];

  void release() {
    pointer = null;
    hold?.cancel();
    walk.hold = false;
  }

  void stop() {
    release();
    keys.clear();
    walk.auto = false;
  }

  @override
  void dispose() {
    release();
    sounds.dispose();
    world?.dispose();
    super.dispose();
  }

  void toggle() {
    final next = !walk.auto;
    stop();
    walk.auto = next;
    menu = false;
    hint = false;
  }

  KeyEventResult key(FocusNode node, KeyEvent e) {
    final k = e.logicalKey;
    if (e is KeyUpEvent) keys.remove(k);
    if (e is KeyDownEvent) {
      unawaited(sounds.start());
      setState(() {
        hint = false;
        switch (k) {
          case LogicalKeyboardKey.space:
            toggle();
          case LogicalKeyboardKey.escape:
            stop();
            menu = false;
          case LogicalKeyboardKey.keyR:
            stop();
            walk = Walk();
            menu = false;
          case LogicalKeyboardKey.keyH:
            hidden = !hidden;
            menu = false;
          case LogicalKeyboardKey.keyM:
            sounds.mute();
          case LogicalKeyboardKey.keyT:
            walk.select(Weather.values[(walk.weather.index + 1) % 4]);
          default:
            release();
            walk.auto = false;
            keys.add(k);
        }
      });
    }
    return KeyEventResult.handled;
  }

  void tick(Duration elapsed, double delta) {
    final dt = delta.clamp(0.0, .1);
    double held(LogicalKeyboardKey k) => keys.contains(k) ? 1 : 0;
    walk.turn(
      (held(LogicalKeyboardKey.arrowRight) -
              held(LogicalKeyboardKey.arrowLeft)) *
          dt *
          1.38,
      (held(LogicalKeyboardKey.arrowUp) - held(LogicalKeyboardKey.arrowDown)) *
          dt,
    );
    walk.tick(
      dt,
      forward: held(LogicalKeyboardKey.keyW) - held(LogicalKeyboardKey.keyS),
      sideways: held(LogicalKeyboardKey.keyD) - held(LogicalKeyboardKey.keyA),
      run:
          keys.contains(LogicalKeyboardKey.shiftLeft) ||
          keys.contains(LogicalKeyboardKey.shiftRight),
    );
    world!.update(walk);
    sounds.update(walk);
  }

  void down(PointerDownEvent e) {
    if (pointer != null) return;
    final cancel = menu || walk.auto;
    setState(() {
      stop();
      hint = false;
      menu = false;
    });
    pointer = e.pointer;
    origin = e.position;
    if (!cancel && e.buttons == 1) {
      hold = Timer(const Duration(milliseconds: 500), () {
        walk.hold = true;
      });
    }
  }

  void move(PointerMoveEvent e) {
    if (pointer != e.pointer) return;
    if ((origin - e.position).distance < 6 &&
        (walk.hold || hold?.isActive == true)) {
      return;
    }
    hold?.cancel();
    walk.hold = false;
    walk.turn(e.delta.dx * .004, -e.delta.dy * .004);
  }

  Widget button(
    String title,
    IconData icon,
    VoidCallback tap, {
    bool active = false,
  }) {
    return Semantics(
      button: true,
      label: title,
      selected: active,
      onTap: () => setState(tap),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: () => setState(tap),
        child: Container(
          height: 68,
          width: 86,
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0x88dbc392)),
            color: active ? const Color(0xe8496553) : const Color(0xc4153027),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: const Color(0xffffdfa0), size: 27),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xfffff9eb),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff182e25),
    body: FutureBuilder<Mountain>(
      future: loading,
      builder: (context, snap) {
        final m = snap.data;
        if (m == null) {
          return Center(
            child: Text(
              snap.hasError ? '山路加载失败 · ${snap.error}' : '雨后青城山',
              style: const TextStyle(
                color: Color(0xffeee3c9),
                fontSize: 26,
                letterSpacing: 6,
              ),
            ),
          );
        }
        return Listener(
          onPointerDown: (_) => unawaited(sounds.start()),
          child: Focus(
            autofocus: true,
            onKeyEvent: key,
            onFocusChange: (f) {
              if (!f && mounted) setState(stop);
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: down,
                  onPointerMove: move,
                  onPointerUp: (e) {
                    if (e.pointer == pointer) release();
                  },
                  onPointerCancel: (e) {
                    if (e.pointer == pointer) release();
                  },
                  child: SceneView(m.scene, camera: m.camera, onTick: tick),
                ),
                if (!hidden)
                  SafeArea(
                    minimum: const EdgeInsets.all(18),
                    child: Stack(
                      children: [
                        if (menu)
                          Positioned(
                            top: 0,
                            left: 0,
                            child: button(
                              sounds.muted ? '开启声音' : '关闭声音',
                              sounds.muted
                                  ? Icons.volume_off_outlined
                                  : Icons.volume_up_outlined,
                              sounds.mute,
                            ),
                          ),
                        if (hint && MediaQuery.sizeOf(context).width > 440)
                          Positioned(
                            left: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                vertical: 7,
                                horizontal: 14,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xa2142a22),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text(
                                '长按沿路走 · 松开停止',
                                style: TextStyle(
                                  color: Color(0xfffff8e3),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Row(
                            children: [
                              button('切换天气', icons[walk.weather.index], () {
                                menu = !menu;
                              }, active: menu),
                              const SizedBox(width: 10),
                              button(
                                walk.auto ? '停止游览' : '自动游览',
                                walk.auto
                                    ? Icons.pause
                                    : Icons.landscape_outlined,
                                toggle,
                                active: walk.auto,
                              ),
                            ],
                          ),
                        ),
                        if (menu)
                          Positioned(
                            right: 0,
                            bottom: 78,
                            left: 0,
                            child: Wrap(
                              alignment: WrapAlignment.end,
                              spacing: 10,
                              runSpacing: 8,
                              direction: Axis.horizontal,
                              children: [
                                for (final w in Weather.values)
                                  button(w.label, icons[w.index], () {
                                    walk.select(w);
                                    menu = false;
                                  }, active: w == walk.weather),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'stage.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '纸片信使',
    home: PaperCourier(),
  ),
);

class PaperCourier extends StatefulWidget {
  const PaperCourier({super.key});
  @override
  State<PaperCourier> createState() => _PaperCourierState();
}

class _PaperCourierState extends State<PaperCourier> {
  CourierStage? stage;
  bool latched = false, held = false;
  double startZoom = 1;
  bool get folded => latched || held;

  late final loading = CourierStage.load().then((value) {
    if (mounted) {
      stage = value;
    } else {
      value.scene.dispose();
    }
    return value;
  });

  @override
  void dispose() {
    stage?.scene.dispose();
    super.dispose();
  }

  void reset() => setState(() {
    latched = held = false;
    stage!.reset();
  });

  void toggle() => setState(() => latched = !latched);

  KeyEventResult key(FocusNode node, KeyEvent event) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.keyE) {
      if (event is! KeyRepeatEvent) {
        setState(() => held = event is KeyDownEvent);
      }
    } else if (key == LogicalKeyboardKey.keyR) {
      if (event is KeyDownEvent) reset();
    } else if (key == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) toggle();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xff142360),
    child: FutureBuilder<CourierStage>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              '纸片场景加载失败  ${snapshot.error}',
              style: const TextStyle(color: Colors.white),
            ),
          );
        }
        final world = snapshot.data;
        if (world == null) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          );
        }
        final size = MediaQuery.sizeOf(context);
        final compact = size.height < 510;
        return Focus(
          autofocus: true,
          onKeyEvent: key,
          onFocusChange: (focused) {
            if (!focused && held && mounted) setState(() => held = false);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                onPointerSignal: (e) {
                  if (e is PointerScrollEvent) {
                    world.zoom = (world.zoom * exp(e.scrollDelta.dy * .0015))
                        .clamp(.76, 1.85);
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onScaleStart: (_) => startZoom = world.zoom,
                  onScaleUpdate: (e) {
                    world.orbit -=
                        e.focalPointDelta.dx * pi / size.shortestSide;
                    world.elevation =
                        (world.elevation +
                                e.focalPointDelta.dy * 2 / size.shortestSide)
                            .clamp(-.07, .94);
                    if (e.pointerCount > 1) {
                      world.zoom = (startZoom / e.scale).clamp(.76, 1.85);
                    }
                  },
                  child: SceneView(
                    world.scene,
                    camera: world.camera,
                    onTick: (_, dt) => world.tick(dt, size.aspectRatio, folded),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(10, 0, 10, compact ? 8 : 22),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: const Color(0xf51a2149),
                          borderRadius: BorderRadius.circular(32),
                          border: Border.all(
                            color: const Color(0xffffefd4),
                            width: 2,
                          ),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x50121935),
                              blurRadius: 10,
                              offset: Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _tool(
                              folded ? '展开' : '折叠',
                              folded
                                  ? Icons.unfold_more_rounded
                                  : Icons.unfold_less_rounded,
                              '点击切换，或按住 E 临时折叠',
                              toggle,
                              primary: true,
                            ),
                            _tool(
                              world.walking ? '站立' : '踏步',
                              Icons.directions_walk_rounded,
                              '切换原地踏步',
                              () => setState(
                                () => world.walking = !world.walking,
                              ),
                              active: world.walking,
                            ),
                            _tool(
                              '纸感',
                              Icons.layers_rounded,
                              '开关纸纹、光照和投影',
                              () => setState(() => world.ink = !world.ink),
                              active: world.ink,
                            ),
                            _tool(
                              '复位',
                              Icons.restart_alt_rounded,
                              '重置动作和视角 (R)',
                              reset,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );

  Widget _tool(
    String label,
    IconData icon,
    String hint,
    VoidCallback press, {
    bool primary = false,
    bool active = false,
  }) => Tooltip(
    message: hint,
    child: TextButton.icon(
      onPressed: press,
      icon: Icon(icon, size: 21),
      style: TextButton.styleFrom(
        minimumSize: const Size(84, 44),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 13),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        backgroundColor: primary ? const Color(0xffffb847) : null,
        foregroundColor: primary
            ? const Color(0xff171b42)
            : active
            ? const Color(0xffffc65a)
            : const Color(0xfffff5df),
      ),
      label: Text(label),
    ),
  );
}

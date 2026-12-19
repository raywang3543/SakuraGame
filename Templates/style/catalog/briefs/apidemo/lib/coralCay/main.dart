import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'island.dart';

void main() => runApp(
  const MaterialApp(
    title: '珊瑚灯塔岛',
    debugShowCheckedModeBanner: false,
    home: CoralCay(),
  ),
);

class CoralCay extends StatefulWidget {
  const CoralCay({super.key});
  @override
  State<CoralCay> createState() => _CoralCayState();
}

class _CoralCayState extends State<CoralCay> {
  final game = CayGame();
  double startZoom = 1;

  void orbit() => setState(() => game.orbit = !game.orbit);
  void grid() => setState(() {
    game.inspect = !game.inspect;
    game.layers = false;
  });
  void split() => setState(() {
    game.layers = !game.layers;
    game.inspect = false;
  });
  void reset() => setState(game.reset);
  void zoom(double value) => game.zoom = value.clamp(.72, 2.2);

  KeyEventResult key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final k = event.logicalKey;
    if (k == LogicalKeyboardKey.arrowLeft ||
        k == LogicalKeyboardKey.arrowRight) {
      setState(() => game.drag(k == LogicalKeyboardKey.arrowLeft ? -6 : 6, 0));
    } else if (k == LogicalKeyboardKey.equal || k == LogicalKeyboardKey.minus) {
      zoom(game.zoom * (k == LogicalKeyboardKey.equal ? 1.08 : 1 / 1.08));
    } else if (event is KeyDownEvent && k == LogicalKeyboardKey.space) {
      orbit();
    } else if (event is KeyDownEvent && k == LogicalKeyboardKey.keyR) {
      reset();
    } else if (event is KeyDownEvent && k == LogicalKeyboardKey.keyG) {
      grid();
    } else if (event is KeyDownEvent && k == LogicalKeyboardKey.keyS) {
      split();
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Widget button(
    IconData icon,
    String title,
    String tip,
    bool selected,
    VoidCallback tap,
  ) {
    final color = selected ? const Color(0xff173248) : const Color(0xfff5f8df);
    return Tooltip(
      message: tip,
      child: TextButton.icon(
        onPressed: tap,
        style: TextButton.styleFrom(
          backgroundColor: selected
              ? const Color(0xffffce62)
              : Colors.transparent,
          foregroundColor: color,
          iconColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          minimumSize: const Size(50, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        icon: Icon(icon, size: 19),
        label: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    color: game.backgroundColor(),
    child: Focus(
      autofocus: true,
      onKeyEvent: key,
      child: Stack(
        fit: StackFit.expand,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent) {
                  zoom(game.zoom * exp(-event.scrollDelta.dy * .0016));
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onScaleStart: (_) => startZoom = game.zoom,
                onScaleUpdate: (d) {
                  final active = game.orbit;
                  game.drag(d.focalPointDelta.dx, d.focalPointDelta.dy);
                  if (d.scale != 1) zoom(startZoom * d.scale);
                  if (active) setState(() {});
                },
                onDoubleTap: reset,
                child: GameWidget(game: game, autofocus: false),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 15),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xf0103852),
                      border: Border.all(
                        color: const Color(0xff62c7d9),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x60132a40),
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        button(
                          game.orbit
                              ? Icons.pause_rounded
                              : Icons.rotate_right_rounded,
                          game.orbit ? '暂停' : '环绕',
                          '空格 · 拖动旋转和俯仰，滚轮或双指缩放',
                          game.orbit,
                          orbit,
                        ),
                        button(
                          Icons.grid_on_rounded,
                          '双网格',
                          'G · 深色格记录地形，白框按四角拼接海岸',
                          game.inspect,
                          grid,
                        ),
                        button(
                          Icons.layers_outlined,
                          '拆层',
                          'S · 每十二张水平切片分为一组',
                          game.layers,
                          split,
                        ),
                        button(
                          Icons.restart_alt_rounded,
                          '复位',
                          'R · 双击复位',
                          false,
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
    ),
  );
}

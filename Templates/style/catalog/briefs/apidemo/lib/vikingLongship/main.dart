import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'voyage.dart';
import 'instruments.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Northbound.',
    home: Northbound(),
  ),
);

class Northbound extends StatefulWidget {
  const Northbound({super.key});
  @override
  State<Northbound> createState() => _NorthboundState();
}

class _NorthboundState extends State<Northbound> {
  final keys = <LogicalKeyboardKey>{};
  Voyage? current;
  late final Future<Voyage> loading = Voyage.load().then((v) {
    if (mounted) {
      current = v;
    } else {
      v.scene.dispose();
    }
    return v;
  });
  bool hidden = false;
  int last = 0;

  @override
  void dispose() {
    current?.scene.dispose();
    super.dispose();
  }

  void command(LogicalKeyboardKey key) {
    final v = current!;
    if ([
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyD,
      LogicalKeyboardKey.keyW,
      LogicalKeyboardKey.keyS,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowRight,
    ].contains(key)) {
      keys.add(key);
    }
    setState(() {
      switch (key) {
        case LogicalKeyboardKey.keyC:
          v.setLens((v.lens + 1) % 3);
        case LogicalKeyboardKey.keyL:
          v.lighting = (v.lighting + 1) % 3;
        case LogicalKeyboardKey.space:
          v.paused = !v.paused;
        case LogicalKeyboardKey.keyR:
          keys.clear();
          v.reset();
        case LogicalKeyboardKey.keyH:
          hidden = !hidden;
        case LogicalKeyboardKey.keyP:
          v.auto = !v.auto;
        case LogicalKeyboardKey.keyA:
        case LogicalKeyboardKey.keyD:
        case LogicalKeyboardKey.arrowLeft:
        case LogicalKeyboardKey.arrowRight:
          v.auto = false;
      }
    });
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) {
      keys.remove(e.logicalKey);
    }
    if (e is KeyDownEvent) {
      command(e.logicalKey);
    }
    return KeyEventResult.handled;
  }

  void _tick(Duration elapsed, double dt) {
    double held(LogicalKeyboardKey a, LogicalKeyboardKey b) =>
        keys.contains(a) || keys.contains(b) ? 1 : 0;
    final turn =
        held(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft) -
        held(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight);
    final throttle =
        held(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp) -
        held(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown);
    current!.tick(dt.clamp(0, .09), turn, throttle);
    if (elapsed.inMilliseconds - last > 180) {
      last = elapsed.inMilliseconds;
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff172722),
    body: FutureBuilder<Voyage>(
      future: loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              '${snapshot.error}',
              style: const TextStyle(color: Colors.white),
            ),
          );
        }
        final v = snapshot.data;
        if (v == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xffe1c78a)),
          );
        }
        final size = MediaQuery.sizeOf(context);
        v.aspect = size.aspectRatio;
        return Focus(
          autofocus: true,
          onKeyEvent: _onKey,
          onFocusChange: (f) {
            if (!f) keys.clear();
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Listener(
                onPointerSignal: (e) {
                  if (e is PointerScrollEvent) {
                    v.zoom = (v.zoom * math.exp(e.scrollDelta.dy * .00072))
                        .clamp(.61, 1.92);
                  }
                },
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: (e) {
                    v.orbit -= e.delta.dx * .005;
                    v.pitch = (v.pitch + e.delta.dy * .003).clamp(-.21, .83);
                  },
                  // The reference looks along +Z with +X to port. Flutter
                  // Scene projects +X to starboard. Match the film gate only.
                  child: Transform.flip(
                    flipX: true,
                    child: SceneView(v.scene, camera: v.camera, onTick: _tick),
                  ),
                ),
              ),
              if (!hidden)
                Instruments(v, command, keys.remove)
              else
                Positioned(
                  right: 24,
                  bottom: 24,
                  child: IconButton.filledTonal(
                    onPressed: () => command(LogicalKeyboardKey.keyH),
                    icon: const Icon(Icons.crop_16_9),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

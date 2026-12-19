import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'field.dart';
import 'reef.dart';

void main() => runApp(
  const MaterialApp(
    title: '无尽珊瑚海',
    debugShowCheckedModeBanner: false,
    home: InfiniteReef(),
  ),
);

class InfiniteReef extends StatefulWidget {
  const InfiniteReef({super.key});
  @override
  State<InfiniteReef> createState() => _InfiniteReefState();
}

class _InfiniteReefState extends State<InfiniteReef> {
  final keys = <LogicalKeyboardKey>{};
  Drift drift = Drift();
  Reef? reef;
  late final loading = Reef.load().then((value) {
    if (mounted) {
      reef = value;
    } else {
      value.scene.dispose();
    }
    return value;
  });

  @override
  void dispose() {
    reef?.scene.dispose();
    super.dispose();
  }

  void toggle() {
    keys.clear();
    drift.cruising = !drift.cruising;
  }

  KeyEventResult key(FocusNode node, KeyEvent e) {
    final k = e.logicalKey;
    if (e is KeyUpEvent) keys.remove(k);
    if (e is KeyDownEvent) {
      if (k == LogicalKeyboardKey.space) {
        toggle();
      } else if (k == LogicalKeyboardKey.keyR) {
        keys.clear();
        drift = Drift();
      } else {
        keys.add(k);
      }
    }
    return k == LogicalKeyboardKey.escape
        ? KeyEventResult.ignored
        : KeyEventResult.handled;
  }

  void tick(Duration elapsed, double delta) {
    double held(LogicalKeyboardKey key, LogicalKeyboardKey arrow) =>
        keys.contains(key) || keys.contains(arrow) ? 1 : 0;
    drift.advance(
      delta,
      held(LogicalKeyboardKey.keyD, LogicalKeyboardKey.arrowRight) -
          held(LogicalKeyboardKey.keyA, LogicalKeyboardKey.arrowLeft),
      held(LogicalKeyboardKey.keyW, LogicalKeyboardKey.arrowUp) -
          held(LogicalKeyboardKey.keyS, LogicalKeyboardKey.arrowDown),
    );
    reef!.update(drift, delta);
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff084966),
    child: FutureBuilder<Reef>(
      future: loading,
      builder: (context, result) {
        if (result.hasError) {
          return Center(
            child: Text(
              '海底加载失败  ${result.error}',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          );
        }
        final world = result.data;
        if (world == null) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white70),
          );
        }
        final size = MediaQuery.sizeOf(context);
        world.camera.fovRadiansY = verticalFov(size.aspectRatio);
        return Focus(
          autofocus: true,
          onKeyEvent: key,
          onFocusChange: (focused) {
            if (!focused) keys.clear();
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: toggle,
            onPanUpdate: (e) {
              drift.cruising = false;
              final scale = 6 / size.height;
              drift.x -= e.delta.dx * scale;
              drift.z += e.delta.dy * scale;
            },
            child: SceneView(world.scene, camera: world.camera, onTick: tick),
          ),
        );
      },
    ),
  );
}

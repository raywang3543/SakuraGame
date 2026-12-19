import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'diorama.dart';

void main() => runApp(
  const MaterialApp(
    title: '巨树树屋',
    debugShowCheckedModeBanner: false,
    home: TreehouseView(),
  ),
);

class TreehouseView extends StatefulWidget {
  const TreehouseView({super.key});
  @override
  State<TreehouseView> createState() => _TreehouseViewState();
}

class _TreehouseViewState extends State<TreehouseView> {
  Future<Diorama>? _loading;
  Diorama? _model;
  double _aspect = 1;
  double _pinch = 1;
  bool _panning = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final aspect = MediaQuery.sizeOf(context).aspectRatio;
    if (!aspect.isFinite || aspect <= 0) return;
    _model?.resize(_aspect, aspect);
    _aspect = aspect;
    _loading ??= Diorama.load(aspect).then((model) {
      if (mounted) {
        model.resize(aspect, _aspect);
        _model = model;
      } else {
        model.scene.dispose();
      }
      return model;
    });
  }

  @override
  void dispose() {
    _model?.scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xff347c86),
    body: FutureBuilder<Diorama>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text(
              '树屋加载失败\n${snapshot.error}',
              style: const TextStyle(color: Colors.white),
            ),
          );
        }
        final model = snapshot.data;
        if (model == null) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xffffe7b0)),
          );
        }
        final height = MediaQuery.sizeOf(context).height;
        return Focus(
          autofocus: true,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.keyR) {
              model.reset(_aspect);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Listener(
              onPointerDown: (e) {
                _panning =
                    e.buttons == kSecondaryMouseButton ||
                    HardwareKeyboard.instance.isShiftPressed;
              },
              onPointerSignal: (e) {
                if (e is PointerScrollEvent) {
                  model.zoom(math.exp(e.scrollDelta.dy * .0012));
                }
              },
              onPointerMove: (e) {
                if (e.buttons == kSecondaryMouseButton) {
                  model.pan(e.delta.dx, e.delta.dy, height);
                }
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onDoubleTap: () => model.reset(_aspect),
                onScaleStart: (_) => _pinch = 1,
                onScaleUpdate: (e) {
                  final d = e.focalPointDelta;
                  if (_panning || e.pointerCount > 1) {
                    model.pan(d.dx, d.dy, height);
                  } else {
                    model.orbit(d.dx, d.dy, height);
                  }
                  if (e.scale > 0) {
                    model.zoom(_pinch / e.scale);
                    _pinch = e.scale;
                  }
                },
                // The reference uses +Z towards the viewer.
                child: Transform.flip(
                  flipX: true,
                  child: SceneView(
                    model.scene,
                    camera: model.camera,
                    onTick: model.tick,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

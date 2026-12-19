import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'bonsai.dart';
import 'timeline.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '四季小树盆景',
    home: FourSeasons(),
  ),
);

class FourSeasons extends StatefulWidget {
  const FourSeasons({super.key});
  @override
  State<FourSeasons> createState() => _FourSeasonsState();
}

class _FourSeasonsState extends State<FourSeasons> {
  Bonsai? _model;
  Object? _error;
  double _scale = 1;
  final _focus = FocusNode(debugLabel: 'Bonsai orbit');

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final model = await Bonsai.load();
      if (!mounted) {
        model.dispose();
        return;
      }
      final size = MediaQuery.sizeOf(context);
      model.resize(size.width, size.height);
      model.paused = MediaQuery.disableAnimationsOf(context);
      setState(() => _model = model);
    } catch (e, trace) {
      debugPrint('$e\n$trace');
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final size = MediaQuery.sizeOf(context);
    _model?.resize(size.width, size.height);
  }

  @override
  void dispose() {
    _focus.dispose();
    _model?.dispose();
    super.dispose();
  }

  void _play() {
    setState(() => _model!.paused = !_model!.paused);
    _focus.requestFocus();
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    if (kb.isAltPressed || kb.isMetaPressed || kb.isControlPressed) {
      return KeyEventResult.ignored;
    }
    final model = _model!;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.space:
        if (e is KeyDownEvent) _play();
      case LogicalKeyboardKey.arrowLeft:
        model.rotate(-.13, 0);
      case LogicalKeyboardKey.arrowRight:
        model.rotate(.13, 0);
      case LogicalKeyboardKey.arrowUp:
        model.rotate(0, -.095);
      case LogicalKeyboardKey.arrowDown:
        model.rotate(0, .095);
      case LogicalKeyboardKey.equal:
      case LogicalKeyboardKey.add:
      case LogicalKeyboardKey.numpadAdd:
        model.zoom(1.13);
      case LogicalKeyboardKey.minus:
      case LogicalKeyboardKey.numpadSubtract:
        model.zoom(1 / 1.13);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), f = _model;
    final rate =
        2 *
        math.pi *
        (size.width <= 600 ? .73 : .53) /
        math.max(1, size.height);
    return Scaffold(
      backgroundColor: const Color(0xfff5eddf),
      body: f == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: Color(0xff997452))
                  : Text('无法加载盆景\n$_error'),
            )
          : Stack(
              fit: StackFit.expand,
              children: [
                Focus(
                  autofocus: true,
                  focusNode: _focus,
                  onKeyEvent: _key,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Listener(
                      onPointerDown: (_) => _focus.requestFocus(),
                      onPointerSignal: (e) {
                        if (e is PointerScrollEvent) {
                          f.zoom(math.exp(-.0015 * e.scrollDelta.dy));
                        }
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: (_) => _scale = 1,
                        onScaleUpdate: (e) {
                          if (e.pointerCount == 1 && e.scale == 1) {
                            f.rotate(
                              -rate * e.focalPointDelta.dx,
                              -rate * e.focalPointDelta.dy,
                            );
                          } else if (e.scale > 0) {
                            f.zoom(e.scale / _scale);
                            _scale = e.scale;
                          }
                        },
                        child: Transform.flip(
                          flipX: true,
                          child: SceneView(
                            f.scene,
                            camera: f.camera,
                            onTick: f.tick,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Timeline(
                  active: f.active,
                  paused: f.paused,
                  onPlay: _play,
                  onSelect: (i) {
                    f.select(i);
                    _focus.requestFocus();
                  },
                ),
              ],
            ),
    );
  }
}

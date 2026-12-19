import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'flight.dart';
import 'overlay.dart';

void main() => runApp(
  const MaterialApp(
    title: '驮光屿',
    debugShowCheckedModeBanner: false,
    home: TidelightIsle(),
  ),
);

class TidelightIsle extends StatefulWidget {
  const TidelightIsle({super.key});

  @override
  State<TidelightIsle> createState() => _TidelightIsleState();
}

class _TidelightIsleState extends State<TidelightIsle> {
  Flight? _flight;
  Object? _error;
  bool _loading = false, _hidden = false;
  double _aspect = 1, _pinch = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final aspect = MediaQuery.sizeOf(context).aspectRatio;
    if (!aspect.isFinite || aspect <= 0) return;
    _aspect = aspect;
    _flight?.resize(aspect);
    if (!_loading) _load();
  }

  Future<void> _load() async {
    _loading = true;
    try {
      final f = await Flight.load(_aspect);
      if (!mounted) {
        f.scene.dispose();
        return;
      }
      setState(() => _flight = f..resize(_aspect));
    } catch (e, stack) {
      debugPrint('$e\n$stack');
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  void dispose() {
    _flight?.scene.dispose();
    super.dispose();
  }

  void _pause() => setState(() => _flight!.paused = !_flight!.paused);
  void _lock() => setState(_flight!.toggleLock);

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final kb = HardwareKeyboard.instance;
    if (kb.isControlPressed || kb.isMetaPressed || kb.isAltPressed) {
      return KeyEventResult.ignored;
    }
    switch (e.logicalKey) {
      case LogicalKeyboardKey.space:
        _pause();
      case LogicalKeyboardKey.keyR:
        _flight!.reset();
      case LogicalKeyboardKey.keyL:
        _lock();
      case LogicalKeyboardKey.keyH:
        setState(() => _hidden = !_hidden);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final f = _flight;
    return Scaffold(
      backgroundColor: const Color(0xffebceb1),
      body: f == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: Color(0xff805f47))
                  : Text('载入失败\n$_error'),
            )
          : Focus(
              autofocus: true,
              onKeyEvent: _key,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MouseRegion(
                    cursor: SystemMouseCursors.grab,
                    child: Listener(
                      onPointerSignal: (event) {
                        if (event is PointerScrollEvent) {
                          f.zoom(
                            math.exp(
                              event.scrollDelta.dy.clamp(-300, 300) * .0011,
                            ),
                          );
                        }
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onScaleStart: (_) {
                          f.dragging = true;
                          _pinch = 1;
                        },
                        onScaleEnd: (_) {
                          f.dragging = false;
                          f.drag(0, 0);
                        },
                        onScaleUpdate: (e) {
                          if (e.pointerCount == 1 && e.scale == 1) {
                            f.drag(e.focalPointDelta.dx, e.focalPointDelta.dy);
                          } else if (e.scale > 0) {
                            f.zoom(_pinch / e.scale);
                            _pinch = e.scale;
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
                  IgnorePointer(
                    ignoring: _hidden,
                    child: AnimatedOpacity(
                      opacity: _hidden ? 0 : 1,
                      duration: const Duration(milliseconds: 400),
                      child: SafeArea(
                        child: IsleOverlay(
                          paused: f.paused,
                          locked: f.locked,
                          onPause: _pause,
                          onLock: _lock,
                          onReset: f.reset,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

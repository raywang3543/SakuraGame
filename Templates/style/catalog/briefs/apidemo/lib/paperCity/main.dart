import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show SceneView;

import 'controls.dart';
import 'folds.dart';
import 'rustle.dart';
import 'stage.dart';

void main() => runApp(
  const MaterialApp(
    title: '纸上都市',
    debugShowCheckedModeBanner: false,
    home: PaperCityDemo(),
  ),
);

class PaperCityDemo extends StatefulWidget {
  const PaperCityDemo({super.key});

  @override
  State<PaperCityDemo> createState() => _PaperCityDemoState();
}

class _PaperCityDemoState extends State<PaperCityDemo>
    with SingleTickerProviderStateMixin {
  PaperCity? _model;
  Object? _error;
  final _sound = Rustle();
  bool _openingDevice = false;
  final _focus = FocusNode();
  late final AppLifecycleListener _lifecycle;
  late final _ticker = createTicker(_advance);
  final _tour = <({double from, double to, double ms})>[];
  bool _preview = false;
  double _pull = initialPull;
  int? _pointer;
  Offset? _start;
  double _from = 0;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: _stop);
    _load();
  }

  Future<void> _load() async {
    try {
      final city = await PaperCity.load();
      if (mounted) {
        setState(() => _model = city);
      } else {
        city.scene.dispose();
      }
    } catch (error, stack) {
      debugPrint('$error\n$stack');
      if (mounted) setState(() => _error = error);
    }
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _ticker.dispose();
    _focus.dispose();
    _sound.dispose();
    _model?.scene.dispose();
    super.dispose();
  }

  void _change(double value) {
    final p = value.clamp(0.0, 1.0);
    if (_pull == p) return;
    _sound.move(_pull, p);
    _model!.book.setPull(p);
    setState(() => _pull = p);
  }

  void _stop() {
    _ticker.stop();
    _tour.clear();
    _pointer = null;
    _start = null;
    setState(() => _preview = false);
  }

  void _play({bool reset = false}) {
    _focus.requestFocus();
    final wasPlaying = _preview;
    _stop();
    if (reset) {
      _model!.view.reset();
      _tour.add((from: _pull, to: initialPull, ms: 600));
    } else {
      if (wasPlaying) return;
      _preview = true;
      if (_pull < 1) {
        _tour.add((
          from: _pull,
          to: 1,
          ms: math.max(450.0, (1 - _pull) * 5200),
        ));
      }
      _tour.addAll(const [
        (from: 1, to: 1, ms: 1200),
        (from: 1, to: 0, ms: 5000),
        (from: 0, to: 0, ms: 650),
        (from: 0, to: initialPull, ms: 2200),
      ]);
    }
    _ticker.start();
  }

  void _advance(Duration elapsed) {
    var ms = elapsed.inMicroseconds / 1000;
    for (final leg in _tour) {
      if (ms < leg.ms) {
        _change(leg.from + (leg.to - leg.from) * ease(ms / leg.ms));
        return;
      }
      ms -= leg.ms;
    }
    _change(_tour.last.to);
    _stop();
  }

  void _down(PointerDownEvent e) {
    if (_pointer != null || e.buttons != kPrimaryButton) return;
    final pulling = _model!.view.tabBounds(_pull).contains(e.localPosition);
    if (!pulling && _pull != 1) return;
    _focus.requestFocus();
    _stop();
    _pointer = e.pointer;
    _start = pulling ? e.localPosition : null;
    _from = _pull;
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer) return;
    final start = _start;
    if (start != null) {
      _change(_from + _model!.view.pullDelta(e.localPosition - start));
    } else {
      setState(() => _model!.view.orbit(e.localDelta));
    }
  }

  void _up(PointerEvent e) {
    if (e.pointer != _pointer) return;
    if (e is PointerUpEvent && _start != null) {
      _change(_from + _model!.view.pullDelta(e.localPosition - _start!));
    }
    _stop();
  }

  void _manual(double p) {
    _stop();
    // Repeated one-percent keyboard steps must land exactly on the end stops.
    _change(
      p > 1 - 1e-9
          ? 1
          : p < 1e-9
          ? 0
          : p,
    );
  }

  KeyEventResult _key(FocusNode _, KeyEvent e) {
    final kb = HardwareKeyboard.instance;
    if (e is KeyUpEvent ||
        kb.isAltPressed ||
        kb.isMetaPressed ||
        kb.isControlPressed) {
      return KeyEventResult.ignored;
    }
    final step = kb.isShiftPressed ? .1 : .01;
    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.arrowDown:
        _manual(_pull - step);
      case LogicalKeyboardKey.arrowRight:
      case LogicalKeyboardKey.arrowUp:
        _manual(_pull + step);
      case LogicalKeyboardKey.home:
        _manual(0);
      case LogicalKeyboardKey.end:
        _manual(1);
      case LogicalKeyboardKey.space:
        if (e is KeyDownEvent) _play();
      case LogicalKeyboardKey.keyR:
        if (e is KeyDownEvent) _play(reset: true);
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  Future<void> _toggleSound() async {
    if (_openingDevice) return;
    _focus.requestFocus();
    _openingDevice = true;
    try {
      await _sound.toggle();
      if (mounted) setState(() {});
    } catch (error) {
      debugPrint('Paper audio: $error');
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('纸声暂时无法播放')));
      }
    } finally {
      _openingDevice = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final city = _model;
    return Scaffold(
      backgroundColor: paper,
      body: city == null
          ? Center(
              child: _error == null
                  ? const CircularProgressIndicator(color: rust)
                  : Text('无法加载立体书\n$_error'),
            )
          : PaperFrame(
              pull: _pull,
              playing: _preview,
              sound: _sound.enabled,
              onPlay: _play,
              onReset: () => _play(reset: true),
              onSound: _toggleSound,
              stage: Focus(
                autofocus: true,
                focusNode: _focus,
                onKeyEvent: _key,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final view = city.view..resize(constraints.biggest);
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _down,
                      onPointerMove: _move,
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: MouseRegion(
                        cursor: _pointer != null
                            ? SystemMouseCursors.grabbing
                            : _pull == 1
                            ? SystemMouseCursors.grab
                            : MouseCursor.defer,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // The source artwork faces +Z. Match that handedness for the print.
                            Transform.flip(
                              flipX: true,
                              child: SceneView(
                                city.scene,
                                camera: view.camera,
                                autoTick: false,
                              ),
                            ),
                            Positioned.fromRect(
                              rect: view.tabBounds(_pull),
                              child: Semantics(
                                label: '纸质拉环',
                                value: '展开 ${(_pull * 100).round()}%',
                                slider: true,
                                onIncrease: () => _manual(_pull + .01),
                                onDecrease: () => _manual(_pull - .01),
                                child: MouseRegion(
                                  cursor: _pointer == null
                                      ? SystemMouseCursors.grab
                                      : SystemMouseCursors.grabbing,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
    );
  }
}

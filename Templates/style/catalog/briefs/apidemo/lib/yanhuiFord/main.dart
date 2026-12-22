import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'landscape.dart';
import 'relief.dart';

void main() => runApp(const YanhuiFord());

class YanhuiFord extends StatefulWidget {
  const YanhuiFord({super.key});

  @override
  State<YanhuiFord> createState() => _YanhuiFordState();
}

class _YanhuiFordState extends State<YanhuiFord>
    with SingleTickerProviderStateMixin {
  Landscape? _landscape;
  final _clock = ValueNotifier<double>(0);
  late final _ticker = createTicker(
    (t) => _clock.value = t.inMicroseconds / 1e6,
  );
  final _camera = _Camera();
  late Offset _anchor;
  late double _startZoom;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final scene = await Landscape.load();
    if (!mounted) {
      scene.dispose();
      return;
    }
    setState(() => _landscape = scene);
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.dispose();
    _landscape?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scene = _landscape;
    if (scene == null) return const ColoredBox(color: Color(0xffe6dcc5));
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Listener(
          onPointerSignal: (signal) {
            if (signal is PointerScrollEvent) {
              final point = signal.localPosition;
              _camera.move(
                size,
                point,
                _camera.world(size, point),
                _camera.zoom * exp(-signal.scrollDelta.dy * .0016),
              );
            }
          },
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onDoubleTap: _camera.reset,
            onScaleStart: (details) {
              _anchor = _camera.world(size, details.localFocalPoint);
              _startZoom = _camera.zoom;
            },
            onScaleUpdate: (details) => _camera.move(
              size,
              details.localFocalPoint,
              _anchor,
              _startZoom * details.scale,
            ),
            child: CustomPaint(
              size: size,
              painter: _FordPainter(scene, _camera, _clock),
            ),
          ),
        );
      },
    );
  }
}

class _Camera {
  static const _start = Offset(-40, -255);
  Offset _focus = _start;
  double zoom = 1.0;

  void reset() {
    _focus = _start;
    zoom = 1.0;
  }

  double scale(Size size) => max(size.width / mw, size.height / mh) * zoom;
  Offset center(Size size) {
    final half = size.center(Offset.zero) / scale(size);
    return Offset(
      _focus.dx.clamp(
        min(0.0, field.left + half.dx),
        max(0.0, field.right - half.dx),
      ),
      _focus.dy.clamp(
        min(0.0, field.top + half.dy),
        max(0.0, field.bottom - half.dy),
      ),
    );
  }

  Offset world(Size size, Offset point) =>
      center(size) + (point - size.center(Offset.zero)) / scale(size);

  void move(Size size, Offset point, Offset anchor, double nextZoom) {
    zoom = nextZoom.clamp(1.0, 3.6);
    _focus = anchor - (point - size.center(Offset.zero)) / scale(size);
    _focus = center(size);
  }
}

class _FordPainter extends CustomPainter {
  _FordPainter(this.scene, this.camera, this.clock) : super(repaint: clock);
  final Landscape scene;
  final _Camera camera;
  final ValueNotifier<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final zoom = camera.scale(size);
    final view = Rect.fromCenter(
      center: camera.center(size),
      width: size.width / zoom,
      height: size.height / zoom,
    );
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(zoom);
    canvas.translate(-view.left, -view.top);
    scene.paint(canvas, view, clock.value);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FordPainter oldDelegate) => oldDelegate.scene != scene;
}

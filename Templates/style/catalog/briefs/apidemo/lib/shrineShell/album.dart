import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'puzzle/stage.dart';

class Album extends StatefulWidget {
  const Album(this.stage, {super.key});
  final Stage3D stage;
  @override
  State<Album> createState() => _AlbumState();
}

class _AlbumState extends State<Album> {
  int index = 0;
  double? start;
  final transform = TransformationController();
  bool get enlarged => transform.value.getMaxScaleOnAxis() > 1.01;
  void select(int i) => setState(() {
    index = i % widget.stage.shots.length;
    transform.value = Matrix4.identity();
  });
  void zoom(Offset p) => setState(() {
    transform.value = enlarged
        ? Matrix4.identity()
        : (Matrix4.translationValues(-p.dx, -p.dy, 0)
            ..scaleByDouble(2, 2, 1, 1));
  });
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = widget.stage, labels = stage.model.cameras;
    final size = MediaQuery.sizeOf(context);
    final mini = size.height < 560;
    final w = min(
      990.0,
      min(size.width * .92, (size.height - (mini ? 115 : 184)) * 1.4),
    ).clamp(136.0, 990.0);
    return Focus(
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            select(index + 1);
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            select(index - 1);
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: Center(
        child: Material(
          color: const Color(0xff10343c),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: SizedBox(
              width: w,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '  ${labels[index].label}　 ${index + 1} / 3',
                          style: const TextStyle(
                            color: Color(0xfffbe6bf),
                            fontSize: 17,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => zoom(Offset(w * .5, w / 2.8)),
                        child: Text(
                          enlarged ? '1×' : '2×',
                          style: const TextStyle(color: Color(0xffffdd97)),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                        tooltip: '关闭参考图',
                      ),
                    ],
                  ),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Listener(
                      onPointerDown: (e) =>
                          start = enlarged ? null : e.localPosition.dx,
                      onPointerUp: (e) {
                        final dx =
                            e.localPosition.dx - (start ?? e.localPosition.dx);
                        if (!enlarged && dx.abs() > 38) {
                          select(index + (dx < 0 ? 1 : -1));
                        }
                        start = null;
                      },
                      child: GestureDetector(
                        onTapUp: (e) => zoom(e.localPosition),
                        child: InteractiveViewer(
                          transformationController: transform,
                          maxScale: 4,
                          onInteractionEnd: (_) => setState(() {}),
                          child: RawImage(
                            image: stage.shots[index],
                            width: w,
                            height: w / 1.4,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (int i = 0; i < 3; i++)
                        Flexible(
                          child: GestureDetector(
                            onTap: () => select(i),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: i == index
                                      ? const Color(0xffffd894)
                                      : Colors.white24,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (!mini)
                                    Flexible(
                                      child: RawImage(
                                        image: stage.shots[i],
                                        width: 83,
                                        filterQuality: FilterQuality.medium,
                                      ),
                                    ),
                                  Text(
                                    ' ${labels[i].label} ',
                                    style: TextStyle(
                                      fontSize: w < 420 ? 12 : 15,
                                      color: i == index
                                          ? const Color(0xffffda9b)
                                          : Colors.white70,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Photos extends StatelessWidget {
  const Photos(this.stage, this.small, this.onTap, {super.key});
  final Stage3D stage;
  final bool small;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final w = small ? 49.0 : 85.0;
    return Semantics(
      label: '打开三张参考图',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                children: [
                  for (final i in [2, 1, 0])
                    Transform.rotate(
                      angle: i == 0
                          ? 0
                          : i == 1
                          ? .16
                          : -.17,
                      child: Container(
                        width: w,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: const Color(0xfffee9c8),
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: const [
                            BoxShadow(
                              color: Colors.black38,
                              blurRadius: 6,
                              offset: Offset(0, 2),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: RawImage(
                            image: stage.shots[i],
                            width: w,
                            height: w / 1.4,
                            filterQuality: FilterQuality.medium,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              SizedBox(height: small ? 6 : 10),
              Text(
                '参考图 ×3',
                style: TextStyle(
                  fontSize: small ? 10 : 13,
                  color: const Color(0xffffecc4),
                  shadows: const [Shadow(blurRadius: 4)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

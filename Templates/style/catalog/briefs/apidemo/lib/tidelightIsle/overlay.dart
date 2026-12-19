import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

const _ink = Color(0xff433d36);

class IsleOverlay extends StatelessWidget {
  const IsleOverlay({
    super.key,
    required this.paused,
    required this.locked,
    required this.onPause,
    required this.onReset,
    required this.onLock,
  });
  final bool paused, locked;
  final VoidCallback onPause, onReset, onLock;

  Widget _button(String hint, IconData icon, VoidCallback action) => Tooltip(
    message: hint,
    child: Semantics(
      button: true,
      label: hint,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: action,
        hoverColor: Colors.white54,
        child: SizedBox(
          width: 36,
          height: 34,
          child: Icon(icon, color: const Color(0xff514a42), size: 18),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context), compact = size.width <= 640;
    final left = math.max(24.0, size.width * .038);
    final touch =
        Theme.of(context).platform == TargetPlatform.iOS ||
        Theme.of(context).platform == TargetPlatform.android;
    return Stack(
      children: [
        Positioned(
          left: left,
          top: math.max(24.0, size.height * .051),
          child: IgnorePointer(
            child: Row(
              children: [
                CustomPaint(
                  size: Size(compact ? 33 : 45, 49),
                  painter: const _Mark(),
                ),
                SizedBox(width: compact ? 10 : 15),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '驮光屿',
                      style: TextStyle(
                        fontFamily: 'Songti SC',
                        fontFamilyFallback: const [
                          'STSong',
                          'Noto Serif CJK SC',
                        ],
                        fontSize: (size.width * .023).clamp(27, 40),
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                        letterSpacing: (size.width * .023).clamp(27, 40) * .14,
                        color: _ink,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 7, left: 2),
                      child: Text(
                        'TIDELIGHT ISLE',
                        style: TextStyle(
                          fontFamily: 'Avenir Next',
                          fontSize: compact ? 7 : 9,
                          fontWeight: FontWeight.w600,
                          letterSpacing: compact ? 2 : 2.61,
                          color: _ink,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        if (size.width >= 304)
          Positioned(
            left: left,
            bottom: math.max(20.0, size.height * .043),
            child: IgnorePointer(
              child: Row(
                children: [
                  Transform.rotate(
                    angle: -.38,
                    child: SizedBox(
                      width: 19,
                      height: 9,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: _ink),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: CircleAvatar(radius: 2, backgroundColor: _ink),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: compact ? 5 : 10),
                  Text(
                    touch ? '拖动环绕 · 双指缩放' : '拖动环绕 · 滚轮缩放',
                    style: TextStyle(
                      color: _ink,
                      fontSize: compact ? 10 : 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 1.2,
                      shadows: const [
                        Shadow(color: Colors.white60, blurRadius: 5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        Positioned(
          right: math.max(22.0, size.width * .038),
          bottom: math.max(18.0, size.height * .034),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Material(
                color: const Color(0x8afef1d9),
                shape: const StadiumBorder(
                  side: BorderSide(color: Colors.white38),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Row(
                    spacing: compact ? 0 : 5,
                    children: [
                      _button(
                        paused ? '继续航行（空格）' : '暂停航行（空格）',
                        paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        onPause,
                      ),
                      _button('复位视角（R）', Icons.replay_rounded, onReset),
                      _button(
                        locked ? '恢复镜头环绕（L）' : '固定镜头（L）',
                        locked
                            ? Icons.lock_outline_rounded
                            : Icons.lock_open_rounded,
                        onLock,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Mark extends CustomPainter {
  const _Mark();
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width / 48, size.height / 52);
    canvas.translate(0, (size.height - scale * 52) / 2);
    canvas.scale(scale);
    final paint = Paint()
      ..color = const Color(0xff5b4b39)
      ..strokeWidth = 1.45
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final p = Path()
      ..moveTo(6, 32)
      ..arcToPoint(
        const Offset(42, 32),
        radius: const Radius.circular(20),
        largeArc: true,
      )
      ..moveTo(19, 34)
      ..lineTo(21, 20)
      ..lineTo(27, 20)
      ..lineTo(29, 34)
      ..moveTo(19, 20)
      ..lineTo(29, 20)
      ..moveTo(21, 18)
      ..lineTo(21, 12)
      ..lineTo(27, 12)
      ..lineTo(27, 18)
      ..moveTo(19, 12)
      ..lineTo(24, 8)
      ..lineTo(29, 12)
      ..moveTo(24, 8)
      ..lineTo(24, 5)
      ..moveTo(9, 14)
      ..lineTo(18, 15)
      ..moveTo(30, 15)
      ..lineTo(39, 14)
      ..moveTo(22, 24)
      ..lineTo(27, 26);
    for (final (x, y, w, h, n) in [
      (3.0, 37.0, 12.0, 4.0, 3),
      (7.0, 42.0, 10.0, 3.0, 3),
      (14.0, 47.0, 10.0, 2.0, 2),
    ]) {
      p.moveTo(x, y);
      for (int j = 0; j < n; j++) {
        p.relativeQuadraticBezierTo(w / 2, j.isEven ? -h : h, w, 0);
      }
      if (y == 37) p.relativeQuadraticBezierTo(3, 2, 6, 0);
    }
    canvas.drawPath(p, paint);
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}

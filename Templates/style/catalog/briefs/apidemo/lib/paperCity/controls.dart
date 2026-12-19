import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const paper = Color(0xfff4f0e7),
    ink = Color(0xff283e38),
    rust = Color(0xffa65442);
const _line = BorderSide(color: Color(0xffc9c4b8));
const _song = 'Songti SC';

class PaperFrame extends StatelessWidget {
  const PaperFrame({
    super.key,
    required this.stage,
    required this.pull,
    required this.playing,
    required this.sound,
    required this.onSound,
    required this.onReset,
    required this.onPlay,
  });

  final Widget stage;
  final double pull;
  final bool playing, sound;
  final VoidCallback onSound, onReset, onPlay;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (_, constraints) => _layout(constraints.biggest));

  Widget _layout(Size size) {
    final w = size.width, h = size.height;
    final narrow = w <= 650, short = h <= 660;
    final compact = h <= 520 && w > h;
    final pad = (w * .043).clamp(14.0, 86.0);
    final topHeight = compact
        ? 42.0
        : short
        ? 50.0
        : narrow
        ? 57.0
        : 72.0;
    final bottomHeight = compact
        ? 54.0
        : narrow
        ? 108.0
        : short
        ? 63.0
        : 91.0;
    final stacked = narrow && !compact;
    final tiny = w < 345;
    return ColoredBox(
      color: paper,
      child: SafeArea(
        child: DefaultTextStyle(
          style: const TextStyle(
            color: ink,
            fontFamily: 'PingFang SC',
            fontSize: 13,
            letterSpacing: 1.2,
          ),
          child: Column(
            children: [
              Container(
                height: topHeight,
                decoration: const BoxDecoration(border: Border(bottom: _line)),
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Row(
                  children: [
                    CustomPaint(
                      size: Size.square(narrow ? 29 : 35),
                      painter: _Mark(),
                    ),
                    SizedBox(width: narrow ? 8 : 13),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'PAPER CITY',
                            style: TextStyle(
                              fontFamily: 'Georgia',
                              fontWeight: FontWeight.bold,
                              fontSize: narrow ? 12 : 14,
                              letterSpacing: narrow ? 2.7 : 3.6,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Semantics(
                      toggled: sound,
                      label: sound ? '关闭纸声' : '开启纸声',
                      child: TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: ink,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: onSound,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              sound
                                  ? Icons.volume_up_outlined
                                  : Icons.volume_off_outlined,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '纸声',
                              style: TextStyle(
                                fontSize: 13,
                                letterSpacing: 1.5,
                              ),
                            ),
                            const SizedBox(width: 9),
                            Container(
                              width: 27,
                              height: 15,
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: sound ? ink : paper,
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(
                                  color: sound ? ink : const Color(0xffa7a799),
                                ),
                              ),
                              child: AnimatedAlign(
                                alignment: sound
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                duration: const Duration(milliseconds: 180),
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: sound
                                        ? paper
                                        : const Color(0xff96998d),
                                  ),
                                  child: const SizedBox.square(dimension: 9),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    stage,
                    Positioned(
                      left: (w * .045).clamp(16.0, 90.0),
                      top: compact
                          ? 10
                          : short
                          ? 13
                          : narrow
                          ? 24
                          : (h * .037).clamp(21.0, 55.0),
                      child: IgnorePointer(
                        child: _Title(
                          size: compact
                              ? math.min(w * .052, 35)
                              : short
                              ? 39
                              : narrow
                              ? 47
                              : (w * .047).clamp(42.0, 79.0),
                          compact: compact,
                          short: short,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: bottomHeight,
                decoration: const BoxDecoration(border: Border(top: _line)),
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!compact || !narrow)
                      Align(
                        alignment: stacked
                            ? const Alignment(0, -.76)
                            : Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              pull == 1
                                  ? Icons.threesixty
                                  : Icons.swipe_outlined,
                              size: narrow ? 17 : 21,
                              color: const Color(0xff6c7165),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              pull == 1 ? '拖动画面，环绕欣赏' : '拖动纸环，控制开合',
                              style: TextStyle(
                                color: const Color(0xff6c7165),
                                fontSize: narrow ? 11 : 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    Align(
                      alignment: stacked
                          ? const Alignment(0, .4)
                          : Alignment.center,
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: narrow ? 98 : 146,
                                child: _Meter(pull, narrow),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _button(
                            '重置',
                            Icons.restart_alt,
                            onReset,
                            narrow,
                            iconOnly: tiny,
                          ),
                          SizedBox(width: narrow ? 6 : 10),
                          _button(
                            playing ? '暂停预览' : '自动预览',
                            playing ? Icons.pause : Icons.play_arrow,
                            onPlay,
                            narrow,
                            filled: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _button(
    String label,
    IconData icon,
    VoidCallback tap,
    bool small, {
    bool filled = false,
    bool iconOnly = false,
  }) {
    const dark = Color(0xff304a40);
    return OutlinedButton(
      onPressed: tap,
      style: OutlinedButton.styleFrom(
        foregroundColor: filled ? const Color(0xfffff9e9) : ink,
        backgroundColor: filled ? dark : paper,
        minimumSize: Size(40, small ? 39 : 42),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.symmetric(horizontal: small ? 10 : 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        side: BorderSide(color: filled ? dark : const Color(0xffbcbdb0)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: filled ? 17 : 19,
            semanticLabel: iconOnly ? label : null,
          ),
          if (!iconOnly) ...[
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(fontSize: small ? 12 : 13, letterSpacing: 1),
            ),
          ],
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    required this.size,
    required this.compact,
    required this.short,
  });
  final double size;
  final bool compact, short;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Container(color: rust, width: 26, height: 2),
          const SizedBox(width: 10),
          Text(
            '互动立体书',
            style: TextStyle(
              fontSize: compact ? 9 : 11,
              color: rust,
              letterSpacing: 3,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      SizedBox(height: short ? 5 : 10),
      Text(
        '纸上都市',
        style: TextStyle(
          fontFamily: _song,
          fontWeight: FontWeight.bold,
          height: 1.20,
          letterSpacing: size * .055,
          fontSize: size,
        ),
      ),
      if (!compact || size >= 33) ...[
        SizedBox(height: short ? 4 : 9),
        Text(
          '慢慢拉开，发现一个小小的世界。',
          style: TextStyle(
            fontFamily: _song,
            fontSize: (size * .25).clamp(short ? 12.0 : 14.0, 19.0),
            letterSpacing: 1.6,
            color: const Color(0xff5d6154),
          ),
        ),
      ],
    ],
  );
}

class _Meter extends StatelessWidget {
  const _Meter(this.pull, this.small);
  final double pull;
  final bool small;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            '展开程度',
            style: TextStyle(
              fontSize: small ? 10 : 11,
              letterSpacing: small ? 1 : 1.8,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text.rich(
                TextSpan(
                  text: '${(pull * 100).round()}',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontStyle: FontStyle.italic,
                    height: 1,
                    fontSize: small ? 20 : 24,
                    letterSpacing: 0,
                  ),
                  children: const [
                    TextSpan(
                      text: ' %',
                      style: TextStyle(
                        fontSize: 11,
                        fontStyle: FontStyle.normal,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      SizedBox(
        height: 8,
        child: LayoutBuilder(
          builder: (_, constraints) {
            final n = math.max(1, (constraints.maxWidth / 5).round());
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(n, (i) {
                final on = i < n * pull;
                return Container(
                  width: on ? 2 : 1,
                  color: on ? rust : const Color(0xffb5b8a9),
                );
              }),
            );
          },
        ),
      ),
    ],
  );
}

class _Mark extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    c.scale(size.width / 42);
    c.translate(0, 3.5);
    for (final (rgb, points) in [
      (0xffba6049, [2.0, 12.0, 14.0, 15.5, 20.8, 25.7, 9.1, 21.5]),
      (0xffcf7b60, [13.0, 3.0, 24.0, 8.5, 20.8, 25.7, 13.8, 15.6]),
      (0xff91513e, [24.0, 8.5, 31.0, 3.6, 28.0, 16.6, 20.8, 25.7]),
      (0xffd99273, [31.0, 12.8, 41.0, 9.6, 32.2, 21.6, 20.8, 25.7]),
    ]) {
      final shape = Path()..moveTo(points[0], points[1]);
      for (int i = 2; i < points.length; i += 2) {
        shape.lineTo(points[i], points[i + 1]);
      }
      c.drawPath(shape..close(), Paint()..color = Color(rgb));
    }
    c.drawPath(
      Path()
        ..moveTo(3.7, 23.7)
        ..lineTo(20.9, 30.2)
        ..lineTo(36.9, 24.1),
      Paint()
        ..color = const Color(0xff8d5748)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(_Mark oldDelegate) => false;
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'voyage.dart';

const _cream = Color(0xfffff6df), _gold = Color(0xffe6c48b);
const _micro = TextStyle(
  fontSize: 9,
  fontWeight: FontWeight.w600,
  letterSpacing: 1.65,
  color: _cream,
);
const _shadow = [
  Shadow(color: Color(0x88102928), blurRadius: 8, offset: Offset(0, 2)),
];
const _serif = TextStyle(
  fontFamily: 'Georgia',
  fontFamilyFallback: ['Times New Roman', 'serif'],
  color: _cream,
  shadows: _shadow,
);

class Instruments extends StatelessWidget {
  const Instruments(this.v, this.command, this.release, {super.key});
  final void Function(LogicalKeyboardKey) release;
  Widget _hold(IconData icon, LogicalKeyboardKey key) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Listener(
        onPointerDown: (_) => command(key),
        onPointerUp: (_) => release(key),
        onPointerCancel: (_) => release(key),
        child: CircleAvatar(
          backgroundColor: const Color(0x99172a29),
          foregroundColor: _cream,
          child: Icon(icon),
        ),
      ),
    );
  }

  final Voyage v;
  final void Function(LogicalKeyboardKey) command;

  Widget _field(
    IconData icon,
    String label,
    String value,
    LogicalKeyboardKey key,
    bool small,
  ) {
    return InkWell(
      onTap: () => command(key),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: small ? 8 : 16, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 17, color: _gold),
            const SizedBox(width: 8),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: _micro.copyWith(
                    fontSize: 8,
                    letterSpacing: 1.2,
                    color: const Color(0xffd2d5c6),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _cream,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      size: 15,
                      color: _cream,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(IconData icon, String title, LogicalKeyboardKey key) =>
      IconButton(
        visualDensity: VisualDensity.compact,
        tooltip: title,
        icon: Icon(icon, color: _cream, size: 18),
        onPressed: () => command(key),
      );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final x = size.width * .0345, y = size.height * .049;
    final mobile = size.width < 610, small = size.width < 810;
    final chapter = v.z < 155
        ? 0
        : v.z < 415
        ? 1
        : 2;
    final heading = (-v.yaw * 180 / math.pi).round() % 360;
    final compass = [
      'N',
      'NE',
      'E',
      'SE',
      'S',
      'SW',
      'W',
      'NW',
    ][(heading / 45).round() % 8];
    const divider = SizedBox(
      height: 24,
      child: VerticalDivider(width: 1, color: Color(0x40e3d5b2)),
    );
    final fields = <Widget>[
      _field(
        Icons.settings_outlined,
        'NAVIGATION',
        v.auto ? 'Autopilot' : 'Manual',
        LogicalKeyboardKey.keyP,
        small,
      ),
      divider,
      _field(
        Icons.visibility_outlined,
        'CAMERA',
        ['Follow', 'Orbit', 'Cinematic'][v.lens],
        LogicalKeyboardKey.keyC,
        small,
      ),
      divider,
      _field(
        Icons.wb_twilight,
        'LIGHT',
        ['Dawn', 'Overcast', 'Moonlight'][v.lighting],
        LogicalKeyboardKey.keyL,
        small,
      ),
    ];
    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _button(
          v.paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          'Pause / Resume  ·  Space',
          LogicalKeyboardKey.space,
        ),
        _button(Icons.replay, 'Reset  ·  R', LogicalKeyboardKey.keyR),
        _button(
          Icons.crop_16_9_outlined,
          'Hide interface  ·  H',
          LogicalKeyboardKey.keyH,
        ),
      ],
    );
    return Stack(
      children: [
        const Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x2b101b1a),
                    Colors.transparent,
                    Colors.transparent,
                    Color(0xa1071414),
                  ],
                  stops: [0, .21, .8, 1],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: x,
          top: y,
          child: IgnorePointer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.landscape_outlined,
                      size: 25,
                      color: _gold,
                    ),
                    Container(
                      width: 22,
                      height: 1,
                      color: _gold,
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    const Text('FJORD ATLAS', style: _micro),
                  ],
                ),
                Text(
                  'Northbound.',
                  style: _serif.copyWith(
                    fontSize: (size.width * .055).clamp(mobile ? 34 : 50, 91),
                    height: 1.15,
                    letterSpacing: -size.width * .0039,
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  children: [
                    Text(
                      ['I', 'II', 'III'][chapter],
                      style: _serif.copyWith(
                        fontSize: 16,
                        color: _gold,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    Text(
                      '    /    ${['The outer reach', 'The silver falls', 'The stone narrows'][chapter]}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: _cream,
                        letterSpacing: .35,
                        shadows: _shadow,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: x,
          top: y,
          child: IgnorePointer(
            child: Column(
              children: [
                CustomPaint(
                  size: Size.square(mobile ? 52 : 73),
                  painter: _Compass(v.yaw),
                ),
                const SizedBox(height: 5),
                Text(
                  '$compass  ·  ${heading.toString().padLeft(3, '0')}°',
                  style: _micro.copyWith(shadows: _shadow),
                ),
              ],
            ),
          ),
        ),
        if (mobile ||
            Theme.of(context).platform == TargetPlatform.iOS ||
            Theme.of(context).platform == TargetPlatform.android)
          Positioned(
            left: x,
            right: x,
            bottom: size.height * .043 + (mobile ? 136 : 103),
            child: Row(
              children: [
                _hold(Icons.chevron_left, LogicalKeyboardKey.keyA),
                _hold(Icons.chevron_right, LogicalKeyboardKey.keyD),
                const Spacer(),
                _hold(Icons.remove, LogicalKeyboardKey.keyS),
                _hold(Icons.add, LogicalKeyboardKey.keyW),
              ],
            ),
          ),
        Positioned(
          left: x,
          right: x,
          bottom: size.height * .043,
          child: Column(
            children: [
              Row(
                children: [
                  Container(width: 26, height: 1, color: _gold),
                  const SizedBox(width: 10),
                  const Text('HRAFNSUND FJORD', style: _micro),
                  const Spacer(),
                  if (!mobile) const Text('SPEED   ', style: _micro),
                  Text(
                    (v.speed * 1.94384).toStringAsFixed(1),
                    style: _serif.copyWith(
                      fontSize: 26,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                  Text(
                    ' kn',
                    style: _serif.copyWith(fontStyle: FontStyle.italic),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Material(
                color: const Color(0xe8172a29),
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  side: const BorderSide(color: Color(0x55dfd3ac)),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const SizedBox(width: 2),
                        if (!mobile) ...[
                          ...fields,
                          if (size.width > 960) ...[
                            divider,
                            const SizedBox(width: 20),
                            Text(
                              'A  D   Steer       W  S   Speed       ◉   Look',
                              style: _micro.copyWith(
                                letterSpacing: .8,
                                fontSize: 10,
                              ),
                            ),
                          ],
                          const Spacer(),
                          actions,
                          const SizedBox(width: 6),
                        ] else
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Row(children: [...fields]),
                            ),
                          ),
                      ],
                    ),
                    if (mobile) actions,
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Compass extends CustomPainter {
  const _Compass(this.angle);
  final double angle;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 76);
    canvas.rotate(angle);
    final paint = Paint()..color = const Color(0xaffff3d9);
    for (int i = 0; i < 60; i++) {
      canvas.drawLine(
        const Offset(0, -33),
        Offset(0, i % 5 == 0 ? -28 : -31),
        paint,
      );
      canvas.rotate(math.pi / 30);
    }
    final label = TextPainter(
      text: const TextSpan(text: 'N', style: _micro),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, const Offset(-4, -26));
    final needle = Path()
      ..moveTo(0, -15)
      ..lineTo(4, 4)
      ..lineTo(0, 1)
      ..lineTo(-4, 4)
      ..close();
    canvas.drawShadow(needle, Colors.black, 3, false);
    canvas.drawPath(needle, paint..color = _gold);
    canvas.rotate(math.pi);
    canvas.drawPath(needle, paint..color = const Color(0x995e5642));
  }

  @override
  bool shouldRepaint(_Compass old) => old.angle != angle;
}

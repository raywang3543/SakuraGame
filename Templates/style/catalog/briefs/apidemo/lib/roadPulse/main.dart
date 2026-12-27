import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'landscape.dart';
import 'score.dart';
import 'native_mix.dart' if (dart.library.js_interop) 'web_mix.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '夜驰电台',
    home: RoadPulse(),
  ),
);
const cream = Color(0xffffdc93);
const ink = Color(0xff130e24);
const white = Color(0xfffff7ee);
const icons = [
  Icons.wb_twilight_rounded,
  null,
  Icons.cloud_outlined,
  Icons.bolt_rounded,
];

class RoadPulse extends StatefulWidget {
  const RoadPulse({super.key});
  @override
  State<RoadPulse> createState() => _RoadPulseState();
}

class _RoadPulseState extends State<RoadPulse>
    with SingleTickerProviderStateMixin {
  final score = Score();
  Mixer? audio;
  bool playing = false, busy = false, failed = false, space = true;
  double vol = .7, previous = .7;
  final frame = ValueNotifier<int>(0);
  late final ticker = createTicker((_) => _sync());
  // Web Audio continues when a background tab stops receiving frame callbacks.
  Timer? _background;
  void _sync() {
    if (!playing) return;
    final a = audio!;
    final old = (score.to, score.waiting, score.fading, score.currentBar);
    final next = score.next;
    score.advance(a.position);
    if (next != score.next && score.automatic) a.queue(score);
    a.update(score);
    frame.value++;
    if (old != (score.to, score.waiting, score.fading, score.currentBar)) {
      setState(() {});
    }
  }

  @override
  void initState() {
    super.initState();
    rootBundle.load('$folder/bands.bin').then((v) {
      if (mounted) score.spectrum = Uint8List.sublistView(v);
    });
  }

  @override
  void dispose() {
    _background?.cancel();
    ticker.dispose();
    audio?.dispose();
    frame.dispose();
    super.dispose();
  }

  Future<void> toggle() async {
    if (busy) return;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (audio == null) {
        final a = Mixer();
        audio = a;
        await a.start(score, vol, space);
        if (!mounted) return;
        a.queue(score);
        a.space(space);
        a.volume(vol);
      } else if (playing) {
        await audio!.pause();
      } else {
        await audio!.resume();
      }
      if (!mounted) return;
      playing = !playing;
      if (playing) {
        ticker.start();
        _background = Timer.periodic(const Duration(seconds: 1), (_) {
          if (audio!.position - score.time > .5) _sync();
        });
      } else {
        _background?.cancel();
        ticker.stop();
      }
    } catch (e) {
      debugPrint('Road Pulse: $e');
      if (!mounted) return;
      _background?.cancel();
      audio?.dispose();
      audio = null;
      ticker.stop();
      playing = false;
      failed = true;
      score.begin(score.requested);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void choose(int i) {
    if (busy) return;
    if (audio == null) {
      setState(
        () => score
          ..setAutomatic(false)
          ..begin(i),
      );
      toggle();
      return;
    }
    final a = audio!;
    _sync();
    if (score.automatic || i != score.requested) {
      setState(() => score.select(i));
      a.queue(score);
    }
    if (!playing) toggle();
  }

  void _toggleAuto() {
    if (busy) return;
    _sync();
    setState(() => score.setAutomatic(!score.automatic));
    audio?.queue(score);
  }

  void volume(double v) {
    setState(() {
      vol = v;
      if (vol > 0) previous = v;
    });
    if (!busy) audio?.volume(v);
  }

  void spatial() {
    setState(() => space = !space);
    if (!busy) audio?.space(space);
  }

  String get detail {
    if (failed) return '音频加载失败，点击重试';
    if (busy) return '正在准备音频…';
    if (!playing) {
      return audio == null
          ? (score.automatic ? '点击播放，每 8 小节切换' : '点击播放或选择路况')
          : '已暂停';
    }
    if (score.waiting) return '下一小节  →  ${names[score.requested]}';
    if (score.fading) return '${names[score.from]}  →  ${names[score.to]}';
    if (score.automatic && score.currentBar == barsPerScene) {
      return '下一小节  →  ${names[score.destination]}';
    }
    if (!space) return '原声 · 空间音效已关';
    if (!kIsWeb) return spaces[score.to];
    return const [
      '环绕轻风 · 路旁掠过',
      '双侧回声 · 隧道反射',
      '头顶掠过 · 高空长混响',
      '前后穿行 · 近耳疾风',
    ][score.to];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ink,
    body: LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth, h = constraints.maxHeight;
        final narrow = w < 660;
        final short = h < 530;
        final pad = math.min(w * .047, 64.0);
        final bottom = short ? 10.0 : math.min(h * .046, 46.0);
        final row = short
            ? 43.0
            : narrow
            ? 54.0
            : 68.0;
        final gap = short ? 7.0 : 18.0;
        final dock =
            bottom +
            gap +
            row +
            (short
                ? 44
                : narrow
                ? 56
                : 64);
        final sceneH = math.max(130.0, (h - dock - 6) / .745);
        return Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: Landscape(score, playing, sceneH, repaint: frame),
              ),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Color(0xab040216),
                      Color(0x00040216),
                      Color(0x00040216),
                      Color(0xe309071a),
                      Color(0xff090818),
                    ],
                    stops: [
                      0,
                      .19,
                      ((h - dock) * .88 / h).clamp(.19, .8),
                      ((h - dock * .56) / h).clamp(.8, .97),
                      1,
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              left: pad,
              right: pad,
              top: short ? 5 : math.min(32, h * .041),
              child: SafeArea(
                bottom: false,
                child: _header(narrow || short, w),
              ),
            ),
            Positioned(
              bottom: bottom,
              left: pad,
              right: pad,
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _status(narrow, short),
                        SizedBox(height: gap),
                        Row(
                          children: [
                            for (int i = 0; i < 4; i++) ...[
                              if (i > 0) SizedBox(width: narrow ? 6 : 13),
                              Expanded(child: _button(i, narrow, short, row)),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
  Widget _header(bool compact, double width) {
    final tiny = width < 490;
    return Row(
      children: [
        if (!tiny) ...[
          CustomPaint(size: Size.square(compact ? 33 : 45), painter: _Mark()),
          const SizedBox(width: 13),
        ],
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '夜驰电台',
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: compact ? 18 : 24,
                    height: 1.15,
                    letterSpacing: 2,
                    color: white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'ROAD PULSE',
                  style: TextStyle(
                    fontSize: compact ? 8 : 10,
                    height: 1.1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: compact ? 2.2 : 3.3,
                    color: cream,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Material(
          color: const Color(0x76141028),
          shape: const StadiumBorder(
            side: BorderSide(color: Color(0x44ffffff)),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: spatial,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 16,
                vertical: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    kIsWeb
                        ? Icons.headphones_rounded
                        : Icons.spatial_audio_off_rounded,
                    size: 19,
                    color: space ? cream : white,
                  ),
                  SizedBox(width: compact ? 5 : 9),
                  Text(
                    kIsWeb ? (tiny ? 'HRTF' : 'HRTF 空间音效') : '空间音效',
                    style: TextStyle(
                      fontSize: compact ? 12 : 14,
                      color: white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 10),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 30,
                    height: 17,
                    alignment: space
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: space ? cream : const Color(0xff59536f),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: space ? ink : white,
                      ),
                      child: const SizedBox.square(dimension: 11),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: tiny ? 0 : 14),
        IconButton(
          tooltip: vol == 0 ? '恢复音量' : '静音',
          onPressed: () => volume(vol == 0 ? previous : 0),
          icon: Icon(
            vol == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            color: white,
            size: 23,
          ),
        ),
        if (width >= 390)
          SizedBox(
            width: tiny
                ? 61
                : compact
                ? 81
                : 112,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                padding: EdgeInsets.zero,
                activeColor: cream,
                inactiveColor: const Color(0x55ffffff),
                value: vol,
                onChanged: volume,
              ),
            ),
          ),
      ],
    );
  }

  Widget _autoButton(bool compact) {
    final enabled = score.automatic;
    final color = enabled ? cream : white;
    return Semantics(
      button: true,
      toggled: enabled,
      child: Material(
        color: enabled ? const Color(0x382f2031) : const Color(0x76141028),
        shape: StadiumBorder(
          side: BorderSide(color: enabled ? cream : const Color(0x66ffffff)),
        ),
        child: InkWell(
          onTap: _toggleAuto,
          customBorder: const StadiumBorder(),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 15,
              vertical: 8,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '自动驾驶',
                  style: TextStyle(
                    color: color,
                    fontSize: compact ? 12 : 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (enabled) ...[
                  const SizedBox(width: 7),
                  Text(
                    '${score.currentBar}/$barsPerScene',
                    style: TextStyle(
                      color: color,
                      fontSize: compact ? 12 : 14,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                Icon(
                  enabled ? Icons.toggle_on_rounded : Icons.toggle_off_outlined,
                  color: color,
                  size: compact ? 24 : 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _status(bool narrow, bool short) {
    final d = short
        ? 44.0
        : narrow
        ? 56.0
        : 64.0;
    return SizedBox(
      height: d,
      child: Row(
        children: [
          SizedBox.square(
            dimension: d - 2,
            child: IconButton.filled(
              tooltip: playing ? '暂停' : '播放',
              onPressed: toggle,
              style: IconButton.styleFrom(
                backgroundColor: white,
                foregroundColor: ink,
                padding: EdgeInsets.zero,
              ),
              icon: busy
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: ink,
                      ),
                    )
                  : Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      size: d * .61,
                    ),
            ),
          ),
          SizedBox(width: narrow ? 12 : 17),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  names[score.to],
                  style: TextStyle(
                    height: 1.15,
                    color: white,
                    fontSize: short
                        ? 17
                        : narrow
                        ? 21
                        : 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: short ? 3 : 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    detail,
                    style: TextStyle(
                      height: 1.2,
                      fontSize: short
                          ? 11
                          : narrow
                          ? 12
                          : 14,
                      color: score.waiting ? cream : const Color(0xffded6ed),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _autoButton(narrow || short),
          if (!narrow) ...[
            const SizedBox(width: 22),
            if (MediaQuery.sizeOf(context).width >= 880) ...[
              CustomPaint(
                size: Size(short ? 110 : 190, short ? 26 : 40),
                painter: _Meter(score, playing, frame),
              ),
              const SizedBox(width: 22),
            ],
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '128 BPM',
                  style: TextStyle(
                    color: white,
                    fontSize: narrow ? 13 : 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 7),
                CustomPaint(
                  size: Size(narrow ? 65 : 81, 5),
                  painter: _Beats(score, playing, frame),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _button(int i, bool narrow, bool short, double h) {
    final active = i == score.requested;
    final fg = active ? ink : white;
    final side = short
        ? 19.0
        : narrow
        ? 21.0
        : 26.0;
    final icon = i == 1
        ? CustomPaint(size: Size.square(side), painter: _Tunnel(fg))
        : Icon(icons[i], size: side, color: fg);
    final label = Text(
      names[i],
      style: TextStyle(
        height: 1.1,
        color: fg,
        fontWeight: FontWeight.w700,
        fontSize: narrow
            ? 12
            : short
            ? 14
            : 17,
        letterSpacing: narrow ? 0 : 1,
      ),
    );
    final radius = BorderRadius.circular(narrow ? 11 : 15);
    return Semantics(
      selected: active,
      button: true,
      child: Material(
        color: active ? cream : const Color(0xff211d36),
        shape: RoundedRectangleBorder(
          side: BorderSide(color: active ? cream : const Color(0xff514962)),
          borderRadius: radius,
        ),
        child: InkWell(
          onTap: () => choose(i),
          borderRadius: radius,
          child: SizedBox(
            height: h,
            child: Center(
              child: FittedBox(
                child: narrow
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [icon, const SizedBox(height: 4), label],
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [icon, const SizedBox(width: 12), label],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Meter extends CustomPainter {
  _Meter(this.s, this.playing, Listenable frame) : super(repaint: frame);
  final Score s;
  final bool playing;
  @override
  void paint(Canvas canvas, Size size) {
    for (int j = 0; j < 32; j++) {
      final y = playing ? s.bands[j] : .07;
      final dx = size.width / 32;
      final rect = Rect.fromCenter(
        center: Offset((j + .5) * dx, size.height * .5),
        width: dx * .54,
        height: 2 + y * y * size.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = Color.lerp(cream, const Color(0xffff6193), j / 31)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Meter old) => old.playing != playing;
}

class _Beats extends CustomPainter {
  _Beats(this.s, this.playing, Listenable frame) : super(repaint: frame);
  final Score s;
  final bool playing;
  @override
  void paint(Canvas canvas, Size size) {
    for (int j = 0; j < 4; j++) {
      final dx = size.width / 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(j * dx, 0, dx - 4, 5),
          const Radius.circular(3),
        ),
        Paint()
          ..color = playing && j == (s.time / beat).floor() % 4
              ? cream
              : const Color(0xff5d526c),
      );
    }
  }

  @override
  bool shouldRepaint(_Beats old) => old.playing != playing;
}

class _Mark extends CustomPainter {
  @override
  void paint(Canvas c, Size size) {
    final d = size.width;
    c.clipPath(Path()..addOval(Offset.zero & size));
    for (int i = 0; i < 8; i++) {
      c.drawRect(
        Rect.fromLTWH(0, d * i / 8, d, d * (.125 - i * .009)),
        Paint()..color = Color.lerp(cream, const Color(0xffff5089), i / 7)!,
      );
    }
  }

  @override
  bool shouldRepaint(_Mark old) => false;
}

class _Tunnel extends CustomPainter {
  _Tunnel(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final arch = Path()
      ..moveTo(2, 21)
      ..lineTo(2, 12)
      ..arcToPoint(const Offset(22, 12), radius: const Radius.circular(10))
      ..lineTo(22, 21)
      ..lineTo(18, 21)
      ..lineTo(18, 12)
      ..arcToPoint(
        const Offset(6, 12),
        radius: const Radius.circular(6),
        clockwise: false,
      )
      ..lineTo(6, 21)
      ..close();
    canvas.drawPath(arch, Paint()..color = color);
    for (final x in [-1, 1]) {
      canvas.drawLine(
        Offset(12 + x * 1.0, 13),
        Offset(12 + x * 3.0, 21),
        Paint()
          ..strokeWidth = 1.8
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_Tunnel old) => old.color != color;
}

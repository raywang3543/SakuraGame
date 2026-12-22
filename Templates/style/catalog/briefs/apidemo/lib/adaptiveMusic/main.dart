import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'music_director.dart';
import 'score.dart';
import 'skyline.dart';
import 'native_player.dart' if (dart.library.js_interop) 'web_player.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '动态分轨配乐',
    home: AdaptiveMusic(),
  ),
);

const mint = Color(0xff63e3cd);
const peach = Color(0xffff9f76);
const muted = Color(0xffa1afbf);
const panel = Color(0xff151e2a);
const line = Color(0xff2a3542);
IconData symbol(MusicState state) => switch (state) {
  MusicState.city => Icons.location_city_rounded,
  MusicState.roof => Icons.roofing_rounded,
  MusicState.flight => Icons.air_rounded,
  MusicState.threat => Icons.visibility_outlined,
  MusicState.assault => Icons.flash_on_rounded,
  MusicState.crest => Icons.local_fire_department_rounded,
};
const figures = TextStyle(fontFeatures: [FontFeature.tabularFigures()]);
String clock(double seconds) {
  final s = seconds.floor();
  return '${(s ~/ 60).toString().padLeft(2, "0")}:${(s % 60).toString().padLeft(2, "0")}';
}

class AdaptiveMusic extends StatefulWidget {
  const AdaptiveMusic({super.key});
  @override
  State<AdaptiveMusic> createState() => _AdaptiveMusicState();
}

class _AdaptiveMusicState extends State<AdaptiveMusic>
    with SingleTickerProviderStateMixin {
  Player? _player;
  final _director = MusicDirector();
  Uint8List? _peaks;
  bool _playing = false, _busy = false, _error = false;
  double _position = 0, _volume = .72, _savedVolume = .72;
  late final _ticker = createTicker((_) {
    final time = _player!.position;
    if (!_busy && _director.update(time)) _applyMix();
    setState(() => _position = time);
  });
  bool get _battle => _director.state.battle;
  Color get _accent => _battle ? peach : mint;
  double _gain(int i) => _busy || !_playing || _player == null
      ? _director.gains[i]
      : _player!.gain(i);

  @override
  void initState() {
    super.initState();
    rootBundle.load('$folder/peaks.bin').then((b) {
      if (mounted) setState(() => _peaks = Uint8List.sublistView(b));
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      if (_player == null) {
        _player = Player();
        await _player!.start(_director.gains, _volume, _position);
      } else if (_playing) {
        await _player!.pause();
      } else {
        await _player!.resume();
      }
      if (!mounted) return;
      _playing = !_playing;
      if (_playing) {
        _ticker.start();
      } else {
        _ticker.stop();
        _position = _player!.position;
      }
    } catch (e) {
      if (!mounted) return;
      debugPrint('音频启动失败 $e');
      _player?.dispose();
      _player = null;
      _ticker.stop();
      _playing = false;
      _error = true;
    }
    if (mounted) setState(() => _busy = false);
  }

  void _applyMix({int duration = fadeMs}) {
    _player?.mix(_director.gains, _playing ? duration : 0);
  }

  void _select(MusicState state) {
    if (_busy) return;
    setState(() => _director.select(state));
    _applyMix();
    if (!_playing) _toggle();
  }

  void _toggleTour() {
    if (_busy) return;
    if (_director.automatic) {
      setState(_director.stopTour);
      return;
    }
    setState(() => _director.startTour(_position));
    _applyMix();
    if (!_playing) _toggle();
  }

  void _seek(double value) {
    if (_busy) return;
    setState(() {
      _position = value.clamp(0, loop - .05);
      _director.seek(_position);
      _player?.seek(_position);
    });
  }

  void _adjust(int i, double v) {
    if (_busy) return;
    setState(() => _director.adjust(i, v));
    _applyMix(duration: 28);
  }

  void _setVolume(double v) {
    if (_busy) return;
    setState(() {
      _volume = v;
      if (v > 0) _savedVolume = v;
      _player?.volume(v);
    });
  }

  Widget _header(bool compact) => Row(
    children: [
      Icon(Icons.graphic_eq_rounded, size: compact ? 24 : 30, color: mint),
      const SizedBox(width: 9),
      Text(
        '动态分轨配乐',
        style: TextStyle(
          fontSize: compact ? 19 : 23,
          fontWeight: FontWeight.w700,
        ),
      ),
      const Spacer(),
      IconButton(
        tooltip: _volume == 0 ? '恢复声音' : '静音',
        onPressed: () => _setVolume(_volume == 0 ? _savedVolume : 0),
        icon: Icon(
          _volume == 0 ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          size: 21,
          color: muted,
        ),
      ),
      SizedBox(
        width: compact ? 74 : 110,
        child: Slider(value: _volume, onChanged: _setVolume, activeColor: mint),
      ),
    ],
  );

  Widget _cover(bool compact, double height) => ClipRRect(
    borderRadius: BorderRadius.circular(17),
    child: SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: fadeMs),
              tween: Tween(end: _battle ? 1.0 : 0.0),
              builder: (_, value, _) => CustomPaint(painter: Skyline(value)),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: compact ? 17 : 34),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _battle ? '北钟城区   /   战斗' : '北钟城区   /   探索',
                  style: TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w600,
                    fontSize: compact ? 12 : 14,
                    letterSpacing: 1.3,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  _battle ? '城墙之下' : '越过钟楼',
                  style: TextStyle(
                    fontSize: compact ? 30 : 39,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2,
                  ),
                ),
                Text(
                  '150 BPM    ·    4/4 拍    ·    64 小节',
                  style: TextStyle(
                    color: const Color(0xffd3dce6),
                    fontSize: compact ? 12 : 14,
                  ),
                ),
                SizedBox(height: compact ? 13 : 19),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filled(
                        tooltip: _playing ? '暂停' : '播放',
                        onPressed: _toggle,
                        style: IconButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: panel,
                          fixedSize: Size.square(compact ? 42 : 48),
                        ),
                        icon: _busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: panel,
                                ),
                              )
                            : Icon(
                                _playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                                size: 29,
                              ),
                      ),
                      IconButton(
                        tooltip: '回到开头',
                        onPressed: () => _seek(0),
                        icon: const Icon(Icons.skip_previous_rounded, size: 25),
                      ),
                      Text(
                        _error ? '播放失败，点击重试' : clock(_position),
                        style: figures.copyWith(
                          fontSize: compact ? 14 : 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (!_error)
                        Text(
                          '  /  01:42',
                          style: figures.copyWith(
                            color: const Color(0xffc1ccdb),
                            fontSize: compact ? 13 : 15,
                          ),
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
  );

  Widget _selector(bool compact) {
    Widget button(MusicState state) {
      final active = state == _director.state && !_director.custom;
      final color = state.battle ? peach : mint;
      return Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: TextButton.icon(
            style: TextButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              minimumSize: Size(0, compact ? 38 : 46),
              padding: EdgeInsets.zero,
              foregroundColor: active
                  ? const Color(0xff10202b)
                  : const Color(0xffd5deea),
              backgroundColor: active ? color : panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            onPressed: () => _select(state),
            icon: Icon(
              symbol(state),
              color: active ? panel : color,
              size: compact ? 16 : 20,
            ),
            label: Text(
              state.label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: compact ? 12 : 15,
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (
          int j = 0;
          j < MusicState.values.length;
          j += compact ? 3 : MusicState.values.length
        )
          Padding(
            padding: EdgeInsets.only(top: j == 0 ? 0 : 5),
            child: Row(
              children: [
                for (final state
                    in MusicState.values
                        .skip(j)
                        .take(compact ? 3 : MusicState.values.length))
                  button(state),
              ],
            ),
          ),
      ],
    );
  }

  Widget _autoButton(bool compact) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: _director.automatic ? mint : Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      minimumSize: const Size(0, 36),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    ),
    onPressed: _toggleTour,
    icon: Icon(
      _director.automatic ? Icons.toggle_on_rounded : Icons.toggle_off_outlined,
      size: 28,
    ),
    label: Text('自动演示', style: TextStyle(fontSize: compact ? 12 : 14)),
  );

  Widget _mixer(bool compact, double h) {
    final left = compact ? 84.0 : 176.0, right = compact ? 108.0 : 210.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          compact ? 10 : 20,
          10,
          compact ? 10 : 20,
          10,
        ),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  '同步分轨',
                  style: TextStyle(
                    fontSize: compact ? 15 : 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _director.custom
                      ? '手动混音'
                      : compact
                      ? '渐变 420 ms'
                      : '渐变 420 ms    ·    循环 102.4 s',
                  style: TextStyle(fontSize: compact ? 11 : 13, color: muted),
                ),
                const Spacer(),
                if (!compact)
                  const Text(
                    '每 4 小节切换',
                    style: TextStyle(fontSize: 12, color: muted),
                  ),
                const SizedBox(width: 5),
                _autoButton(compact),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                SizedBox(
                  width: left,
                  child: const Text(
                    '声部',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                Expanded(
                  child: LayoutBuilder(
                    builder: (_, box) {
                      final count = box.maxWidth >= 440
                          ? 8
                          : box.maxWidth >= 230
                          ? 4
                          : box.maxWidth >= 120
                          ? 2
                          : 1;
                      return SizedBox(
                        height: 16,
                        child: Stack(
                          children: [
                            for (int i = 0; i <= count; i++)
                              Positioned(
                                left: (i * box.maxWidth / count - 15).clamp(
                                  0.0,
                                  math.max(0.0, box.maxWidth - 30),
                                ),
                                child: Text(
                                  clock(loop * i / count),
                                  style: figures.copyWith(
                                    color: muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(
                  width: right,
                  child: const Text(
                    '相对增益',
                    textAlign: TextAlign.right,
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Stack(
              children: [
                Column(
                  children: [
                    for (int i = 0; i < 6; i++)
                      SizedBox(
                        height: h,
                        child: Row(
                          children: [
                            SizedBox(
                              width: left,
                              child: Row(
                                children: [
                                  Container(
                                    width: 3,
                                    height: h * .52,
                                    decoration: BoxDecoration(
                                      color: i < 3 ? mint : peach,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                  SizedBox(width: compact ? 6 : 12),
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tracks[i].$2,
                                        style: TextStyle(
                                          fontSize: compact ? 12 : 15,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (h >= 49)
                                        Text(
                                          tracks[i].$3,
                                          style: TextStyle(
                                            color: muted,
                                            fontSize: compact ? 10 : 12,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            SizedBox(
                              width: right,
                              child: Row(
                                children: [
                                  SizedBox(width: compact ? 6 : 18),
                                  Expanded(
                                    child: Slider(
                                      max: 1.25,
                                      value: _gain(i).clamp(0, 1.25),
                                      activeColor: i < 3 ? mint : peach,
                                      onChanged: (v) => _adjust(i, v),
                                    ),
                                  ),
                                  SizedBox(
                                    width: compact ? 37 : 52,
                                    child: Text(
                                      _gain(i).toStringAsFixed(2),
                                      textAlign: TextAlign.right,
                                      style: figures.copyWith(
                                        fontWeight: FontWeight.w600,
                                        fontSize: compact ? 12 : 15,
                                        color: _gain(i) < .005
                                            ? muted
                                            : i < 3
                                            ? mint
                                            : peach,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                Positioned.fill(
                  left: left,
                  right: right,
                  child: LayoutBuilder(
                    builder: (context, box) => MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (event) =>
                            _seek(event.localPosition.dx / box.maxWidth * loop),
                        child: CustomPaint(
                          painter: Waves(
                            _peaks,
                            _position,
                            List.generate(6, _gain),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData.dark().copyWith(
      sliderTheme: const SliderThemeData(
        trackHeight: 4,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
        inactiveTrackColor: Color(0xff374555),
        padding: EdgeInsets.symmetric(horizontal: 7),
      ),
    ),
    child: Scaffold(
      backgroundColor: const Color(0xff0c121b),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (_, box) {
            final compact = box.maxWidth < 780;
            final gap = compact ? 10.0 : 16.0;
            final cover = compact
                ? 168.0
                : (box.maxHeight * .24).clamp(178.0, 238.0);
            final row = ((box.maxHeight - cover - (compact ? 289 : 278)) / 6)
                .clamp(compact ? 48.0 : 50.0, 72.0);
            return SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1240),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 10 : 36,
                      vertical: gap,
                    ),
                    child: Column(
                      children: [
                        _header(compact),
                        SizedBox(height: gap * .7),
                        _cover(compact, cover),
                        SizedBox(height: gap),
                        _selector(compact),
                        SizedBox(height: gap),
                        _mixer(compact, row),
                        SizedBox(height: gap * .8),
                        Text(
                          compact
                              ? '点场景试听 · 点波形跳转 · 拖动推子混音'
                              : '点击场景切换配乐，点击波形跳转，拖动推子自由混音。再次点击场景可恢复预设。',
                          style: TextStyle(
                            fontSize: compact ? 11 : 13,
                            color: muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    ),
  );
}

class Waves extends CustomPainter {
  const Waves(this.peaks, this.time, this.gains);
  final Uint8List? peaks;
  final double time;
  final List<double> gains;
  @override
  bool shouldRepaint(Waves old) => true;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height / 6;
    final p = Paint();
    final n = math.min(1024, (w / 3).floor());
    for (int i = 0; i < 6; i++) {
      final base = i < 3 ? mint : peach;
      final gain = gains[i].clamp(0.0, 1.0);
      final rect = Rect.fromLTWH(0, h * i + 3, w, h - 6);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(5)),
        p..color = base.withValues(alpha: .04 + .06 * gain),
      );
      if (peaks == null) continue;
      p.color = base.withValues(alpha: .23 + .71 * gain);
      for (int j = 0; j < n; j++) {
        final a = peaks![1024 * i + (1024 * j ~/ n)] / 255;
        final v = (.04 + .96 * a) * (h - 11);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset((j + .5) * w / n, h * (i + .5)),
              width: w / n * .68,
              height: v,
            ),
            const Radius.circular(1),
          ),
          p,
        );
      }
    }
    for (int i = 1; i < 8; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w * i / 8, 0, 1, size.height),
        p..color = const Color(0x18ffffff),
      );
    }
    final x = w * time / loop;
    canvas.drawRect(
      Rect.fromLTWH(x - 1, 0, 2, size.height),
      p..color = Colors.white,
    );
    canvas.drawPath(
      Path()
        ..moveTo(x - 5, 0)
        ..lineTo(x + 5, 0)
        ..lineTo(x, 7)
        ..close(),
      p,
    );
  }
}

import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_scene/scene.dart' show Scene;
import 'package:material_ui/material_ui.dart';

import 'album.dart';
import 'puzzle/audio/sound.dart';
import 'puzzle/geometry.dart';
import 'puzzle/painting.dart';
import 'puzzle/session.dart';
import 'puzzle/stage.dart';

const cream = Color(0xfffff1d5),
    gold = Color(0xffffdd9e),
    ink = Color(0xff183d42);

class PuzzleGame extends StatefulWidget {
  const PuzzleGame({
    super.key,
    required this.model,
    this.icon = Icons.temple_buddhist_rounded,
    this.framing = const (yaw: -.42, pitch: .53, expandedSpan: 18.0),
  });
  final IconData icon;
  final PreviewFraming framing;
  final PuzzleModel model;
  @override
  State<PuzzleGame> createState() => _GameState();
}

class _GameState extends State<PuzzleGame> with SingleTickerProviderStateMixin {
  late final Ticker ticker = createTicker(
    (d) => game?.tick(d.inMicroseconds / 1e6),
  );
  Session? game;
  final sound = Soundscape();
  late final Future<void> audioReady = sound.prepare();
  String? failure;
  bool modal = false;
  final suppressMenu = kIsWeb && BrowserContextMenu.enabled;
  @override
  void initState() {
    super.initState();
    if (suppressMenu) BrowserContextMenu.disableContextMenu();
    HardwareKeyboard.instance.addHandler(keyEvent);
    load();
  }

  Future<void> load() async {
    Stage3D? stage;
    try {
      await Scene.initializeStaticResources();
      if (!mounted) return;
      final preload = audioReady;
      stage = Stage3D(widget.model);
      await stage.prepare();
      await preload;
      if (!mounted) {
        stage.dispose();
        return;
      }
      game = Session(stage, sound, refresh, widget.framing);
      if (!ticker.isActive) ticker.start();
      refresh();
    } catch (e, stack) {
      stage?.dispose();
      debugPrint('${widget.model.name}初始化失败 $e\n$stack');
      failure = e.toString();
      refresh();
    }
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  void release() {
    final old = game;
    game = null;
    if (old != null) {
      old.dispose();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        old.stage.dispose();
      });
    }
  }

  @override
  void dispose() {
    if (suppressMenu) BrowserContextMenu.enableContextMenu();
    HardwareKeyboard.instance.removeHandler(keyEvent);
    ticker.dispose();
    release();
    sound.close();
    super.dispose();
  }

  bool keyEvent(KeyEvent e) {
    final s = game;
    if (s == null ||
        modal ||
        !mounted ||
        ModalRoute.of(context)?.isCurrent == false ||
        e is KeyUpEvent) {
      return false;
    }
    if (e.logicalKey == LogicalKeyboardKey.keyQ ||
        e.logicalKey == LogicalKeyboardKey.keyE) {
      s.rotate(
        (e.logicalKey == LogicalKeyboardKey.keyQ ? -1 : 1) * math.pi / 12,
      );
      return true;
    }
    if (e.logicalKey == LogicalKeyboardKey.escape) {
      if (s.look) {
        s.toggleLook();
      } else {
        s.cancel();
      }
      return true;
    }
    return false;
  }

  Future<void> album() async {
    if (game == null || game!.busy) return;
    modal = true;
    await showDialog<void>(
      context: context,
      barrierColor: const Color(0xd0061d26),
      builder: (_) => Album(game!.stage),
    );
    modal = false;
  }

  Widget button(
    String text,
    VoidCallback? action, {
    IconData? icon,
    bool active = false,
    bool large = false,
    String? tooltip,
  }) {
    final small = game?.compact ?? false,
        thin = MediaQuery.sizeOf(context).width < 410;
    final justIcon = text.isEmpty;
    final height = large ? (small ? 46.0 : 54.0) : (small ? 37.0 : 43.0);
    final w = justIcon
        ? height
        : large
        ? (small ? 128.0 : 174.0)
        : 0.0;
    return Semantics(
      label: tooltip,
      button: true,
      child: TextButton(
        onPressed: action,
        style: TextButton.styleFrom(
          foregroundColor: active ? ink : cream,
          backgroundColor: active ? gold : const Color(0xaf113740),
          disabledForegroundColor: Colors.white30,
          minimumSize: Size(w, height),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: const StadiumBorder(),
          side: BorderSide(color: active ? gold : const Color(0x5ff7edc4)),
          padding: EdgeInsets.symmetric(
            horizontal: justIcon
                ? 0
                : small
                ? (thin ? 9 : 12)
                : 17,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Icon(
                icon,
                size: large
                    ? 22
                    : small
                    ? 16
                    : 19,
              ),
            if (icon != null && text.isNotEmpty) const SizedBox(width: 6),
            if (text.isNotEmpty)
              Text(
                text,
                style: TextStyle(
                  fontSize: large
                      ? (small ? 15 : 17)
                      : small
                      ? (thin ? 12 : 13)
                      : 14,
                  letterSpacing: large ? 1.7 : .25,
                  fontWeight: active ? FontWeight.bold : FontWeight.w500,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget controls(Session s, Size size) {
    final compact = s.compact, thin = size.width < 410, tiny = size.width < 370;
    final w = size.width, h = size.height;
    final pad = compact ? 14.0 : w * .033,
        top = compact ? 15.0 : h * .035,
        bottom = compact ? 16.0 : h * .04;
    final gap = SizedBox(width: compact ? 6 : 10);
    final count = s.board.joins;
    final stage = s.stage;
    final tip = s.look
        ? '拖动查看原貌 · 点击「返回」继续'
        : s.intro
        ? '拖动旋转视角 · 滚轮缩放'
        : s.finished
        ? '十片已合 · 仍可移动、旋转或撤回'
        : s.turn
        ? '拖动旋转单片或整组 · 点「移动」切回'
        : compact
        ? '拖动拼合 · 点「旋转」切换模式'
        : '左拖移动  ·  右拖旋转  ·  滚轮缩放  ·  拖空白平移';
    final narrow = w < 570;
    final loading = s.motion != null;
    return Stack(
      children: [
        Positioned(
          top: top,
          left: pad,
          child: Row(
            children: [
              if (!narrow) ...[
                Container(
                  width: compact ? 36 : 44,
                  height: compact ? 37 : 46,
                  decoration: BoxDecoration(
                    color: const Color(0xffba4a33),
                    border: Border.all(color: const Color(0xa9ffdfaa)),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Center(
                    child: Icon(widget.icon, color: cream, size: 28),
                  ),
                ),
                gap,
              ],
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.model.name,
                    style: TextStyle(
                      color: cream,
                      fontSize: compact ? (tiny ? 16 : 19) : 26,
                      letterSpacing: compact ? 1 : 4,
                      fontWeight: FontWeight.w600,
                      fontFamily: 'Songti SC',
                    ),
                  ),
                  if (!compact)
                    Text(
                      '曲面薄片　·　十片',
                      style: const TextStyle(
                        color: Color(0xdafcecc6),
                        fontSize: 10,
                        letterSpacing: 3,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (!s.intro)
          Positioned(
            top: top,
            left: 0,
            right: thin ? w * .14 : 0,
            child: Column(
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: '$count ',
                        style: TextStyle(
                          color: gold,
                          fontSize: compact ? 22 : 27,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextSpan(
                        text: compact ? '/ 9' : '/ 9   次拼合',
                        style: TextStyle(
                          fontSize: compact ? 13 : 14,
                          color: cream,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < 9; i++)
                      Container(
                        margin: EdgeInsets.symmetric(
                          horizontal: compact ? 1.4 : 2.6,
                        ),
                        width: compact ? (tiny ? 5 : 7) : 15,
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: i < count ? gold : Colors.white24,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        Positioned(
          right: pad,
          top: top,
          child: Row(
            children: [
              button(
                sound.label,
                () {
                  sound.toggle();
                  refresh();
                },
                icon: tiny
                    ? null
                    : sound.muted
                    ? Icons.music_off
                    : Icons.music_note,
              ),
              if (!s.intro) ...[
                gap,
                button('', s.restart, icon: Icons.restart_alt, tooltip: '重新打散'),
              ],
            ],
          ),
        ),
        if (!s.intro)
          Positioned(
            left: pad + 6,
            top: compact ? 67 : top + 70,
            child: Photos(stage, compact, album),
          ),
        if (s.toast.isNotEmpty)
          Positioned(
            left: compact ? 56 : 0,
            right: 0,
            top: compact ? 65 : top + 57,
            child: IgnorePointer(
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xab11363b),
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 6,
                    ),
                    child: Text(
                      s.toast,
                      style: TextStyle(
                        fontSize: compact ? 11 : 14,
                        letterSpacing: compact ? 0 : 1,
                        color: cream,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (s.intro)
          Positioned(
            left: compact ? 0 : pad,
            right: compact ? 0 : null,
            bottom: compact ? null : bottom,
            top: compact ? 62 : null,
            child: Text(
              '生成 ${stage.buildMs} ms　·　分片 ${stage.cutMs} ms',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xdcdef1de)),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          bottom:
              bottom + (s.intro ? (compact ? 57 : 68) : (compact ? 49 : 11)),
          child: IgnorePointer(
            child: Center(
              child: Text(
                tip,
                style: TextStyle(
                  color: cream,
                  letterSpacing: compact ? .25 : 1,
                  shadows: const [
                    Shadow(blurRadius: 6, color: Color(0xe4012233)),
                  ],
                  fontSize: compact ? 12 : 14,
                ),
              ),
            ),
          ),
        ),
        if (s.intro)
          Positioned(
            left: 0,
            right: 0,
            bottom: bottom,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                button(
                  s.opened ? '合拢查看' : '展开切面',
                  () {
                    s.opened = !s.opened;
                    refresh();
                  },
                  active: s.opened,
                  icon: Icons.layers_outlined,
                  large: true,
                ),
                gap,
                button('开始拼图', s.restart, large: true, active: true),
              ],
            ),
          )
        else ...[
          Positioned(
            left: pad,
            bottom: bottom,
            child: Row(
              children: [
                button(
                  s.look ? '返回' : '原貌',
                  loading ? null : s.toggleLook,
                  icon: thin ? null : Icons.visibility_outlined,
                  active: s.look,
                ),
                gap,
                button(
                  '',
                  loading || count == 0 || s.look ? null : s.undo,
                  icon: Icons.undo,
                  tooltip: '撤回拼合',
                ),
              ],
            ),
          ),
          Positioned(
            right: pad,
            bottom: bottom,
            child: Row(
              children: [
                button(
                  s.turn ? '移动' : '旋转',
                  s.look || loading
                      ? null
                      : () {
                          s.turn = !s.turn;
                          refresh();
                        },
                  icon: thin ? null : Icons.rotate_left,
                  active: s.turn,
                ),
                gap,
                button(
                  '',
                  s.fit,
                  icon: Icons.center_focus_strong,
                  tooltip: '查看全部',
                ),
                gap,
                button(
                  s.finished ? '再拼一次' : '示范拼合',
                  s.look || loading ? null : s.demo,
                  icon: tiny ? null : Icons.auto_awesome_outlined,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = game;
    return Scaffold(
      backgroundColor: ink,
      body: LayoutBuilder(
        builder: (context, c) {
          final size = c.biggest;
          s?.resize(size);
          return Stack(
            fit: StackFit.expand,
            children: [
              const RepaintBoundary(child: CustomPaint(painter: Valley())),
              if (s == null)
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (failure == null)
                        const CircularProgressIndicator(color: gold),
                      const SizedBox(height: 18),
                      Text(
                        failure ?? '正在生成${widget.model.name}与参考图…',
                        style: const TextStyle(color: cream),
                      ),
                      if (failure != null)
                        button('重试', () {
                          failure = null;
                          refresh();
                          load();
                        }),
                    ],
                  ),
                )
              else ...[
                Listener(
                  behavior: HitTestBehavior.opaque,
                  onPointerDown: (e) => s.down(
                    e.pointer,
                    e.localPosition,
                    e.buttons == kSecondaryMouseButton ||
                        HardwareKeyboard.instance.isShiftPressed,
                    forcePan: e.buttons == kMiddleMouseButton,
                  ),
                  onPointerMove: (e) => s.move(e.pointer, e.localPosition),
                  onPointerUp: (e) => s.up(e.pointer, e.localPosition),
                  onPointerCancel: (_) => s.cancel(),
                  onPointerSignal: (e) {
                    if (e is PointerScrollEvent) {
                      s.wheel(e.localPosition, e.scrollDelta.dy);
                    }
                  },
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: GamePaint(
                        s,
                        math.min(MediaQuery.devicePixelRatioOf(context), 1.6),
                      ),
                    ),
                  ),
                ),
                SafeArea(child: controls(s, size)),
              ],
            ],
          );
        },
      ),
    );
  }
}

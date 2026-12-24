import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import 'audio/sound.dart';
import 'audio/score.dart';
import 'board.dart';
import 'geometry.dart';
import 'pose.dart';
import 'stage.dart';

class Grip {
  final int pointer;
  final Offset point, pan;
  final Cluster? group;
  final Pose? start;
  final bool rotate;
  Grip(this.pointer, this.point, this.pan, this.group, this.start, this.rotate);
}

class SnapMotion {
  final Match match;
  final Pose before, from;
  final double at, duration;
  SnapMotion(this.match, this.before, this.from, this.at, this.duration);
}

typedef PreviewFraming = ({double yaw, double pitch, double expandedSpan});

class Session extends ChangeNotifier {
  final Stage3D stage;
  final Soundscape audio;
  final VoidCallback refresh;
  final Board board;
  final PreviewFraming framing;
  Session(this.stage, this.audio, this.refresh, this.framing)
    : board = Board(stage.pieces);
  Size size = Size.zero;
  Offset pan = Offset.zero;
  double zoom = 1, refZoom = 1, time = 0, spread = 0;
  bool look = false, turn = false, opened = false;
  bool get preview => look || board.groups.isEmpty;
  bool get finished => board.groups.length == 1;
  bool get intro => board.groups.isEmpty;
  bool get busy => motion != null || grip != null;
  bool get compact => size.width < 920 || size.height < 550;
  late final reference = Pose(
    V(0, 1.74, 0),
    Offset.zero,
    framing.yaw,
    framing.pitch,
  );
  double get scale => preview
      ? min(
              size.width * .84 / 25.7,
              size.height * .68 / (18 + spread * (framing.expandedSpan - 18)),
            ) *
            refZoom
      : zoom;
  Offset screen(Offset p) =>
      size.center(Offset.zero) + (p - (preview ? Offset.zero : pan)) * scale;
  double get magnet => (37 / zoom).clamp(2.05, 3.15);
  double? scatter, inside;
  Grip? grip;
  SnapMotion? motion;
  Match? hint;
  Cluster? flash;
  Offset? star;
  double flashTime = -10;
  double get phase => (time - flashTime) / (finished ? 1.5 : .89);
  String toast = '';
  double _until = 0;

  void message(String text, [double seconds = 1.7]) {
    toast = text;
    _until = time + seconds;
    refresh();
  }

  void resize(Size value) {
    if (value == size || value.isEmpty) return;
    size = value;
    cancel();
    if (!intro) fit();
  }

  void fit() {
    if (intro || look) {
      refZoom = 1;
      return;
    }
    double l = double.infinity, r = -l, t = l, b = r;
    for (final g in board.groups) {
      for (final i in g.ids) {
        final p = g.pose.project(stage.pieces.parts[i].center);
        l = min(l, p.dx);
        r = max(r, p.dx);
        t = min(t, p.dy);
        b = max(b, p.dy);
      }
    }
    pan = Offset((l + r) * .5, (t + b) * .5);
    final h = max(size.height * .52, size.height - (compact ? 175 : 182));
    zoom = min(
      min(size.width * .94 / (r - l + 11.6), h / (b - t + 10.9)),
      size.shortestSide / 15,
    );
  }

  void restart() {
    audio.start();
    audio.progress(0);
    audio.pick();
    board.scatter(size);
    look = turn = opened = false;
    grip = null;
    motion = null;
    flash = null;
    hint = null;
    inside = null;
    scatter = time;
    refZoom = 1;
    fit();
    message('十片自由移动 · 从任意相邻片开始', 2.2);
  }

  void undo() {
    if (busy || preview || board.history.isEmpty) return;
    board.undo();
    flash = null;
    audio.progress(board.joins);
    audio.pick();
    fit();
    message('已拆回上一次拼合前的两组');
  }

  void toggleLook() {
    if (busy) return;
    look = !look;
    refZoom = 1;
    scatter = null;
    flash = null;
    reference
      ..yaw = framing.yaw
      ..pitch = framing.pitch;
    message('');
  }

  void wheel(Offset p, double dy) {
    if (busy) return;
    final factor = exp(-dy * .00145);
    if (preview) {
      refZoom = (refZoom * factor).clamp(.55, 2.15);
      return;
    }
    final old = zoom;
    zoom = (zoom * factor).clamp(
      size.shortestSide / 135,
      size.shortestSide / 7,
    );
    pan += (p - size.center(Offset.zero)) * (1 / old - 1 / zoom);
  }

  void down(int id, Offset pos, bool rotate, {bool forcePan = false}) {
    if (busy) return;
    scatter = null;
    Cluster? g;
    if (!preview && !forcePan) {
      final near = pan + (pos - size.center(Offset.zero)) / zoom;
      final picked = stage.pick(near);
      for (final group in board.groups.reversed) {
        if (picked != null
            ? group.ids.contains(picked)
            : group.ids.any(
                (i) =>
                    (group.pose.project(stage.pieces.parts[i].center) - near)
                        .distance <
                    max(17 / zoom, 2.1),
              )) {
          g = group;
          break;
        }
      }
      if (g != null) {
        board.select(g);
        audio.pick();
      }
    }
    grip = Grip(
      id,
      pos,
      pan,
      g,
      preview ? reference.copy() : g?.pose.copy(),
      preview || rotate || turn,
    );
  }

  void move(int id, Offset pos) {
    final drag = grip;
    if (drag == null || id != drag.pointer) return;
    final delta = pos - drag.point, start = drag.start;
    if (start == null) {
      pan = drag.pan - delta / zoom;
      return;
    }
    final g = drag.group;
    final pose = g?.pose ?? reference;
    if (drag.rotate) {
      pose.yaw = start.yaw + delta.dx * .012;
      pose.pitch = (start.pitch + delta.dy * .008).clamp(-pi, pi);
      return;
    }
    pose.at = start.at + delta / zoom;
    final m = board.nearest(g!);
    if (m == null || m.distance > 1.85 * magnet || delta.distance < 5) {
      hint = null;
      inside = null;
      return;
    }
    if (hint?.target != m.target || m.distance > magnet * .62) inside = null;
    hint = m;
  }

  void up(int id, Offset pos) {
    if (grip?.pointer != id) return;
    move(id, pos);
    final m = hint;
    if (m != null && m.distance <= magnet) _snap(m);
    grip = null;
    hint = null;
    inside = null;
  }

  void cancel() {
    final d = grip;
    if (d != null) {
      if (d.group != null) {
        d.group!.pose = d.start!;
      } else if (d.start == null) {
        pan = d.pan;
      }
    }
    grip = null;
    hint = null;
    inside = null;
  }

  void rotate(double angle) {
    if (busy) return;
    final p = preview ? reference : board.selected?.pose;
    if (p != null) p.yaw += angle;
  }

  void demo() {
    if (preview || busy) return;
    if (finished) {
      restart();
      return;
    }
    scatter = null;
    final t =
        board.selected ??
        board.groups.reduce(
          (a, b) =>
              (a.pose.at - pan).distance < (b.pose.at - pan).distance ? a : b,
        );
    final pair = board.nearest(t);
    if (pair != null) {
      audio.pick();
      _snap(Match(pair.target, t, pair.edge, pair.distance), auto: true);
    }
  }

  Pose _magnetic(Match m) => m.moving.pose.blend(
    m.target.pose,
    m.edge.point,
    .94 * smooth(1 - m.distance / (magnet * 1.38)),
  );
  void _snap(Match m, {bool auto = false}) {
    final p = m.moving.pose;
    board.select(m.moving);
    motion = SnapMotion(
      m,
      grip?.start ?? p.copy(),
      auto ? p.copy() : _magnetic(m),
      time,
      auto ? .8 : .18,
    );
    grip = null;
    hint = null;
    inside = null;
    refresh();
  }

  void _finish(SnapMotion snap) {
    final g = board.merge(snap.match, snap.before);
    motion = null;
    flash = g;
    flashTime = time;
    final old = audio.stage;
    audio.progress(board.joins, chime: true);
    if (finished ||
        g.ids.any((i) {
          final p = screen(g.pose.project(stage.pieces.parts[i].center));
          return p.dx < 3 * zoom ||
              p.dx > size.width - 3 * zoom ||
              p.dy < 68 + 2 * zoom ||
              p.dy > size.height - 76 - 2 * zoom;
        })) {
      fit();
    }
    star = g.pose.project(snap.match.edge.point);
    final music = audio.stage != old && !audio.muted
        ? '　♫ ${labels[audio.stage]}加入'
        : '';
    message(
      finished ? '${stage.model.name}　·　完成' : '${g.ids.length} 片合为一组$music',
      finished ? 3 : 1.65,
    );
  }

  void tick(double now) {
    final dt = (now - time).clamp(0.0, .1);
    time = now;
    if (intro && grip == null) reference.yaw += dt * .048;
    spread += ((opened ? 1 : 0) - spread) * (1 - exp(-dt * 10));
    if (toast.isNotEmpty && now > _until) {
      toast = '';
      refresh();
    }
    final match = hint;
    if (match != null && match.distance < magnet * .62) {
      inside ??= now;
      if (now - inside! > .24) _snap(match);
    }
    final snap = motion;
    if (snap != null && now >= snap.at + snap.duration) _finish(snap);
    if (scatter != null && now - scatter! > .63) scatter = null;
    if (phase >= 1) flash = null;
    notifyListeners();
  }

  Pose display(Cluster g) {
    final s = scatter, snap = motion;
    if (s != null) {
      final pose = Pose(
        g.pose.pivot,
        reference.project(g.pose.pivot),
        reference.yaw,
        reference.pitch,
      );
      return pose.blend(
        g.pose,
        pose.pivot,
        1 - pow(1 - ((time - s) / .63).clamp(0.0, 1.0), 3).toDouble(),
      );
    }
    if (hint?.moving == g) return _magnetic(hint!);
    if (snap != null && snap.match.moving == g) {
      final t = smooth((time - snap.at) / snap.duration);
      final p = snap.from.blend(
        snap.match.target.pose,
        snap.match.edge.point,
        t,
      );
      if (snap.duration > .5) p.at -= Offset(0, 1.6 * sin(pi * t));
      return p;
    }
    return g.pose;
  }
}

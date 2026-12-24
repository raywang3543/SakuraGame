import 'dart:math';
import 'dart:ui';

import 'cut.dart';
import 'geometry.dart';
import 'pose.dart';

double smooth(double t) {
  final k = t.clamp(0.0, 1.0);
  return k * k * (3 - 2 * k);
}

class Cluster {
  final List<int> ids;
  Pose pose;
  Cluster(this.ids, this.pose);
  Cluster copy() => Cluster(ids, pose.copy());
}

class Match {
  final Cluster moving, target;
  final Boundary edge;
  final double distance;
  const Match(this.moving, this.target, this.edge, this.distance);
}

class Board {
  final Pieces pieces;
  Board(this.pieces);
  List<Cluster> groups = [];
  final history = <List<Cluster>>[];
  Cluster? selected;
  int get joins => history.length;
  void scatter(Size size, [Random? rng]) {
    final wide = size.aspectRatio > 1.13;
    final rows = size.aspectRatio > 1.95
        ? [5, 5]
        : wide
        ? [4, 3, 3]
        : size.aspectRatio < .67
        ? [2, 2, 2, 2, 2]
        : [3, 2, 2, 3];
    final random = rng ?? Random();
    final tiles = pieces.parts.toList()..shuffle(random);
    groups = [];
    history.clear();
    selected = null;
    for (int j = 0; j < rows.length; j++) {
      for (int i = 0; i < rows[j]; i++) {
        final p = tiles.removeLast();
        final x =
            (i - (rows[j] - 1) / 2) * (wide ? 14.0 : 12.3) +
            (j.isOdd ? .68 : -.68) +
            random.nextDouble() -
            .5;
        final y =
            (j - (rows.length - 1) / 2) * 11.86 + random.nextDouble() - .5;
        groups.add(
          Cluster(
            [p.id],
            Pose(
              p.center,
              Offset(x, y),
              -.38 + (random.nextDouble() - .5) * 1.45,
              .59,
            ),
          ),
        );
      }
    }
  }

  void select(Cluster g) {
    groups.remove(g);
    groups.add(g);
    selected = g;
  }

  Match? nearest(Cluster g) {
    Match? best;
    for (final e in pieces.links) {
      final a = g.ids.contains(e.a), b = g.ids.contains(e.b);
      if (a == b) continue;
      final target = groups.firstWhere((k) => k.ids.contains(a ? e.b : e.a));
      final u = g.pose, v = target.pose;
      double gap(V p) => (u.project(p) - v.project(p)).distance;
      final d = u.yaw - v.yaw;
      final turn = atan2(sin(d), cos(d)).abs() + (u.pitch - v.pitch).abs();
      final dist = min(
        gap(e.point) + .48 * turn,
        gap(pieces.parts[a ? e.a : e.b].center),
      );
      if (best == null || dist < best.distance) {
        best = Match(g, target, e, dist);
      }
    }
    return best;
  }

  Cluster merge(Match match, Pose start) {
    final g = match.moving, t = match.target;
    history.add([
      for (final k in groups)
        if (k == g) Cluster(k.ids, start.copy()) else k.copy(),
    ]);
    final ids = [...t.ids, ...g.ids];
    final center = V.zero();
    for (final id in ids) {
      center.add(pieces.parts[id].center);
    }
    center.scale(1 / ids.length);
    final pose = Pose(center, t.pose.project(center), t.pose.yaw, t.pose.pitch);
    final joined = Cluster(ids, pose);
    groups.remove(g);
    groups.remove(t);
    groups.add(joined);
    selected = joined;
    return joined;
  }

  void undo() {
    if (history.isEmpty) return;
    groups = history.removeLast();
    selected = groups.last;
  }
}

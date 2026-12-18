import 'dart:math' as math;
import 'dart:ui';

import 'asset.dart';

/// Unprojected map pixels. Both callbacks receive a canvas translated to the
/// actor's foot and lifted by the sampled terrain height. Only actors with
/// [reveal] ask covering scenery to fade and redraw a silhouette.
final class DualGridActor {
  const DualGridActor({
    required this.foot,
    required this.bounds,
    required this.draw,
    this.reveal,
  });
  final Offset foot;
  final Rect bounds;
  final void Function(Canvas) draw;
  final void Function(Canvas)? reveal;
}

final class DualGridProp {
  DualGridProp._(
    this.item,
    this.image,
    this.plane,
    this.layer,
    this._order,
    this.foot,
    this.bounds,
    this.mask,
  );
  final DualGridDecoration item;
  final Image image;
  final DualGridPlane plane;
  final int layer, _order;

  /// Sort in ground coordinates, even on slopes.
  final Offset foot;

  /// Projected rectangles in map pixels.
  final Rect bounds, mask;

  void paint(
    Canvas canvas, {
    double opacity = 1,
    FilterQuality quality = FilterQuality.low,
  }) {
    if (item.flip) {
      canvas.save();
      canvas.translate(bounds.center.dx * 2, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawImageRect(
      image,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
      bounds,
      Paint()
        ..filterQuality = quality
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    if (item.flip) canvas.restore();
  }
}

typedef _Entry = ({
  DualGridActor actor,
  Rect rect,
  Offset origin,
  int sequence,
});
typedef DualGridPropPainter = void Function(
  Canvas canvas,
  DualGridProp prop,
  double opacity,
);

/// Static spatial index for one map. Dynamic actors are submitted every frame.
/// Keep ground caching separate so props can interleave with individual actors.
final class DualGridDepth {
  DualGridDepth(this.asset, this._visible) {
    var order = 0;
    for (final (layer, data) in asset.layers.indexed) {
      if (data.plane == DualGridPlane.ground) continue;
      for (final item in data.items) {
        final image = asset.images[item.assetId]!;
        final w = image.width * item.scale, h = image.height * item.scale;
        final foot = Offset(item.x, item.y + h * (item.foot - .5));
        final center = Offset(item.x, item.y - asset.elevationAt(foot));
        final r = Rect.fromCenter(center: center, width: w, height: h);
        final m = item.occlusion;
        final mask = Rect.fromLTWH(
          r.left + (item.flip ? 1 - m.right : m.left) * w,
          r.top + m.top * h,
          m.width * w,
          m.height * h,
        );
        final prop = DualGridProp._(
          item,
          image,
          data.plane,
          layer,
          order++,
          foot,
          r,
          mask,
        );
        // Large sprites never allocate an unbounded number of bucket entries.
        if (w > _cell * 4 || h > _cell * 4) {
          _large.add(prop);
        } else {
          for (final key in _keys(r)) {
            (_bins[key] ??= []).add(prop);
          }
        }
      }
    }
  }
  final DualGridAsset asset;
  final bool Function(int) _visible;
  static const _cell = 192;
  final _bins = <(int, int), List<DualGridProp>>{};
  final _large = <DualGridProp>[];
  late final Rect _map = Rect.fromLTWH(
    0,
    0,
    (asset.width * asset.tileSize).toDouble(),
    (asset.height * asset.tileSize).toDouble(),
  );

  Iterable<(int, int)> _keys(Rect r) sync* {
    for (
      int y = (r.top / _cell).floor();
      y <= (r.bottom / _cell).floor();
      y++
    ) {
      for (
        int x = (r.left / _cell).floor();
        x <= (r.right / _cell).floor();
        x++
      ) {
        yield (x, y);
      }
    }
  }

  List<DualGridProp> query(Rect viewport) {
    final r = viewport.intersect(_map);
    if (r.isEmpty) return [];
    final seen = <DualGridProp>{};
    for (final key in _keys(r)) {
      final bucket = _bins[key];
      if (bucket != null) seen.addAll(bucket);
    }
    seen.addAll(_large);
    final list = seen
        .where((p) => _visible(p.layer) && p.bounds.overlaps(r))
        .toList();
    list.sort((a, b) {
      final plane = a.plane.index.compareTo(b.plane.index);
      if (plane != 0) return plane;
      if (a.plane == DualGridPlane.depth) {
        final dy = a.foot.dy.compareTo(b.foot.dy);
        if (dy != 0) return dy;
      }
      return a._order.compareTo(b._order);
    });
    return list;
  }

  /// The viewport, props and actor bounds share editor coordinates. Matching
  /// feet place actors in front. Foreground is always painted last.
  void render(
    Canvas canvas,
    Rect viewport,
    Iterable<DualGridActor> actors, {
    DualGridPropPainter? paintProp,
  }) {
    final view = viewport.intersect(_map);
    if (view.isEmpty) return;
    final props = query(view);
    final entries = <_Entry>[];
    for (final actor in actors) {
      final origin = actor.foot - Offset(0, asset.elevationAt(actor.foot));
      final rect = actor.bounds.shift(origin);
      if (rect.overlaps(view)) {
        entries.add((
          actor: actor,
          rect: rect,
          origin: origin,
          sequence: entries.length,
        ));
      }
    }
    if (props.isEmpty && entries.isEmpty) return;
    entries.sort((a, b) {
      final dy = a.actor.foot.dy.compareTo(b.actor.foot.dy);
      return dy != 0 ? dy : a.sequence.compareTo(b.sequence);
    });
    canvas.save();
    canvas.clipRect(view);
    var i = 0;
    // Reuse scenery buckets for the opposite lookup. Each friendly touches
    // only nearby props. A sprite spanning several buckets gets one entry.
    final coveredBy = <DualGridProp, List<_Entry>>{};
    void mark(_Entry e, DualGridProp p) {
      if (!_visible(p.layer) ||
          !p.mask.overlaps(e.rect) ||
          !p.mask.overlaps(view) ||
          (p.plane == DualGridPlane.depth && e.actor.foot.dy >= p.foot.dy))
        return;
      final list = coveredBy[p] ??= [];
      if (list.isEmpty || list.last.sequence != e.sequence) list.add(e);
    }

    void draw(_Entry e) {
      canvas.save();
      canvas.translate(e.origin.dx, e.origin.dy);
      e.actor.draw(canvas);
      canvas.restore();
      if (e.actor.reveal == null || props.isEmpty) return;
      for (final key in _keys(e.rect.intersect(view))) {
        final bucket = _bins[key];
        if (bucket != null) {
          for (final prop in bucket) {
            mark(e, prop);
          }
        }
      }
      for (final prop in _large) {
        mark(e, prop);
      }
    }

    for (final prop in props) {
      while (i < entries.length &&
          (prop.plane == DualGridPlane.foreground ||
              entries[i].actor.foot.dy < prop.foot.dy)) {
        draw(entries[i++]);
      }
      double coverage = 0;
      final covered = coveredBy[prop] ?? const <_Entry>[];
      Rect? clip;
      for (final e in covered) {
        final overlap = e.rect.intersect(prop.mask);
        clip = clip?.expandToInclude(overlap) ?? overlap;
        coverage = math.max(
          coverage,
          math.min(
            1,
            2 * overlap.width * overlap.height / (e.rect.width * e.rect.height),
          ),
        );
      }
      final opacity = 1 - (1 - prop.item.fade) * coverage;
      if (paintProp == null) {
        prop.paint(canvas, opacity: opacity);
      } else {
        paintProp(canvas, prop, opacity);
      }
      if (clip != null) {
        // Only reveal pixels actually behind the sprite, never transparent
        // holes between branches or untouched parts of a soldier.
        canvas.save();
        canvas.clipRect(clip);
        canvas.saveLayer(clip, Paint());
        for (final e in covered) {
          canvas.save();
          canvas.translate(e.origin.dx, e.origin.dy);
          e.actor.reveal!(canvas);
          canvas.restore();
        }
        if (prop.item.flip) {
          canvas.translate(prop.bounds.center.dx * 2, 0);
          canvas.scale(-1, 1);
        }
        canvas.drawImageRect(
          prop.image,
          Rect.fromLTWH(
            0,
            0,
            prop.image.width.toDouble(),
            prop.image.height.toDouble(),
          ),
          prop.bounds,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..filterQuality = FilterQuality.low,
        );
        canvas.restore();
        canvas.restore();
      }
    }
    while (i < entries.length) {
      draw(entries[i++]);
    }
    canvas.restore();
  }
}

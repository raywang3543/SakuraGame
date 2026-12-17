// Adapted from Bonfire 4.2.2. Copyright (c) 2018 Rafaelbarbosatec. See LICENSE.
part of '../../lighting.dart';

/// A polygon that blocks light, in **world coordinates**.
///
/// Register occluders once for tile maps:
///
/// ```dart
/// for (final tile in wallTiles) {
///   lights.addOccluder(
///     LightingOccluder.rect(tile.toRect()),
///   );
/// }
/// ```
///
/// and mark the lights that should respect them with
/// `LightingConfig(castShadows: true)`.
///
/// For moving obstacles prefer [WithLightingOcclusion], so the occluder follows
/// the component.
class LightingOccluder {
  /// Vertices of the polygon, in world coordinates. The polygon is closed
  /// automatically (the last point connects to the first one).
  final List<Vector2> _points;

  /// A snapshot. Modifying it cannot invalidate the spatial index.
  List<Vector2> get points => [for (final point in _points) point.clone()];

  /// Axis aligned bounds of [points]. Used to quickly discard occluders that
  /// are out of the light radius.
  final Rect bounds;

  /// Creates an occluder from a world space polygon.
  factory LightingOccluder(List<Vector2> points) {
    if (points.length < 3 ||
        points.any((p) => !p.x.isFinite || !p.y.isFinite)) {
      throw ArgumentError('An occluder needs at least three finite points');
    }
    final copy = List<Vector2>.unmodifiable(
      points.map((point) => point.clone()).toList(growable: false),
    );

    var minX = copy.first.x;
    var minY = copy.first.y;
    var maxX = copy.first.x;
    var maxY = copy.first.y;
    for (final point in copy) {
      minX = math.min(minX, point.x);
      minY = math.min(minY, point.y);
      maxX = math.max(maxX, point.x);
      maxY = math.max(maxY, point.y);
    }

    return LightingOccluder._(copy, Rect.fromLTRB(minX, minY, maxX, maxY));
  }

  LightingOccluder._(this._points, this.bounds);

  /// Creates a rectangular occluder from a world space [rect].
  factory LightingOccluder.rect(Rect rect) {
    return LightingOccluder([
      Vector2(rect.left, rect.top),
      Vector2(rect.right, rect.top),
      Vector2(rect.right, rect.bottom),
      Vector2(rect.left, rect.bottom),
    ]);
  }

  /// Creates a rectangular occluder centered on [center].
  factory LightingOccluder.centered(Vector2 center, Vector2 size) {
    return LightingOccluder.rect(
      Rect.fromCenter(
        center: Offset(center.x, center.y),
        width: size.x,
        height: size.y,
      ),
    );
  }
}

/// Mixin for components that should block light where they are.
///
/// The occluders are read every frame in world coordinates, so they can move
/// with the component:
///
/// ```dart
/// class Pillar extends PositionComponent with WithLightingOcclusion {
///   @override
///   List<LightingOccluder> get lightingOccluders => [
///         LightingOccluder.rect(toAbsoluteRect()),
///       ];
/// }
/// ```
///
/// Supply world coordinates, including parent transforms.
mixin WithLightingOcclusion on PositionComponent {
  @override
  void onMount() {
    super.onMount();
    _LightingMembers.of(this).blockers.add(this);
  }

  @override
  void onRemove() {
    _LightingMembers.of(this).blockers.remove(this);
    super.onRemove();
  }

  /// Occluders produced by this component, in world coordinates.
  List<LightingOccluder> get lightingOccluders;
}

/// Computes the region visible from [center], limited by [radius] and clipped
/// by [occluders].
///
/// The result is a polygon whose points are ordered by angle. Returns an empty
/// list when [radius] is not positive or when [center] is inside an occluder
/// (the light is completely hidden).
///
/// [rays] is the number of evenly spaced rays added to the rays that target the
/// corners of every occluder. Corners are always sampled, so even a low number
/// of rays keeps the silhouette recognizable.
List<Vector2> computeVisibilityPolygon({
  required Vector2 center,
  required double radius,
  required List<LightingOccluder> occluders,
  int rays = 64,
}) {
  if (radius <= 0) {
    return const [];
  }

  // An edge only intersects rays within the shorter arc between its ends.
  // Bucket these arcs once instead of testing every edge for every ray.
  const count = 64;
  const tau = 2 * math.pi;
  int bucket(double angle) => (angle * (count / tau)).floor() % count;
  final bins = List<List<_Segment>?>.filled(count, null);
  final corners = <double>{};
  for (final wall in occluders) {
    if (!_withinRadius(center, wall.bounds, radius)) continue;
    final points = wall._points;
    if (wall.bounds.contains(center.toOffset()) &&
        pointInPolygon(center, points)) {
      return const [];
    }
    var ax = points.last.x - center.x;
    var ay = points.last.y - center.y;
    var a = _normalizeAngle(math.atan2(ay, ax));
    for (final point in points) {
      final bx = point.x - center.x;
      final by = point.y - center.y;
      final b = _normalizeAngle(math.atan2(by, bx));
      corners.add(b);
      final segment = _Segment(ax, ay, bx - ax, by - ay);
      var start = math.min(a, b);
      var end = math.max(a, b);
      if (end - start > math.pi) {
        (start, end) = (end, start + tau);
      }
      final last = (end * (count / tau)).floor();
      for (var i = bucket(start); i <= last; i++) {
        (bins[i % count] ??= []).add(segment);
      }
      ax = bx;
      ay = by;
      a = b;
    }
  }
  if (corners.isEmpty) return _circlePolygon(center, radius, rays);

  final rayCount = math.max(8, rays);
  final angles = <double>[
    for (var i = 0; i < rayCount; i++) i * tau / rayCount,
    for (final a in corners) ...[
      _normalizeAngle(a - _cornerEpsilon),
      a,
      _normalizeAngle(a + _cornerEpsilon),
    ],
  ]..sort();

  final result = <Vector2>[];
  var previous = -1.0;
  for (final angle in angles) {
    if (angle == previous) continue;
    previous = angle;
    final dx = math.cos(angle);
    final dy = math.sin(angle);
    var distance = radius;
    final candidates = bins[bucket(angle)];
    if (candidates != null) {
      for (final edge in candidates) {
        final denominator = dx * edge.dy - dy * edge.dx;
        if (denominator.abs() < 1e-9) continue;
        final hit = edge.cross / denominator;
        if (hit <= _minDistance || hit >= distance) continue;
        final u = (edge.x * dy - edge.y * dx) / denominator;
        if (u >= -1e-9 && u <= 1 + 1e-9) distance = hit;
      }
    }
    result.add(Vector2(center.x + dx * distance, center.y + dy * distance));
  }
  return result;
}

/// Merges a grid of blocked cells into as few rectangles as possible.
///
/// Used by the Tiled integration: an occluder tile layer can have thousands of
/// tiles and one [LightingOccluder] per tile would cost four segments each
/// during shadow casting. Rows are merged into horizontal runs and identical
/// runs are merged vertically.
///
/// [cells] is indexed as `cells[row][column]`. The returned rectangles are in
/// world coordinates, using [tileWidth], [tileHeight] and [offsetX]/[offsetY].
List<Rect> mergeOccluderTileGrid({
  required List<List<bool>> cells,
  required double tileWidth,
  required double tileHeight,
  double offsetX = 0,
  double offsetY = 0,
}) {
  if (cells.isEmpty || tileWidth <= 0 || tileHeight <= 0) {
    return const [];
  }

  final blocked = [for (final row in cells) List<bool>.of(row)];
  final result = <Rect>[];

  for (var row = 0; row < blocked.length; row++) {
    final columns = blocked[row].length;
    var column = 0;

    while (column < columns) {
      if (!blocked[row][column]) {
        column++;
        continue;
      }

      final start = column;
      while (column < columns && blocked[row][column]) {
        column++;
      }
      final end = column;

      // Extend the run downwards while the same span is fully blocked.
      var height = 1;
      while (row + height < blocked.length) {
        final next = blocked[row + height];
        var full = next.length >= end;
        if (full) {
          for (var c = start; c < end; c++) {
            if (!next[c]) {
              full = false;
              break;
            }
          }
        }
        if (!full) {
          break;
        }
        height++;
      }

      for (var r = row; r < row + height; r++) {
        for (var c = start; c < end; c++) {
          blocked[r][c] = false;
        }
      }

      result.add(
        Rect.fromLTWH(
          offsetX + start * tileWidth,
          offsetY + row * tileHeight,
          (end - start) * tileWidth,
          height * tileHeight,
        ),
      );
    }
  }

  return result;
}

/// Whether [point] is inside the polygon defined by [polygon].
///
/// Uses the even-odd rule, so it works with concave polygons as well.
bool pointInPolygon(Vector2 point, List<Vector2> polygon) {
  if (polygon.length < 3) {
    return false;
  }

  var inside = false;
  for (var i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    final xi = polygon[i].x;
    final yi = polygon[i].y;
    final xj = polygon[j].x;
    final yj = polygon[j].y;

    final intersects =
        (yi > point.y) != (yj > point.y) &&
        point.x < (xj - xi) * (point.y - yi) / (yj - yi) + xi;
    if (intersects) {
      inside = !inside;
    }
  }
  return inside;
}

const double _cornerEpsilon = 0.0002;
const double _minDistance = 0.001;

/// Wraps [angle] into the `[0, 2π)` range.
double _normalizeAngle(double angle) {
  const tau = math.pi * 2;
  var result = angle % tau;
  if (result < 0) {
    result += tau;
  }
  return result;
}

List<Vector2> _circlePolygon(Vector2 center, double radius, int rays) {
  final count = math.max(8, rays);
  return List<Vector2>.generate(count, (index) {
    final angle = (index / count) * math.pi * 2;
    return center + Vector2(math.cos(angle), math.sin(angle)) * radius;
  }, growable: false);
}

bool _withinRadius(Vector2 point, Rect rect, double radius) {
  final dx = math.max(math.max(rect.left - point.x, 0.0), point.x - rect.right);
  final dy = math.max(math.max(rect.top - point.y, 0.0), point.y - rect.bottom);
  return dx * dx + dy * dy <= radius * radius;
}

class _Segment {
  _Segment(this.x, this.y, this.dx, this.dy) : cross = x * dy - y * dx;
  final double x, y, dx, dy, cross;
}

part of '../../lighting.dart';

/// Static walls are indexed by world-space cells. Very large walls stay in
/// a separate set so a long boundary cannot allocate millions of cells.
class _WallIndex {
  static const _cellSize = 256;
  static const _maxCells = 256;
  final walls = <LightingOccluder>{};
  final _large = <LightingOccluder>{};
  final _cells = <(int, int), Set<LightingOccluder>>{};

  Iterable<(int, int)> _keys(Rect rect) sync* {
    final x0 = (rect.left / _cellSize).floor();
    final y0 = (rect.top / _cellSize).floor();
    final x1 = (rect.right / _cellSize).floor();
    final y1 = (rect.bottom / _cellSize).floor();
    if ((x1 - x0 + 1) * (y1 - y0 + 1) > _maxCells) return;
    for (var x = x0; x <= x1; x++) {
      for (var y = y0; y <= y1; y++) {
        yield (x, y);
      }
    }
  }

  void add(LightingOccluder wall) {
    if (!walls.add(wall)) return;
    var indexed = false;
    for (final key in _keys(wall.bounds)) {
      (_cells[key] ??= {}).add(wall);
      indexed = true;
    }
    if (!indexed) _large.add(wall);
  }

  bool remove(LightingOccluder wall) {
    if (!walls.remove(wall)) return false;
    if (!_large.remove(wall)) {
      for (final key in _keys(wall.bounds)) {
        final bucket = _cells[key]!..remove(wall);
        if (bucket.isEmpty) _cells.remove(key);
      }
    }
    return true;
  }

  Iterable<LightingOccluder> query(Vector2 center, double radius) {
    if (walls.length < 16) return walls;
    final result = <LightingOccluder>{..._large};
    var indexed = false;
    final area = Rect.fromCircle(center: center.toOffset(), radius: radius);
    for (final key in _keys(area)) {
      indexed = true;
      final bucket = _cells[key];
      if (bucket != null) result.addAll(bucket);
    }
    return indexed ? result : walls;
  }
}

class _Shadow {
  const _Shadow(
    this.center,
    this.radius,
    this.quality,
    this.clip, {
    this.blocked = false,
  });

  final Offset center;
  final double radius;
  final LightingQuality quality;
  final Path? clip;
  final bool blocked;
}

/// Cache just the visibility polygon, independent of tint, cone angle and
/// camera. An entry is weakly owned by its light, never by a previous world.
class _Shadows {
  final index = _WallIndex();
  Expando<_Shadow> _cache = Expando();
  int computations = 0;
  void invalidate() => _cache = Expando();

  _Shadow resolve(
    Object owner,
    Vector2 center,
    double radius,
    LightingQuality quality,
    List<LightingOccluder> moving,
  ) {
    final local = [
      for (final wall in moving)
        if (_withinRadius(center, wall.bounds, radius)) wall,
    ];
    final origin = center.toOffset();
    if (local.isEmpty) {
      final cached = _cache[owner];
      if (cached != null &&
          cached.center == origin &&
          cached.radius == radius &&
          cached.quality == quality) {
        return cached;
      }
    }
    final isStatic = local.isEmpty;
    for (final wall in index.query(center, radius)) {
      if (_withinRadius(center, wall.bounds, radius)) local.add(wall);
    }
    Path? clip;
    var blocked = false;
    if (local.isNotEmpty) {
      computations++;
      final points = computeVisibilityPolygon(
        center: center,
        radius: radius,
        occluders: local,
        rays: quality.shadowRays,
      );
      blocked = points.isEmpty;
      if (!blocked) {
        clip = Path()..addPolygon([for (final p in points) p.toOffset()], true);
      }
    }
    final shadow = _Shadow(origin, radius, quality, clip, blocked: blocked);
    if (isStatic) _cache[owner] = shadow;
    return shadow;
  }
}

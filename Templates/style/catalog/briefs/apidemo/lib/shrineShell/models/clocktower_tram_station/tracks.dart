part of 'model.dart';

const _bend = 9.2, _halfRoad = 1.12, _straight = 5.0;
const _run = _bend * _quarter + 2 * _straight;

// Distance along the two tangents and their quarter-circle, in source units.
V _rail(double distance, double offset, double height) {
  final radius = _bend + offset;
  if (distance <= _straight) return V(-8 + distance, height, -3 + radius);
  if (distance >= _run - _straight) {
    return V(-3 + radius, height, -8 + _run - distance);
  }
  final a = (distance - _straight) / _bend;
  return V(-3 + radius * math.sin(a), height, -3 + radius * math.cos(a));
}

extension _PermanentWay on _Station {
  void tracks() {
    // The display plinth is an exterior skin. Cutting it creates no walls
    // between the puzzle pieces.
    for (int i = 0; i < 4; i++) {
      place(0, 0, 0, i * _quarter, () {
        panel(0, -.72, 8, 16, 1.58, 0x594147);
        box(0, -.16, 8, .16 + 16, .24, .18, _shadow);
        box(0, -.317, 8, 16.25, .15, .22, 0x75534b);
        box(0, -1.55, 7.94, 16, .19, .16, 0x3e3136);
        for (final x in [-4.95, 0.0, 4.95]) {
          panel(x, -.94, 8.012, 4.35, .72, 0x412c33);
          for (final y in [-.56, -1.32]) {
            panel(x, y, 8.02, 4.47, .048, 0x876457);
          }
        }
        box(7.96, -.94, 7.96, .09, 1.04, .09, _gold);
      });
    }
    quad(
      V(-8, -1.645, -8),
      V(8, -1.645, -8),
      V(8, -1.645, 8),
      V(-8, -1.645, 8),
      0x3e3136,
    );
    pavements();
    // Individually laid setts follow the curve between the kerbs.
    const cobbles = [0xa2918a, 0xb2a397, 0x90827e, 0xc1afa0, 0xa5978d];
    for (int j = 0; j < 10; j++) {
      final start = -_halfRoad + j * .224;
      for (int i = 0; i < 84; i++) {
        final a = _run * i / 84, b = _run * (i + 1) / 84;
        quad(
          _rail(a, start, 0),
          _rail(a, start + .224, 0),
          _rail(b, start + .224, 0),
          _rail(b, start, 0),
          cobbles[(i * 7 + j * 3 + i * j) % 5],
          Ink.stone,
        );
      }
    }
    for (final s in _both) {
      for (int i = 0; i < 84; i++) {
        final a = _run * i / 84, b = _run * (i + 1) / 84;
        void ribbon(double offset, double width, double y, int color) {
          final l = s * offset - width / 2, r = l + width;
          quad(
            _rail(a, l, y),
            _rail(a, r, y),
            _rail(b, r, y),
            _rail(b, l, y),
            color,
          );
        }

        ribbon(.525, .147, .021, 0x3b383c);
        ribbon(.56, .075, .036, 0x909799);
        ribbon(.578, .018, .038, 0xede0c4);
        ribbon(1.2, .22, .185, i % 3 == 0 ? 0xbda995 : 0xd2c1ae);
        final curb = s * _halfRoad;
        quad(
          _rail(a, curb, 0),
          _rail(b, curb, 0),
          _rail(b, curb, .185),
          _rail(a, curb, .185),
          _shadow,
        );
      }
    }
    for (double d = .8; d < _run - .4; d += 1.25) {
      quad(
        _rail(d, -.66, .009),
        _rail(d, .66, .009),
        _rail(d + .09, .66, .009),
        _rail(d + .09, -.66, .009),
        0x877165,
      );
    }
    overhead();
  }

  void pavements() {
    const edge = -3 + _bend - _halfRoad, outer = -3 + _bend + _halfRoad;
    void slab(double left, double back, double right, double front) {
      plane(
        (left + right) / 2,
        _walk,
        (back + front) / 2,
        right - left,
        front - back,
        0xecd6b7,
        Ink.stone,
      );
    }

    slab(-8, -8, -3, edge);
    slab(-3, -8, edge, -3);
    slab(-8, outer, -3, 8);
    slab(outer, -8, 8, -3);
    final center = V(-3, _walk, -3);
    V border(int i) {
      final a = i * _quarter / 48, dx = math.sin(a), dz = math.cos(a);
      return center + V(dx, 0, dz) * (11 / math.max(dx, dz));
    }

    for (int i = 0; i < 48; i++) {
      final a = _straight + _bend * i * _quarter / 48,
          b = _straight + _bend * (i + 1) * _quarter / 48;
      tri(
        center,
        _rail(a, -_halfRoad, _walk),
        _rail(b, -_halfRoad, _walk),
        0xecd6b7,
      );
      quad(
        _rail(a, _halfRoad, _walk),
        border(i),
        border(i + 1),
        _rail(b, _halfRoad, _walk),
        0xecd6b7,
        Ink.stone,
      );
    }
    // Staggered paving joints stop at the tramway on each side.
    for (int i = 0; i < 32; i++) {
      for (int j = 0; j < 32; j++) {
        final x = -7.75 + .5 * i, z = -7.75 + .5 * j;
        final dx = math.max(0.0, x + 3), dz = math.max(0.0, z + 3);
        if ((math.sqrt(dx * dx + dz * dz) - _bend).abs() < 1.53) continue;
        plane(
          x,
          _walk + .003,
          z,
          .49,
          .49,
          const [
            0xe2cdb2,
            0xe9d3b6,
            0xe5cdb1,
            0xefd9bb,
          ][(i * 17 + j * 29 + i * j) % 4],
        );
      }
    }
  }

  void overhead() {
    const poles = [1.65, 8.75, 15.7, 22.8];
    for (final d in poles) {
      final p = _rail(d, -1.46, _walk);
      final a = ((d - _straight) / _bend).clamp(0.0, _quarter);
      place(p.x, p.y, p.z, a, () {
        post(0, 0, 0, .15, .11, .22, _iron);
        post(0, .22, 0, .115, .085, .62, _pine);
        post(0, .84, 0, .068, .044, 3.22, _pine);
        post(0, 4.06, 0, .072, 0, .26, _gold);
        box(0, 3.96, .78, .04, .045, 1.56, _iron);
        beam(V(0, 4.18, 0), V(0, 3.96, 1.28), .014, _iron);
        beam(V(0, 3.48, 0), V(0, 3.95, .91), .022, _iron);
        box(0, 3.32, -.22, .04, .04, .44, _iron);
        post(0, 3.05, -.42, .06, .09, .22, _amber);
        post(0, 3.27, -.42, .13, 0, .13, _green);
      }, pin: true);
    }
    V wire(int i, bool upper) {
      final d = poles.first + (poles.last - poles.first) * i / 48;
      final nearest = poles.map((s) => (s - d).abs()).reduce(math.min);
      return _rail(
        d,
        0,
        upper ? 4.09 - math.min(.15, nearest * nearest * .011) : 3.88,
      );
    }

    for (int i = 0; i < 48; i++) {
      for (final high in [false, true]) {
        beam(wire(i, high), wire(i + 1, high), high ? .01 : .015, _iron);
      }
      if (i % 4 == 2) beam(wire(i, false), wire(i, true), .009, _iron);
    }
  }
}

part of 'model.dart';

const _titanium = 0xa4b3c0,
    _steel = 0x425568,
    _black = 0x151e28,
    _iron = 0x2d3b48,
    _edge = 0xd1dbe1,
    _copper = 0xb4774e,
    _blue = 0x80ebff,
    _satin = 0x73889b;

void _ring(
  Workshop b,
  int color,
  double l,
  double r,
  double y,
  double h, {
  double angle = 0,
  double sweep = tau,
}) {
  final segments = max(2, (sweep * 12).ceil());
  b.lathe(
    0,
    0,
    0,
    [(l, y), (r, y), (r, h), (l, h), (l, y)],
    color,
    n: segments,
    start: angle - sweep / 2,
    sweep: sweep,
  );
  if (sweep < tau) {
    for (final s in sides) {
      final a = angle + s * sweep / 2;
      b.quad(
        radial(l, y, a),
        radial(r, y, a),
        radial(r, h, a),
        radial(l, h, a),
        color,
      );
    }
  }
}

void _chassis(Workshop b) {
  b.lathe(
    0,
    0,
    0,
    [
      (0, -2.22),
      (3.36, -2.22),
      (3.58, -2.18),
      (3.66, -2.11),
      (3.66, -1.97),
      (3.39, -1.82),
      (0, -1.82),
    ],
    _iron,
    n: 72,
  );
  for (final (material, l, r, y, h) in const [
    (_satin, 3.54, 3.67, -2.025, -1.97),
    (_steel, 2.72, 3.39, -1.84, -1.42),
    (_black, 1.16, 3.21, -1.81, -1.37),
    (_iron, 2.23, 4.16, -1.42, -.89),
    (_edge, 2.24, 2.52, -1.03, -.96),
    (_satin, 3.83, 4.178, -1.09, -.992),
    (_black, 3.32, 4.53, 1.01, 1.286),
    (_edge, 3.25, 3.42, 1.174, 1.303),
    (_steel, 3.24, 3.37, 1.06, 1.158),
  ]) {
    _ring(b, material, l, r, y, h);
  }
  for (int i = 0; i < 8; i++) {
    final a = .45 + i * pi / 4, bay = a + pi / 8;
    b.lathe(
      0,
      0,
      0,
      [
        (3.43, 1.264),
        (4.38, 1.158),
        (4.605, 1.21),
        (4.637, 1.343),
        (4.463, 1.51),
        (4.271, 1.585),
        (3.605, 1.585),
        (3.435, 1.489),
        (3.381, 1.382),
        (3.43, 1.264),
      ],
      i % 4 == 2 ? _satin : _titanium,
      n: 14,
      start: a - .371,
      sweep: .742,
    );
    _ring(b, _steel, 4.079, 4.152, 1.574, 1.607, angle: a, sweep: .66);
    _ring(b, _edge, 4.158, 4.203, 1.576, 1.598, angle: a, sweep: .66);
    _ring(b, _black, 3.58, 3.79, 1.557, 1.596, angle: a - .029, sweep: .286);
    for (int j = 0; j < 9; j++) {
      _ring(
        b,
        _satin,
        3.596,
        3.774,
        1.59,
        1.619,
        angle: a - .147 + j * .029,
        sweep: .011,
      );
    }
    if (i % 3 == 0) {
      _ring(
        b,
        0xe69243,
        4.395,
        4.558,
        1.432,
        1.519,
        angle: a + .202,
        sweep: .194,
      );
    }
    for (final s in sides) {
      for (final r in [3.74, 4.25]) {
        final p = radial(r, 1.58, a + s * .29);
        b.post(p.x, p.y, p.z, .071, .053, _black, n: 6);
        b.post(p.x, p.y + .052, p.z, .038, .013, _satin, n: 6);
      }
    }
    b.at(0, 0, 0, a, () {
      final path = [
        V(0, -.96, 3.78),
        V(0, -.66, 3.932),
        V(0, .27, 3.51),
        V(0, .58, 3.54),
        V(0, 1.095, 4.115),
      ];
      for (final x in [-.226, .226]) {
        final v = V(x, 0, 0);
        for (int j = 1; j < path.length; j++) {
          final p = path[j - 1] + v, q = path[j] + v;
          b.quad(p, q, q + V(0, 0, .39), p + V(0, 0, .39), _steel);
          if (x > 0) {
            final o = V(0, 0, .39), w = V(2 * x, 0, 0);
            b.quad(p, p - w, q - w, q, _iron);
            b.quad(p + o, q + o, q + o - w, p + o - w, _iron);
          }
        }
        b.path(path.map((p) => p + v + V(0, 0, .39)).toList(), .067, _titanium);
      }
      for (final h in [-.79, .41]) {
        b.box(0, h, h < 0 ? 4.26 : 3.91, .315, .143, .064, _satin);
      }
    });
    _ring(b, _black, 4.14, 4.243, -1.287, -1.096, angle: bay, sweep: .46);
    for (int j = -5; j <= 5; j++) {
      _ring(
        b,
        _satin,
        4.221,
        4.28,
        -1.253,
        -1.11,
        angle: bay + j * .039,
        sweep: .015,
      );
    }
    for (final lane in [0.0, .115]) {
      final pipe = <V>[
        for (final (r, y, t) in const [
          (3.83, -.92, -.21),
          (4.03, -.65, -.21),
          (4.16, -.54, -.154),
          (4.18, -.51, .106),
          (4.09, -.418, .166),
          (3.99, .27, .218),
          (3.98, 1.05, .211),
        ])
          radial(r, y + lane, bay + (t - lane * .54) * (i.isEven ? 1 : -1)),
      ];
      b.path(pipe, .052, lane == 0 ? _copper : _satin, n: 7);
    }
  }
}

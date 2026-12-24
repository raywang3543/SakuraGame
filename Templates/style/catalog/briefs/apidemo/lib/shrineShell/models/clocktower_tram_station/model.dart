import 'dart:math' as math;

import '../../puzzle/geometry.dart';

part 'architecture.dart';
part 'tower.dart';
part 'shops.dart';
part 'tracks.dart';
part 'tram.dart';
part 'street.dart';
part 'partition.dart';

/// A snapshot of the station in works/clocktower-tram-station/index.html.
/// Sampling once keeps the three photos, seams and moving props in sync.
class ClocktowerTramStation implements PuzzleModel {
  const ClocktowerTramStation({this.elapsedSeconds = 0});
  final double elapsedSeconds;

  @override
  String get name => '复古钟楼电车站';

  @override
  List<ViewAngle> get cameras => const [
    (label: '街角', yaw: -math.pi / 4, pitch: .45, span: 19.6),
    (label: '背面', yaw: 2.55, pitch: .38, span: 19.2),
    (label: '俯视', yaw: 0, pitch: math.pi / 2, span: 11.7),
  ];

  @override
  Field get field => _surfaceField;

  @override
  List<Face> generate() {
    if (!elapsedSeconds.isFinite) throw ArgumentError.value(elapsedSeconds);
    final station = _Station();
    station.tracks();
    station.place(
      -2.1,
      _walk,
      -2.1,
      0,
      () => station.tower(610 + elapsedSeconds * .35),
    );
    station.place(0, _walk, 0, 0, station.shops);
    station.tram(elapsedSeconds);
    station.place(0, _walk, 0, 0, station.street);
    return station.faces;
  }
}

// The HTML uses a 16-unit square and a 20.8-unit tower. Keep construction
// dimensions in its local space. Convert to the puzzle's view space once.
const _scale = .64, _ground = -2.8, _walk = .16;
const _quarter = math.pi / 2, _tau = math.pi * 2;
const _both = [-1.0, 1.0];
const _stone = 0xebe0cd,
    _ivory = 0xf4ecdc,
    _shadow = 0xc2b29e,
    _brick = 0xa24637,
    _ridge = 0xd96e46,
    _copper = 0x3b7b64,
    _green = 0x225a44,
    _jade = 0x2b6d53,
    _pine = 0x1a4234,
    _iron = 0x1e352e,
    _cream = 0xf7f0e2,
    _gold = 0xdcb256,
    _wood = 0x7b4c32,
    _red = 0xb73e35,
    _amber = 0xffdf94;

class _Station extends Builder3D {
  V _origin = V(0, _ground, 0);
  double _yaw = 0, _cos = _scale, _sin = 0;
  V _world(V p) => V(
    _origin.x + _cos * p.x + _sin * p.z,
    _origin.y + p.y * _scale,
    _origin.z + _cos * p.z - _sin * p.x,
  );

  // Only small fittings are kept whole. The architecture and paving are
  // ordinary cuttable faces, including at nested local transforms.
  void place(
    double x,
    double y,
    double z,
    double yaw,
    void Function() build, {
    bool pin = false,
  }) {
    final before = (
      origin: _origin,
      yaw: _yaw,
      cosine: _cos,
      sine: _sin,
      anchor: foot,
    );
    _origin = _world(V(x, y, z));
    _yaw += yaw;
    _cos = math.cos(_yaw) * _scale;
    _sin = math.sin(_yaw) * _scale;
    if (pin) foot = _origin;
    build();
    _origin = before.origin;
    _yaw = before.yaw;
    _cos = before.cosine;
    _sin = before.sine;
    foot = before.anchor;
  }

  @override
  void tri(V a, V b, V c, int color) =>
      super.tri(_world(a), _world(b), _world(c), color);
  @override
  void quad(
    V a,
    V b,
    V c,
    V d,
    int color, [
    Ink ink = Ink.solid,
    double u0 = 0,
    double v0 = 0,
    double u1 = 1,
    double v1 = 1,
  ]) => super.quad(
    _world(a),
    _world(b),
    _world(c),
    _world(d),
    color,
    ink,
    u0,
    v0,
    u1,
    v1,
  );

  void panel(double x, double y, double z, double w, double h, int color) {
    quad(
      V(x - w / 2, y - h / 2, z),
      V(x + w / 2, y - h / 2, z),
      V(x + w / 2, y + h / 2, z),
      V(x - w / 2, y + h / 2, z),
      color,
    );
  }

  void post(
    double x,
    double y,
    double z,
    double base,
    double top,
    double height,
    int color, {
    int sides = 8,
    double angle = 0,
  }) {
    V edge(int i, double radius, double level) {
      final a = angle + _tau * i / sides;
      return V(x + radius * math.sin(a), level, z + radius * math.cos(a));
    }

    final lo = V(x, y, z), hi = V(x, y + height, z);
    for (int i = 0; i < sides; i++) {
      final j = (i + 1) % sides;
      final a = edge(i, base, y), b = edge(j, base, y);
      tri(lo, b, a, color);
      if (top == 0) {
        tri(a, b, hi, color);
      } else {
        final c = edge(j, top, hi.y), d = edge(i, top, hi.y);
        quad(a, b, c, d, color);
        tri(hi, d, c, color);
      }
    }
  }

  void beam(V a, V b, double radius, int color) =>
      rod(a, b, radius, color, sides: 5);
}

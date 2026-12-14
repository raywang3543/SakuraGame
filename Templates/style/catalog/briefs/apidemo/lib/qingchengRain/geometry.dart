import 'dart:math';
import 'dart:typed_data';

import 'package:vector_math/vector_math.dart' show Vector3;

import 'trail.dart';

part 'forest.dart';
part 'valley.dart';

final up = Vector3(0, 1, 0);
final east = Vector3(1, 0, 0);
final south = Vector3(0, 0, 1);

// Separate CPU geometry generation from the render isolate. Colors are
// linear, UV1 carries material type and per-vertex ambient occlusion.
class Batch {
  final pos = <double>[],
      norm = <double>[],
      uv = <double>[],
      attr = <double>[],
      rgb = <double>[];
  final idx = <int>[];
  int kind = 0;
  double shade = 1;
  void paint(int hex, int surface, [double value = 1]) {
    kind = surface;
    shade = value;
    double channel(int shift) =>
        pow(((hex >> shift) & 255) / 255, 2.2).toDouble();
    r = channel(16);
    g = channel(8);
    b = channel(0);
  }

  double r = 1, g = 1, b = 1;
  int point(Vector3 p, Vector3 n, double u, double v, [double ao = 1]) {
    pos
      ..add(p.x)
      ..add(p.y)
      ..add(p.z);
    norm
      ..add(n.x)
      ..add(n.y)
      ..add(n.z);
    uv
      ..add(u)
      ..add(v);
    attr
      ..add(kind.toDouble())
      ..add(ao * shade);
    rgb
      ..add(r)
      ..add(g)
      ..add(b)
      ..add(1);
    return pos.length ~/ 3 - 1;
  }

  void face(int a, int b, int c, int d) => idx.addAll([a, b, c, a, c, d]);
  void quad(
    Vector3 a,
    Vector3 b,
    Vector3 c,
    Vector3 d, {
    double base = 1,
    Vector3? normal,
  }) {
    final n = normal ?? (b - a).cross(d - a).normalized();
    final i = point(a, n, 0, 0, base);
    point(b, n, 1, 0, base);
    point(c, n, 1, 1);
    point(d, n, 0, 1);
    face(i, i + 1, i + 2, i + 3);
  }

  void pole(Vector3 a, Vector3 b, double lo, double hi, {int count = 6}) {
    final axis = (b - a).normalized();
    final x = axis.cross(axis.y.abs() > .94 ? east : up).normalized(),
        z = axis.cross(x);
    for (int i = 0; i <= count; i++) {
      final n = x * cos(tau * i / count) + z * sin(tau * i / count);
      final j = point(a + n * lo, n, i / count, 0, .78);
      point(b + n * hi, n, i / count, 1);
      if (i > 0) face(j - 2, j, j + 1, j - 1);
    }
  }

  Buffers pack() => Buffers(
    Float32List.fromList(pos),
    Float32List.fromList(norm),
    Float32List.fromList(uv),
    Float32List.fromList(attr),
    Float32List.fromList(rgb),
    Uint32List.fromList(idx),
  );
}

class Buffers {
  const Buffers(this.pos, this.norm, this.uv, this.attr, this.rgb, this.idx);
  final Float32List pos, norm, uv, attr, rgb;
  final Uint32List idx;
}

class ReachBuilder {
  ReachBuilder(this.id) : random = Random(id * 1471 + 1901);
  final int id;
  final Random random;
  final land = Batch(), leaf = Batch(), water = Batch();
  double get begin => id * reach;
  double r([double limit = 1]) => random.nextDouble() * limit;
  double sign() => random.nextBool() ? 1 : -1;
  int pick(List<int> colors) => colors[random.nextInt(colors.length)];
  List<Buffers> build() {
    terrain();
    pathway();
    banks();
    woodland();
    return [land.pack(), leaf.pack(), water.pack()];
  }
}

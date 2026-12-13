import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

const assets = 'lib/giantTreehouse/assets';
const tau = 2 * math.pi;

Vector4 linearColor(int rgb) {
  double channel(int shift) =>
      math.pow(((rgb >> shift) & 255) / 255, 2.2).toDouble();
  return Vector4(channel(16), channel(8), channel(0), 1);
}

// Geometry templates are stored once. The layout reuses them for such
// details as book spines, stair balusters, flower petals and ivy leaves.
class _Shape {
  _Shape(ByteData data, List entry) {
    final offset = data.offsetInBytes + (entry[1] as int);
    count = entry[2];
    positions = Float32List.view(data.buffer, offset, count * 3);
    normals = Float32List.view(data.buffer, offset + count * 12, count * 3);
    uv = Float32List.view(data.buffer, offset + count * 24, count * 2);
    indices = Uint32List.view(data.buffer, offset + count * 32, entry[3]);
  }
  late final int count;
  late final Float32List positions, normals, uv;
  late final Uint32List indices;
}

class _Finish {
  _Finish(List entry)
    : color = linearColor(entry[0]),
      tile = entry[1].toDouble(),
      repeatX = entry[2].toDouble(),
      repeatY = entry[3].toDouble(),
      glow = entry[4].toDouble();
  final Vector4 color;
  final double tile, repeatX, repeatY, glow;
}

class Furnishings {
  Furnishings._(Map<String, dynamic> layout, ByteData binary)
    : _shapes = [for (final item in layout['shapes']) _Shape(binary, item)],
      _palette = {
        for (final entry in (layout['palette'] as Map).entries)
          entry.key: _Finish(entry.value),
      },
      _groups = layout['groups'],
      _crown = layout['crown'];

  static Future<Furnishings> read() async {
    final layout = jsonDecode(
      await rootBundle.loadString('$assets/layout.json'),
    );
    return Furnishings._(layout, await rootBundle.load('$assets/shapes.bin'));
  }

  final List<_Shape> _shapes;
  final Map<String, _Finish> _palette;
  final List _groups;
  final int _crown;

  MeshGeometry crownCore() {
    final g = _shapes[_crown];
    final tags = Float32List(g.count * 2);
    for (int i = 0; i < g.count; i++) {
      tags[2 * i] = -1;
    }
    return MeshGeometry.fromArrays(
      positions: g.positions,
      normals: g.normals,
      indices: g.indices,
      texCoords1: tags,
      retainCpuData: false,
    );
  }

  Future<List<Motion>> assemble(
    Scene scene,
    PreprocessedMaterial finish,
  ) async {
    final motions = <Motion>[];
    for (final group in _groups) {
      final List? motion = group['motion'];
      final pivot = motion == null
          ? Vector3.zero()
          : Vector3.array(
              motion
                  .skip(motion.length - 3)
                  .map<double>((v) => v.toDouble())
                  .toList(),
            );
      final node = Node(
        name: group['name'],
        mesh: Mesh(_combine(group['parts'], pivot), finish),
      )..position = pivot;
      scene.add(node);
      if (motion != null) {
        motions.add(
          Motion(
            node,
            pivot,
            motion[0],
            motion[1].toDouble(),
            motion[0] == 'vine' ? motion[2].toDouble() : 0,
          ),
        );
      } else {
        await Future<void>.delayed(Duration.zero);
      }
    }
    return motions;
  }

  // Bake each rigid assembly in its own pivot space. A whole room then
  // draws in a single batch even when its parts use different atlas tiles.
  MeshGeometry _combine(List parts, Vector3 pivot) {
    int vertices = 0, indexCount = 0;
    for (final part in parts) {
      final shape = _shapes[part[0]];
      vertices += shape.count;
      indexCount += shape.indices.length;
    }
    final positions = Float32List(vertices * 3),
        normals = Float32List(vertices * 3);
    final uv = Float32List(vertices * 2), tags = Float32List(vertices * 2);
    final colors = Float32List(vertices * 4);
    final indices = Uint32List(indexCount);
    int base = 0, next = 0;
    final point = Vector3.zero(), normal = Vector3.zero();
    for (final part in parts) {
      final shape = _shapes[part[0]];
      final finish = _palette[part[1]]!;
      final color = finish.color.clone();
      if (part[2] != null) color.multiply(linearColor(part[2]));
      final m = Matrix4.identity();
      for (int c = 0; c < 4; c++) {
        for (int r = 0; r < 3; r++) {
          m.setEntry(r, c, part[3 + c * 3 + r].toDouble());
        }
      }
      final rotation = Matrix3.identity()..copyNormalMatrix(m);
      for (int j = 0; j < shape.count; j++) {
        final i = base + j;
        point.copyFromArray(shape.positions, 3 * j);
        m.transform3(point);
        point.sub(pivot);
        normal.copyFromArray(shape.normals, 3 * j);
        rotation.transform(normal);
        normal.normalize();
        positions.setAll(i * 3, point.storage);
        normals.setAll(i * 3, normal.storage);
        colors.setAll(i * 4, color.storage);
        uv[i * 2] = shape.uv[j * 2] * finish.repeatX;
        uv[i * 2 + 1] = -shape.uv[j * 2 + 1] * finish.repeatY;
        tags[i * 2] = finish.tile;
        tags[i * 2 + 1] = finish.glow;
      }
      for (final index in shape.indices) {
        indices[next++] = base + index;
      }
      base += shape.count;
    }
    return MeshGeometry.fromArrays(
      positions: positions,
      normals: normals,
      texCoords: uv,
      texCoords1: tags,
      colors: colors,
      indices: indices,
      retainCpuData: false,
    );
  }
}

class Motion {
  Motion(this.node, this.anchor, this.kind, this.phase, this.amplitude);
  final Node node;
  final Vector3 anchor;
  final String kind;
  final double phase, amplitude;
  void tick(double t) {
    switch (kind) {
      case 'vine':
        node.rotation = Quaternion.euler(
          0,
          math.cos(t * .92 + phase * 1.2) * amplitude * .7,
          math.sin(t * 1.15 + phase) * amplitude,
        );
      case 'lamp':
        node.rotation = Quaternion.euler(
          0,
          math.cos(t * 1.15 + phase * 1.3) * .03,
          math.sin(t * 1.45 + phase) * .045,
        );
      case 'flame':
        final stretch =
            1 +
            .16 * math.sin(t * 8.5 + phase) +
            .08 * math.cos(t * 13 + phase);
        final width = 1 / math.sqrt(stretch);
        node.scale = Vector3(width, stretch, width);
        node.position = anchor + Vector3(0, (stretch - 1) * .06, 0);
    }
  }
}

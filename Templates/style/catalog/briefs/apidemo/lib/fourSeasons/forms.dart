import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

const root = 'lib/fourSeasons';
Vector3 xyz(List row, int i) =>
    Vector3(row[i].toDouble(), row[i + 1].toDouble(), row[i + 2].toDouble());
Quaternion orientation(List row, int i) => Quaternion(
  row[i].toDouble(),
  row[i + 1].toDouble(),
  row[i + 2].toDouble(),
  row[i + 3].toDouble(),
);

class Forms {
  Forms._(this.layout, this.data);
  final Map<String, dynamic> layout;
  final ByteData data;

  static Future<Forms> read() async => Forms._(
    jsonDecode(await rootBundle.loadString('$root/assets/garden.json')),
    await rootBundle.load('$root/assets/forms.bin'),
  );

  Float32List floats(int offset, int count) =>
      Float32List.view(data.buffer, data.offsetInBytes + offset, count);

  // Each mesh stores planar position, normal, colour, UV and material tags,
  // then triangle indices, optional instance matrices and linear RGB tints.
  MeshGeometry _mesh(List spec) {
    final int start = spec[0], n = spec[1];
    return MeshGeometry.fromArrays(
      positions: floats(start, 3 * n),
      normals: floats(start + 12 * n, 3 * n),
      colors: floats(start + 24 * n, 4 * n),
      texCoords: floats(start + 40 * n, 2 * n),
      texCoords1: floats(start + 48 * n, 2 * n),
      indices: Uint32List.view(
        data.buffer,
        data.offsetInBytes + start + 56 * n,
        spec[2],
      ),
      retainCpuData: false,
    );
  }

  final nodes = <String, Node>{};
  final batches = <String, InstancedMesh>{};

  void assemble(
    Scene scene,
    PreprocessedMaterial garden,
    PreprocessedMaterial pond,
  ) {
    const fixed = {'stones', 'grass', 'rushes'};
    const casts = {'clay', 'bark', 'stones', 'canopy', 'snow'};
    for (final MapEntry entry in (layout['meshes'] as Map).entries) {
      final String key = entry.key;
      final List spec = entry.value;
      final geometry = _mesh(spec);
      final material = key == 'water' || key.startsWith('crack')
          ? pond
          : garden;
      final Node node;
      if (spec.length == 3) {
        node = Node(name: key, mesh: Mesh(geometry, material));
      } else {
        final int count = spec[3];
        final int offset = spec[0] + spec[1] * 56 + spec[2] * 4;
        final batch = InstancedMesh(geometry: geometry, material: material);
        final rgb = spec.length > 4
            ? floats(offset + (fixed.contains(key) ? 64 * count : 0), count * 3)
            : null;
        for (int i = 0; i < count; i++) {
          final m = fixed.contains(key)
              ? Matrix4.fromFloat32List(floats(offset + i * 64, 16))
              : Matrix4.identity();
          batch.addInstance(
            m,
            color: rgb == null
                ? null
                : Vector4(rgb[3 * i], rgb[3 * i + 1], rgb[3 * i + 2], 1),
          );
        }
        batches[key] = batch;
        node = Node(name: key)..addComponent(InstancedMeshComponent(batch));
      }
      if (!casts.contains(key)) node.shadowCastingMode = ShadowCastingMode.off;
      nodes[key] = node;
      scene.add(node);
    }
  }
}

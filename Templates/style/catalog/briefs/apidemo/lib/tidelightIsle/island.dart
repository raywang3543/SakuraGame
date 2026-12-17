import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart' show GZipDecoder;
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

const directory = 'lib/tidelightIsle';

Vector3 point(List values, [int offset = 0]) => Vector3(
  values[offset].toDouble(),
  values[offset + 1].toDouble(),
  values[offset + 2].toDouble(),
);

Uint8List _inflate(Uint8List bytes) => const GZipDecoder().decodeBytes(bytes);

class Island {
  Island._(this.layout);
  final Map<String, dynamic> layout;
  final nodes = <String, Node>{};
  late final MeshGeometry cube;

  Node operator [](String key) => nodes[key]!;

  static Future<Island> build(Scene scene, PreprocessedMaterial solid) async {
    final layout = jsonDecode(
      await rootBundle.loadString('$directory/assets/layout.json'),
    );
    final island = Island._(layout);
    final data = await rootBundle.load('$directory/assets/isle.bin.gz');
    final bytes = await compute(_inflate, Uint8List.sublistView(data));
    final cloud = await loadFmatMaterial('$directory/cloud.fmat');

    // Positions, normals and RGBA are planar float buffers. The final
    // uint32 array keeps the voxel AO triangulation at each corner.
    MeshGeometry surface(List spec) {
      final int offset = bytes.offsetInBytes + (spec[0] as int),
          count = spec[1];
      return MeshGeometry.fromArrays(
        positions: Float32List.view(bytes.buffer, offset, count * 3),
        normals: Float32List.view(bytes.buffer, offset + count * 12, count * 3),
        colors: Float32List.view(bytes.buffer, offset + count * 24, count * 4),
        indices: Uint32List.view(bytes.buffer, offset + count * 40, spec[2]),
        retainCpuData: false,
      );
    }

    island.cube = surface(layout['cube']);
    for (final entry in layout['nodes']) {
      final String key = entry['key'];
      final node = Node(name: key)..position = point(entry['origin']);
      island.nodes[key] = node;
      if (entry['parent'] == null) {
        scene.add(node);
      } else {
        island[entry['parent']].add(node);
      }
      final List? mesh = entry['mesh'];
      if (mesh != null) {
        final isCloud = key == 'clouds';
        node.add(
          Node(mesh: Mesh(surface(mesh), isCloud ? cloud : solid))
            ..shadowCastingMode = isCloud
                ? ShadowCastingMode.off
                : ShadowCastingMode.on,
        );
      }
      final List? batch = entry['instances'];
      if (batch != null) {
        final int count = batch[1];
        final values = Float32List.view(
          bytes.buffer,
          bytes.offsetInBytes + (batch[0] as int),
          20 * count,
        );
        final blocks = InstancedMesh(geometry: island.cube, material: solid);
        for (int i = 0; i < count; i++) {
          blocks.addInstance(
            Matrix4.fromFloat32List(
              Float32List.sublistView(values, i * 20, i * 20 + 16),
            ),
            color: Vector4.array(values, i * 20 + 16),
          );
        }
        node.addComponent(InstancedMeshComponent(blocks));
      }
    }
    island['boat'].scale = Vector3.all(1.14);
    for (final g in (layout['nodes'] as List).where(
      (g) => g['key'].startsWith('gull'),
    )) {
      island[g['key']].scale = Vector3.all(g['size'].toDouble());
    }
    return island;
  }
}

Node instanced(String name, InstancedMesh mesh) => Node(name: name)
  ..shadowCastingMode = ShadowCastingMode.off
  ..addComponent(InstancedMeshComponent(mesh));

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

const _grid = {
  'version': 1,
  'size': 2,
  'resolution': 2,
  'heightsMm': [-1000, 1000, -1000, 3000],
};

class _Bundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    expect(key, 'hill.terrain.json');
    return ByteData.sublistView(utf8.encode(jsonEncode(_grid)));
  }
}

void main() {
  final terrain = VegetationTerrain.fromJson(jsonEncode(_grid));

  test('loads through the public asset API and includes all corners', () async {
    final t = await VegetationTerrain.loadAsset(
      'hill.terrain.json',
      bundle: _Bundle(),
    );
    expect(t.size, 2);
    expect(t.resolution, 2);
    expect(t.heightAt(-1, -1), -1);
    expect(t.heightAt(1, -1), 1);
    expect(t.heightAt(-1, 1), -1);
    expect(t.heightAt(1, 1), 3);
  });

  test('follows both GLB triangles across a non-planar cell', () {
    expect(terrain.heightAt(-.5, -.5), -.5);
    expect(terrain.heightAt(0, 0), 0);
    expect(terrain.heightAt(.5, .5), 1.5);
    expect(terrain.slopeDegreesAt(-.5, -.5), closeTo(45, .0001));
    final n = terrain.normalAt(.5, .5)!;
    expect(n.length, closeTo(1, .000001));
    expect(n.y, greaterThan(0));
    expect(n.x / n.y, closeTo(-2, .000001));
    expect(n.z / n.y, closeTo(-1, .000001));
  });

  test('flat regions and tile boundaries are unambiguous', () {
    final t = VegetationTerrain.fromJson(
      jsonEncode({
        ..._grid,
        'resolution': 3,
        'heightsMm': List.filled(9, -8000),
      }),
    );
    expect(t.heightAt(0, 1), -8);
    expect(t.normalAt(-1, .25)!.y, 1);
    expect(t.slopeDegreesAt(0, 0), 0);
    for (final invalid in [double.nan, double.infinity, 1.001, -1.001]) {
      expect(t.heightAt(invalid, 0), isNull);
      expect(t.normalAt(0, invalid), isNull);
      expect(t.slopeDegreesAt(invalid, 0), isNull);
    }
  });

  test('rejects malformed or unsupported terrain data', () {
    for (final patch in <Map<String, Object>>[
      {'version': 2},
      {'size': 0},
      {'resolution': 1},
      {'resolution': 3},
      {
        'heightsMm': [0, 0, 0, 8001],
      },
      {
        'heightsMm': [0, 0, 0, 0.2],
      },
      {
        'heightsMm': [0, 0, '0', 0],
      },
    ]) {
      expect(
        () => VegetationTerrain.fromJson(jsonEncode({..._grid, ...patch})),
        throwsFormatException,
      );
    }
    expect(() => VegetationTerrain.fromJson('[]'), throwsFormatException);
  });
}

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;
import 'package:vector_math/vector_math.dart' show Vector3;

/// The single-valued top surface of a VegetationStudio scene GLB.
///
/// Coordinates are local to the exported tile, in metres, with +Y up.
/// Columns run along +X, rows along +Z. The origin is at the tile centre.
final class VegetationTerrain {
  VegetationTerrain._(this.size, this.resolution, this._heightsMm);

  /// Parses version 1 .terrain.json. Invalid data throws [FormatException].
  factory VegetationTerrain.fromJson(String source) {
    final data = jsonDecode(source);
    if (data is! Map<String, dynamic> || data['version'] != 1) {
      throw const FormatException(
        'Expected VegetationStudio terrain version 1',
      );
    }
    final size = data['size'];
    final n = data['resolution'];
    final values = data['heightsMm'];
    if (size is! num || !size.isFinite || size <= 0) {
      throw const FormatException('Expected positive finite terrain size');
    }
    if (n is! int ||
        n < 2 ||
        n > 4096 ||
        values is! List ||
        values.length != n * n) {
      throw const FormatException(
        'Expected a square terrain grid with 2 to 4096 samples per side',
      );
    }
    final heights = Int16List(values.length);
    for (var i = 0; i < heights.length; ++i) {
      final h = values[i];
      if (h is! int || h < -8000 || h > 8000) {
        throw FormatException(
          'Invalid terrain height in millimetres at index $i',
        );
      }
      heights[i] = h;
    }
    return VegetationTerrain._(size.toDouble(), n, heights);
  }

  /// Loads a companion terrain asset once during scene preparation.
  static Future<VegetationTerrain> loadAsset(
    String assetPath, {
    AssetBundle? bundle,
  }) async => VegetationTerrain.fromJson(
    await (bundle ?? rootBundle).loadString(assetPath),
  );

  /// Edge length in metres.
  final double size;

  /// Number of samples per edge, including both endpoints.
  final int resolution;
  final Int16List _heightsMm;

  /// Returns the mesh height in metres, or null outside the tile.
  double? heightAt(double x, double z) {
    final cell = _cell(x, z);
    if (cell == null) return null;
    final (i, u, v) = cell;
    final h = _heightsMm;
    final j = i + resolution;
    // Match the two triangles in Scene Studio, including non-planar quads.
    return (u + v <= 1
            ? h[i] * (1 - u - v) + h[i + 1] * u + h[j] * v
            : h[j + 1] * (u + v - 1) + h[j] * (1 - u) + h[i + 1] * (1 - v)) /
        1000;
  }

  /// Returns the upward unit face normal, or null outside the tile.
  Vector3? normalAt(double x, double z) {
    final cell = _cell(x, z);
    if (cell == null) return null;
    final (i, u, v) = cell;
    final h = _heightsMm;
    final j = i + resolution;
    final upper = u + v <= 1;
    final dx = upper ? h[i + 1] - h[i] : h[j + 1] - h[j];
    final dz = upper ? h[j] - h[i] : h[j + 1] - h[i + 1];
    return Vector3(-dx / 1000, size / (resolution - 1), -dz / 1000)
      ..normalize();
  }

  /// Returns the slope in degrees from horizontal, or null outside the tile.
  double? slopeDegreesAt(double x, double z) {
    final normal = normalAt(x, z);
    if (normal == null) return null;
    final horizontal = math.sqrt(normal.x * normal.x + normal.z * normal.z);
    return math.atan2(horizontal, normal.y) * 180 / math.pi;
  }

  (int, double, double)? _cell(double x, double z) {
    if (!x.isFinite ||
        !z.isFinite ||
        x.abs() > size / 2 ||
        z.abs() > size / 2) {
      return null;
    }
    final last = resolution - 1;
    final u = (x / size + 0.5) * last;
    final v = (z / size + 0.5) * last;
    final col = math.min(last - 1, u.floor());
    final row = math.min(last - 1, v.floor());
    return (row * resolution + col, u - col, v - row);
  }
}

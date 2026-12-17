import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// A row-major (width + 1) × (height + 1) corner grid and its 4 × 4 atlas.
final class DualGridBrush {
  DualGridBrush._(this.name, this.visible, this.data, this.atlas);
  final String name;
  final bool visible;
  final Uint8List data;
  final ui.Image atlas;
}

final class DualGridDecoration {
  DualGridDecoration._(this.assetId, this.x, this.y, this.scale, this.flip);
  final String assetId;

  /// Center in map pixels, measured from the top left.
  final double x, y, scale;
  final bool flip;
}

final class DualGridLayer {
  DualGridLayer._(this.name, this.visible, this.items);
  final String name;
  final bool visible;
  final List<DualGridDecoration> items;
}

/// Owns decoded textures. Call [dispose] after removing all maps using this asset.
final class DualGridAsset {
  DualGridAsset._(
    this.name,
    this.width,
    this.height,
    this.tileSize,
    this.decor,
    this.brushes,
    this.images,
    this.layers,
  );
  final String name;
  final int width, height, tileSize;
  final bool decor;
  final List<DualGridBrush> brushes;
  final Map<String, ui.Image> images;
  final List<DualGridLayer> layers;

  /// Loads an editor ZIP, an extracted map.json, or a self-contained v2 project.
  /// Relative paths resolve only inside the selected bundle directory or ZIP.
  static Future<DualGridAsset> load(String key, {AssetBundle? bundle}) async {
    final source = bundle ?? rootBundle;
    Future<Uint8List> bytes(String path) async {
      final data = await source.load(path);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }

    if (key.toLowerCase().endsWith('.zip')) {
      final archive = ZipDecoder().decodeBytes(await bytes(key), verify: true);
      try {
        Uint8List entry(String name) {
          final file = archive.find(name);
          if (file == null ||
              !file.isFile ||
              file.isSymbolicLink ||
              file.size > (name == 'map.json' ? 96 : 5) * 1024 * 1024) {
            throw FormatException('Missing or invalid ZIP entry: $name');
          }
          return file.content;
        }

        return await _decode(
          utf8.decode(entry('map.json')),
          (name) async => entry(name),
        );
      } finally {
        archive.clearSync();
      }
    }
    final prefix = key.substring(0, key.lastIndexOf('/') + 1);
    return _decode(
      await source.loadString(key),
      (name) => bytes('$prefix$name'),
    );
  }

  static Future<DualGridAsset> _decode(
    String json,
    Future<Uint8List> Function(String) read,
  ) async {
    final map = _object(jsonDecode(json));
    final embedded = map['format'] == 'DualGridTiles' && map['version'] == 2;
    if (!embedded && !(map['format'] == 'DualGridMap' && map['version'] == 1)) {
      throw const FormatException(
        'Expected DualGridMap v1 or DualGridTiles v2',
      );
    }
    final width = _integer(map, 'width', 1, 128);
    final height = _integer(map, 'height', 1, 128);
    final size = _integer(map, 'size', 8, 128);
    if (width * size > 4096 || height * size > 4096) {
      throw const FormatException('Map exceeds 4096 pixels');
    }
    final decoded = <ui.Image>[];
    var pixels = 0;
    Future<ui.Image> image(Object? value, {bool atlas = false}) async {
      if (value is! String) {
        throw const FormatException('Invalid image reference');
      }
      final Uint8List png;
      if (embedded) {
        const prefix = 'data:image/png;base64,';
        if (!value.startsWith(prefix)) {
          throw const FormatException('Expected embedded PNG');
        }
        png = base64Decode(value.substring(prefix.length));
      } else {
        final folder = atlas ? 'tilesets/' : 'decorations/';
        if (!value.startsWith(folder) ||
            !RegExp(r'^[a-zA-Z0-9_-]+\.png$')
                .hasMatch(value.substring(folder.length))) {
          throw FormatException('Invalid relative PNG path: $value');
        }
        png = await read(value);
      }
      final header = ByteData.sublistView(png);
      if (png.length < 24 ||
          header.getUint32(0) != 0x89504e47 ||
          header.getUint32(4) != 0x0d0a1a0a ||
          header.getUint32(12) != 0x49484452) {
        throw const FormatException('Expected a PNG with IHDR');
      }
      final w = header.getUint32(16), h = header.getUint32(20);
      if (atlas
          ? w != size * 4 || h != size * 4
          : w < 1 ||
                h < 1 ||
                w > 512 ||
                h > 512 ||
                (pixels += w * h) > 8388608) {
        throw FormatException('Invalid DualGrid PNG dimensions: $w × $h');
      }
      final codec = await ui.instantiateImageCodec(png);
      try {
        final result = (await codec.getNextFrame()).image;
        decoded.add(result);
        return result;
      } finally {
        codec.dispose();
      }
    }

    try {
      final brushes = <DualGridBrush>[];
      for (final raw in _list(map['brushes'], 32, min: 1)) {
        final b = _object(raw);
        final points = Uint8List((width + 1) * (height + 1));
        var i = 0;
        for (final row in _list(b['data'], height + 1, min: height + 1)) {
          for (final v in _list(row, width + 1, min: width + 1)) {
            if (v is! int || (v != 0 && v != 1)) {
              throw const FormatException('Expected binary corner data');
            }
            points[i++] = v;
          }
        }
        brushes.add(
          DualGridBrush._(
            _text(b, 'name'),
            _flag(b, 'visible'),
            points.asUnmodifiableView(),
            await image(b['atlas'], atlas: true),
          ),
        );
      }
      final images = <String, ui.Image>{};
      for (final raw in _list(map['assets'], 128)) {
        final a = _object(raw);
        final id = _text(a, 'id');
        if (images.containsKey(id)) {
          throw FormatException('Duplicate asset: $id');
        }
        images[id] = await image(a['png']);
      }
      final layers = <DualGridLayer>[];
      var remaining = 100000;
      for (final raw in _list(map['layers'], 64)) {
        final l = _object(raw);
        final items = <DualGridDecoration>[];
        for (final item in _list(l['items'], remaining)) {
          final obj = _object(item);
          final id = _text(obj, 'assetId');
          if (!images.containsKey(id)) {
            throw FormatException('Unknown asset: $id');
          }
          items.add(
            DualGridDecoration._(
              id,
              _number(obj, 'x', 0, width * size),
              _number(obj, 'y', 0, height * size),
              _number(obj, 'scale', .05, 16),
              _flag(obj, 'flip'),
            ),
          );
        }
        remaining -= items.length;
        layers.add(
          DualGridLayer._(
            _text(l, 'name'),
            _flag(l, 'visible'),
            List.unmodifiable(items),
          ),
        );
      }
      return DualGridAsset._(
        _text(map, 'name'),
        width,
        height,
        size,
        _flag(map, 'decor'),
        List.unmodifiable(brushes),
        Map.unmodifiable(images),
        List.unmodifiable(layers),
      );
    } catch (_) {
      for (final texture in decoded) {
        texture.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    for (final brush in brushes) {
      brush.atlas.dispose();
    }
    for (final image in images.values) {
      image.dispose();
    }
  }
}

typedef _Object = Map<String, dynamic>;

_Object _object(Object? v) {
  if (v is _Object) return v;
  throw const FormatException('Expected a DualGrid object');
}

List<dynamic> _list(Object? v, int max, {int min = 0}) {
  if (v is List && v.length >= min && v.length <= max) return v;
  throw FormatException('Expected a list of length $min..$max');
}

String _text(_Object obj, String key) {
  final v = obj[key];
  if (v is String && v.trim().isNotEmpty && v.length <= 60) return v;
  throw FormatException('Invalid $key');
}

bool _flag(_Object obj, String key) {
  final v = obj[key];
  if (v is bool) return v;
  throw FormatException('Invalid $key');
}

int _integer(_Object obj, String key, int min, int max) {
  final v = obj[key];
  if (v is int && v >= min && v <= max) return v;
  throw FormatException('Invalid $key');
}

double _number(_Object obj, String key, num min, num max) {
  final v = obj[key];
  if (v is num && v >= min && v <= max) return v.toDouble();
  throw FormatException('Invalid $key');
}

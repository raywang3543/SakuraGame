import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:archive/archive.dart';
import 'package:flutter/services.dart' show AssetBundle, rootBundle;

/// A row-major (width + 1) × (height + 1) corner grid and its 4 × 4 atlas.
final class DualGridBrush {
  DualGridBrush._(this.name, this.visible, this.data, this.atlas, this.filter);
  final String name;
  final bool visible;
  final Uint8List data;
  final ui.Image atlas;

  /// Source texels per tile. Map geometry uses [DualGridAsset.tileSize].
  int get tilePixels => atlas.width ~/ 4;
  final ui.FilterQuality filter;
}

final class DualGridDecoration {
  DualGridDecoration._(
    this.assetId,
    this.x,
    this.y,
    this.scale,
    this.flip,
    this.foot,
    this.fade,
    this.occlusion,
  );
  final String assetId;

  /// Center in map pixels, measured from the top left.
  final double x, y, scale;
  final bool flip;

  /// Ground contact from the top of the image, and opacity when covering an actor.
  final double foot, fade;

  /// Normalized bounds before horizontal reflection.
  final ui.Rect occlusion;
}

enum DualGridPlane { ground, depth, foreground }

final class DualGridLayer {
  DualGridLayer._(this.name, this.visible, this.items, this.plane);
  final DualGridPlane plane;
  final String name;
  final bool visible;
  final List<DualGridDecoration> items;
}

/// Two black alpha masks in the same projected map coordinates. [bounds]
/// is measured in logical editor units after applying the configured inset.
/// Both images are owned by the parent [DualGridAsset].
final class DualGridLighting {
  DualGridLighting._(this.ao, this.shadow, this.bounds);

  final ui.Image ao, shadow;
  final ui.Rect bounds;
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
    this._heights,
    this.lighting,
  );
  final String name;
  final int width, height, tileSize;
  final bool decor;
  final List<DualGridBrush> brushes;
  final Map<String, ui.Image> images;
  final List<DualGridLayer> layers;

  /// Baked on package export. Editable projects contain settings only.
  final DualGridLighting? lighting;

  final Int16List? _heights;
  bool get hasElevation => _heights != null;

  /// Bilinear height in editor pixels. Outside samples clamp to the map edge.
  double elevationAt(ui.Offset point) {
    final data = _heights;
    if (data == null) return 0;
    final x = (point.dx / tileSize).clamp(0.0, width.toDouble());
    final y = (point.dy / tileSize).clamp(0.0, height.toDouble());
    final ix = x.floor().clamp(0, width - 1),
        iy = y.floor().clamp(0, height - 1);
    final a = iy * (width + 1) + ix, b = a + width + 1;
    final u = x - ix, v = y - iy;
    return (data[a] * (1 - u) + data[a + 1] * u) * (1 - v) +
        (data[b] * (1 - u) + data[b + 1] * u) * v;
  }

  /// Loads an editor ZIP, a directory map.json, or a self-contained v2 project.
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
          final limit = name == 'map.json'
              ? 96
              : name.startsWith('lighting/')
              ? 72
              : name.startsWith('tilesets/')
              ? 20
              : 5;
          if (file == null ||
              !file.isFile ||
              file.isSymbolicLink ||
              file.size > limit * 1024 * 1024) {
            throw FormatException('Missing or invalid ZIP entry: $name');
          }
          // A stored ZIP member can be a view into the whole archive.
          // HTTP Web decoders may turn its entire backing buffer into a Blob.
          final bytes = file.content;
          if (bytes.offsetInBytes != 0 ||
              bytes.lengthInBytes != bytes.buffer.lengthInBytes) {
            return Uint8List.fromList(bytes);
          }
          return bytes;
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
    Int16List? heights;
    if (map.containsKey('elevation')) {
      heights = Int16List((width + 1) * (height + 1));
      var i = 0;
      for (final row in _list(map['elevation'], height + 1, min: height + 1)) {
        for (final value in _list(row, width + 1, min: width + 1)) {
          if (value is! int || value.abs() > 128)
            throw const FormatException('Invalid elevation');
          heights[i++] = value;
        }
      }
    }
    final decoded = <ui.Image>[];
    var pixels = 0, atlasPixels = 0;
    Future<ui.Image> image(
      Object? value, {
      int? tilePixels,
      (int, int)? maskSize,
    }) async {
      final atlas = tilePixels != null;
      if (value is! String) {
        throw const FormatException('Invalid image reference');
      }
      final Uint8List encoded;
      if (embedded) {
        const prefix = 'data:image/png;base64,';
        if (!value.startsWith(prefix)) {
          throw const FormatException('Expected embedded PNG');
        }
        encoded = base64Decode(value.substring(prefix.length));
      } else {
        final folder = maskSize != null
            ? 'lighting/'
            : atlas
            ? 'tilesets/'
            : 'decorations/';
        if (!value.startsWith(folder) ||
            !RegExp(r'^[a-zA-Z0-9_-]+\.(?:png|webp)$')
                .hasMatch(value.substring(folder.length))) {
          throw FormatException('Invalid relative image path: $value');
        }
        encoded = await read(value);
      }
      final maxMiB = maskSize != null
          ? 72
          : atlas
          ? 20
          : 5;
      if (encoded.length > maxMiB * 1024 * 1024) {
        throw const FormatException('DualGrid image exceeds its size limit');
      }
      final (w, h) = _imageSize(
        encoded,
        webp: !embedded && value.endsWith('.webp'),
      );
      if (maskSize != null
          ? (w, h) != maskSize
          : tilePixels != null
          ? w != tilePixels * 4 || h != w || (atlasPixels += w * h) > 33554432
          : w < 1 ||
                h < 1 ||
                w > 512 ||
                h > 512 ||
                (pixels += w * h) > 8388608) {
        throw FormatException('Invalid DualGrid image dimensions: $w × $h');
      }
      final codec = await ui.instantiateImageCodec(encoded);
      try {
        final result = (await codec.getNextFrame()).image;
        if (result.width != w || result.height != h) {
          result.dispose();
          throw const FormatException('Unexpected decoded image dimensions');
        }
        decoded.add(result);
        return result;
      } finally {
        codec.dispose();
      }
    }

    // Bound concurrent requests for a loose folder of images. Future.wait
    // preserves painter order and drains each batch before disposal on error.
    Future<List<T>> batch<T>(
      List<dynamic> items,
      Future<T> Function(Object?) decode,
    ) async {
      final results = <T>[];
      const parallel = 6;
      for (var i = 0; i < items.length; i += parallel) {
        results.addAll(
          await Future.wait(items.skip(i).take(parallel).map(decode)),
        );
      }
      return results;
    }

    try {
      final brushes = await batch(_list(map['brushes'], 32, min: 1), (
        raw,
      ) async {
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
        return DualGridBrush._(
          _text(b, 'name'),
          _flag(b, 'visible'),
          points.asUnmodifiableView(),
          await image(
            b['atlas'],
            tilePixels: b.containsKey('tilePixels')
                ? _integer(b, 'tilePixels', 8, 512)
                : size,
          ),
          switch (b['filter'] ?? 'nearest') {
            'nearest' => ui.FilterQuality.none,
            'linear' => ui.FilterQuality.low,
            _ => throw const FormatException('Invalid tile filter'),
          },
        );
      });
      final ids = <String>{};
      final entries = await batch(_list(map['assets'], 128), (raw) async {
        final a = _object(raw);
        final id = _text(a, 'id');
        if (!ids.add(id)) {
          throw FormatException('Duplicate asset: $id');
        }
        return MapEntry(id, await image(a['png']));
      });
      final images = Map<String, ui.Image>.fromEntries(entries);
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
              obj.containsKey('foot') ? _number(obj, 'foot', 0, 1) : 1,
              obj.containsKey('fade') ? _number(obj, 'fade', 0, 1) : .45,
              _occlusion(obj),
            ),
          );
        }
        remaining -= items.length;
        layers.add(
          DualGridLayer._(
            _text(l, 'name'),
            _flag(l, 'visible'),
            List.unmodifiable(items),
            l.containsKey('plane')
                ? DualGridPlane.values.firstWhere(
                    (plane) => plane.name == l['plane'],
                    orElse: () =>
                        throw const FormatException('Unknown decoration plane'),
                  )
                : DualGridPlane.ground,
          ),
        );
      }
      DualGridLighting? lighting;
      if (!embedded && map.containsKey('lighting')) {
        final info = _object(map['lighting']);
        final pixels = (
          _integer(info, 'width', 1, 4096),
          _integer(info, 'height', 1, 4096),
        );
        final inset = _number(info, 'inset', 0, 2048);
        final bounds = ui.Rect.fromLTWH(
          0,
          0,
          (width * size).toDouble(),
          (height * size).toDouble(),
        ).deflate(inset);
        if (bounds.isEmpty || info['ao'] == info['shadow']) {
          throw const FormatException(
            'Invalid DualGrid lighting bounds or masks',
          );
        }
        final masks = await Future.wait([
          image(info['ao'], maskSize: pixels),
          image(info['shadow'], maskSize: pixels),
        ]);
        lighting = DualGridLighting._(masks.first, masks.last, bounds);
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
        heights,
        lighting,
      );
    } catch (_) {
      for (final texture in decoded) {
        texture.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    lighting?.ao.dispose();
    lighting?.shadow.dispose();
    for (final brush in brushes) {
      brush.atlas.dispose();
    }
    for (final image in images.values) {
      image.dispose();
    }
  }
}

// Check dimensions before allocating textures, including on Flutter Web
// where ImageDescriptor.width and height are unavailable for encoded data.
(int, int) _imageSize(Uint8List bytes, {required bool webp}) {
  final data = ByteData.sublistView(bytes);
  if (!webp) {
    if (bytes.length < 24 ||
        data.getUint32(0) != 0x89504e47 ||
        data.getUint32(4) != 0x0d0a1a0a ||
        data.getUint32(12) != 0x49484452) {
      throw const FormatException('Expected a PNG with IHDR');
    }
    return (data.getUint32(16), data.getUint32(20));
  }
  if (bytes.length < 20 ||
      data.getUint32(0) != 0x52494646 || // RIFF
      data.getUint32(4, Endian.little) != bytes.length - 8 ||
      data.getUint32(8) != 0x57454250) {
    // WEBP
    throw const FormatException('Expected a WebP container');
  }
  final length = data.getUint32(16, Endian.little);
  if (length > bytes.length - 20) {
    throw const FormatException('Truncated WebP chunk');
  }
  switch (data.getUint32(12)) {
    case 0x5650384c: // VP8L, two packed 14-bit dimensions minus one.
      if (length >= 5 && bytes[20] == 0x2f && (bytes[24] & 0xe0) == 0) {
        final bits = data.getUint32(21, Endian.little);
        return ((bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1);
      }
    case 0x56503858: // VP8X, static images only.
      if (length == 10 && (bytes[20] & 2) == 0) {
        int size(int i) =>
            1 + data.getUint16(i, Endian.little) + (bytes[i + 2] << 16);
        return (size(24), size(27));
      }
    case 0x56503820: // VP8 keyframe.
      if (length >= 10 &&
          bytes[23] == 0x9d &&
          bytes[24] == 1 &&
          bytes[25] == 0x2a) {
        return (
          data.getUint16(26, Endian.little) & 0x3fff,
          data.getUint16(28, Endian.little) & 0x3fff,
        );
      }
  }
  throw const FormatException('Invalid or unsupported WebP image');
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

ui.Rect _occlusion(_Object obj) {
  if (!obj.containsKey('occlusion')) return const ui.Rect.fromLTRB(0, 0, 1, 1);
  final r = _list(obj['occlusion'], 4, min: 4);
  if (!r.every((v) => v is num && v >= 0 && v <= 1) ||
      r[0] >= r[2] ||
      r[1] >= r[3]) {
    throw const FormatException('Invalid occlusion bounds');
  }
  return ui.Rect.fromLTRB(
    r[0].toDouble(),
    r[1].toDouble(),
    r[2].toDouble(),
    r[3].toDouble(),
  );
}

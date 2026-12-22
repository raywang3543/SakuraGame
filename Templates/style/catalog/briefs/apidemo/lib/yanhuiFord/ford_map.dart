import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/services.dart';

const root = 'lib/yanhuiFord';

typedef _Json = Map<String, dynamic>;

Future<Image> _decode(String path) async {
  final data = await rootBundle.load('$root/$path');
  final codec = await instantiateImageCodec(Uint8List.sublistView(data));
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

class Prop {
  Prop._(_Json item, Image image, this.order)
    : id = item['assetId'],
      flip = item['flip'],
      center = Offset(item['x'].toDouble(), item['y'].toDouble()),
      size =
          Size(image.width.toDouble(), image.height.toDouble()) *
          item['scale'].toDouble(),
      footRatio = item['foot'].toDouble();
  final String id;
  final bool flip;
  final int order;
  final Offset center;
  final Size size;
  final double footRatio;
  late final Offset foot = center.translate(0, size.height * (footRatio - .5));
  late final Rect flat = Rect.fromCenter(
    center: center,
    width: size.width,
    height: size.height,
  );
}

// The archived DualGrid map uses a registered painting instead of tile brushes.
// Read only this map's layers and sort the stationary props once, at load time.
class FordMap {
  FordMap._(this._data);

  final _Json _data;
  final images = <String, Image>{}, normals = <String, Image>{};
  final meadow = <Prop>[], props = <({Prop item, Rect bounds})>[];
  final _textures = <Image>[];
  late final Image _paper, shadow, ao;
  late final List _heights = _data['elevation'];
  late final double _tile = _data['size'].toDouble();
  late final Rect _area = Rect.fromLTWH(
    0,
    0,
    _tile * _data['width'],
    _tile * _data['height'],
  );
  Rect get mask => _area.deflate(_data['lighting']['inset'].toDouble());

  Future<Image> _load(String path) async {
    final image = await _decode(path);
    _textures.add(image);
    return image;
  }

  static Future<FordMap> load() async {
    final data =
        jsonDecode(await rootBundle.loadString('$root/map/map.json')) as _Json;
    final map = FordMap._(data);
    try {
      map._paper = await map._load("map/${data['painting']['source']}");
      map.shadow = await map._load("map/${data['lighting']['shadow']}");
      map.ao = await map._load("map/${data['lighting']['ao']}");
      final sprites = (data['assets'] as List).cast<_Json>();
      for (var i = 0; i < sprites.length; i += 6) {
        await Future.wait(sprites.skip(i).take(6).map(map._loadSprite));
      }
      for (final layer in data['layers']) {
        for (final item in layer['items']) {
          final p = Prop._(
            item,
            map.images[item['assetId']]!,
            map.props.length,
          );
          if (layer['plane'] == 'ground') {
            map.meadow.add(p);
          } else {
            map.props.add((
              item: p,
              bounds: p.flat.translate(0, -map.elevationAt(p.foot)),
            ));
          }
        }
      }
      map.props.sort((a, b) {
        final depth = a.item.foot.dy.compareTo(b.item.foot.dy);
        return depth == 0 ? a.item.order.compareTo(b.item.order) : depth;
      });
      return map;
    } catch (_) {
      map.dispose();
      rethrow;
    }
  }

  Future<void> _loadSprite(_Json sprite) async {
    final String id = sprite['id'];
    final ink = images[id] = await _load("map/${sprite['png']}");
    final normal = normals[id] = await _load('normals/${id}_engine2d.png');
    if (normal.width != ink.width || normal.height != ink.height) {
      throw FormatException('Mismatched normal map for $id');
    }
  }

  double elevationAt(Offset point) {
    final int width = _data['width'], height = _data['height'];
    final x = (point.dx / _tile).clamp(0.0, width.toDouble());
    final y = (point.dy / _tile).clamp(0.0, height.toDouble());
    final ix = x.floor().clamp(0, width - 1),
        iy = y.floor().clamp(0, height - 1);
    final u = x - ix, v = y - iy;
    double sample(List row) => row[ix] * (1 - u) + row[ix + 1] * u;
    return sample(_heights[iy]) * (1 - v) + sample(_heights[iy + 1]) * v;
  }

  // Each stop gives the on-map position, source texel fraction and local
  // pigment. Keeping these separate aligns the painted river with its banks.
  void renderGround(Canvas canvas) {
    final paintData = _data['painting'];
    final rect = _area.deflate(paintData['inset'].toDouble());
    final List rows = paintData['sections'];
    final points = <Offset>[], texels = <Offset>[];
    final colors = <Color>[], indices = <int>[];
    final int n = rows.first.length;
    for (var j = 0; j < rows.length; j++) {
      final v = j / (rows.length - 1);
      for (var i = 0; i < n; i++) {
        final List stop = rows[j][i];
        points.add(
          Offset(rect.left + rect.width * stop[0], rect.top + rect.height * v),
        );
        texels.add(
          Offset(_paper.width.toDouble() * stop[1], _paper.height * v),
        );
        colors.add(Color(0xff000000 | (stop[2] as int)));
        if (i != 0 && j != 0) {
          final k = j * n + i;
          indices.addAll([k - n - 1, k - n, k - 1, k - 1, k - n, k]);
        }
      }
    }
    final mesh = Vertices(
      VertexMode.triangles,
      points,
      textureCoordinates: texels,
      colors: colors,
      indices: indices,
    );
    final shader = ImageShader(
      _paper,
      TileMode.clamp,
      TileMode.clamp,
      Float64List.fromList([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]),
      filterQuality: FilterQuality.medium,
    );
    canvas.drawVertices(mesh, BlendMode.modulate, Paint()..shader = shader);
    shader.dispose();
    mesh.dispose();
    final brush = Paint()..filterQuality = FilterQuality.medium;
    for (final p in meadow) {
      canvas.save();
      canvas.translate(p.center.dx, p.center.dy);
      if (p.flip) canvas.scale(-1, 1);
      final image = images[p.id]!;
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        p.flat.shift(-p.center),
        brush,
      );
      canvas.restore();
    }
  }

  void dispose() {
    for (final image in _textures) {
      image.dispose();
    }
  }
}

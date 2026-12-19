import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'asset.dart';
import 'depth.dart';

/// Map-local coordinates are editor pixels. Each instance owns its mutable
/// corner grids and visibility settings but borrows the textures from [asset].
final class DualGridComponent extends PositionComponent {
  DualGridComponent({
    required this.asset,
    this.groundFilter = ui.FilterQuality.none,
    super.position,
    super.scale,
    super.anchor,
    super.priority,
  }) : _points = [for (final b in asset.brushes) Uint8List.fromList(b.data)],
       _brushes = [for (final b in asset.brushes) b.visible],
       _layers = [for (final l in asset.layers) l.visible],
       _terrain = List.filled(asset.brushes.length, null),
       _decorations = List.filled(asset.layers.length, null),
       _showDecorations = asset.decor,
       super(
         size: Vector2(
           (asset.width * asset.tileSize).toDouble(),
           (asset.height * asset.tileSize).toDouble(),
         ),
       );

  final DualGridAsset asset;

  /// Filtering of ground decorations, independent of the terrain brushes.
  /// Smooth artwork retains fractional dimensions and anchor coordinates.
  final ui.FilterQuality groundFilter;
  int _groundRevision = 0;
  int get groundRevision => _groundRevision;
  bool get showDecorations => _showDecorations;
  set showDecorations(bool visible) {
    if (_showDecorations == visible) return;
    _showDecorations = visible;
    _groundRevision++;
  }

  bool _showDecorations;
  final List<Uint8List> _points;
  final List<bool> _brushes, _layers;
  final List<ui.Picture?> _terrain, _decorations;
  late final _paint = ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = groundFilter;

  int _corner(int x, int y) {
    RangeError.checkValueInInterval(x, 0, asset.width, 'x');
    RangeError.checkValueInInterval(y, 0, asset.height, 'y');
    return y * (asset.width + 1) + x;
  }

  /// Grid corners include both right and bottom edges.
  int getTerrain(int x, int y, {int brush = 0}) =>
      _points[brush][_corner(x, y)];

  /// A changed corner is shared by up to four tiles.
  void setTerrain(int x, int y, int value, {int brush = 0}) {
    RangeError.checkValueInInterval(value, 0, 1, 'value');
    final p = _points[brush];
    final i = _corner(x, y);
    if (p[i] == value) return;
    p[i] = value;
    _invalidate(brush);
    _groundRevision++;
  }

  int getTileId(int x, int y, {int brush = 0}) {
    RangeError.checkValueInInterval(x, 0, asset.width - 1, 'x');
    RangeError.checkValueInInterval(y, 0, asset.height - 1, 'y');
    return _mask(_points[brush], x, y);
  }

  int _mask(Uint8List data, int x, int y) {
    final stride = asset.width + 1;
    final i = y * stride + x;
    return data[i] |
        (data[i + 1] << 1) |
        (data[i + stride] << 2) |
        (data[i + stride + 1] << 3);
  }

  bool isBrushVisible(int index) => _brushes[index];
  bool isLayerVisible(int index) => _layers[index];

  void setBrushVisible(int index, bool visible) {
    if (_brushes[index] == visible) return;
    final oldBase = _brushes.indexOf(true);
    _brushes[index] = visible;
    _groundRevision++;
    // Only the lowest visible brush draws its zero tiles.
    final newBase = _brushes.indexOf(true);
    if (oldBase != newBase) {
      if (oldBase >= 0) _invalidate(oldBase);
      if (newBase >= 0) _invalidate(newBase);
    }
  }

  void setLayerVisibleAt(int index, bool visible) {
    if (_layers[index] == visible) return;
    _layers[index] = visible;
    if (asset.layers[index].plane == DualGridPlane.ground) _groundRevision++;
  }

  /// Sets all decoration layers with the given name. Use [setLayerVisibleAt]
  /// to distinguish layers that have the same name.
  void setLayerVisible(String name, bool visible) {
    var found = false;
    for (var i = 0; i < _layers.length; i++) {
      if (asset.layers[i].name == name) {
        setLayerVisibleAt(i, visible);
        found = true;
      }
    }
    if (!found) {
      throw ArgumentError.value(name, 'name', 'Unknown decoration layer');
    }
  }

  void _invalidate(int index) {
    _terrain[index]?.dispose();
    _terrain[index] = null;
  }

  // Record one picture per visible terrain brush. Repeated
  // edits before a frame cause just one rebuild of that brush's picture.
  ui.Picture _recordTerrain(int brush, bool base) {
    final s = asset.tileSize;
    final data = _points[brush];
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final layer = asset.brushes[brush];
    final atlas = layer.atlas, t = layer.tilePixels;
    final paint = ui.Paint()
      ..isAntiAlias = false
      ..filterQuality = layer.filter;
    // Use strict source rectangles for bilinear filtering, so the adjacent
    // atlas cell cannot bleed into the tile. CanvasKit also needs this path.
    final separate = kIsWeb || layer.filter != ui.FilterQuality.none;
    final transforms = Float32List(
      separate ? 0 : asset.width * asset.height * 4,
    );
    final rects = Float32List(transforms.length);
    var i = 0;
    for (var y = 0; y < asset.height; y++) {
      for (var x = 0; x < asset.width; x++) {
        final id = _mask(data, x, y);
        if (!base && id == 0) continue;
        final left = (id % 4 * t).toDouble(), top = (id ~/ 4 * t).toDouble();
        if (separate) {
          final side = s.toDouble();
          canvas.drawImageRect(
            atlas,
            ui.Rect.fromLTWH(left, top, t.toDouble(), t.toDouble()),
            ui.Rect.fromLTWH(x * side, y * side, side, side),
            paint,
          );
          continue;
        }
        rects[i] = left;
        rects[i + 1] = top;
        rects[i + 2] = left + t;
        rects[i + 3] = top + t;
        transforms[i] = s / t;
        transforms[i + 2] = (x * s).toDouble();
        transforms[i + 3] = (y * s).toDouble();
        i += 4;
      }
    }
    if (i > 0) {
      canvas.drawRawAtlas(
        atlas,
        Float32List.sublistView(transforms, 0, i),
        Float32List.sublistView(rects, 0, i),
        null,
        null,
        null,
        paint,
      );
    }
    return recorder.endRecording();
  }

  ui.Picture _recordLayer(int index) {
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    for (final item in asset.layers[index].items) {
      final img = asset.images[item.assetId]!;
      if (groundFilter != ui.FilterQuality.none) {
        canvas.save();
        canvas.translate(item.x, item.y);
        canvas.scale(item.flip ? -item.scale : item.scale, item.scale);
        canvas.drawImage(
          img,
          ui.Offset(-img.width / 2, -img.height / 2),
          _paint,
        );
        canvas.restore();
        continue;
      }
      final w = math.max(1, (img.width * item.scale).round()).toDouble();
      final h = math.max(1, (img.height * item.scale).round()).toDouble();
      // JS Math.round rounds negative halves towards positive infinity.
      // Match World.drawItem at exact nearest-neighbor ties on scaled sprites.
      // Integer upscaling has no sampling ties. On Web a fractional
      // translation can blend the outer edge with the terrain.
      const bias = 1 / 256;
      final dx = w == img.width || (kIsWeb && w % img.width == 0)
          ? 0.0
          : (item.flip ? -bias : bias);
      final dy = h == img.height || (kIsWeb && h % img.height == 0)
          ? 0.0
          : bias;
      final x = (item.x - w / 2 + .5).floorToDouble() + dx;
      final y = (item.y - h / 2 + .5).floorToDouble() + dy;
      if (item.flip) {
        canvas.save();
        canvas.translate(x + w, y);
        canvas.scale(-1, 1);
      }
      canvas.drawImageRect(
        img,
        ui.Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        item.flip ? ui.Rect.fromLTWH(0, 0, w, h) : ui.Rect.fromLTWH(x, y, w, h),
        _paint,
      );
      if (item.flip) canvas.restore();
    }
    return recorder.endRecording();
  }

  late final depth = DualGridDepth(asset, (i) => showDecorations && _layers[i]);

  @override
  void render(ui.Canvas canvas) {
    renderGround(canvas);
    depth.render(canvas, ui.Offset.zero & size.toSize(), const []);
  }

  /// Safe to cache while only actors or non-ground layers change.
  void renderGround(ui.Canvas canvas) {
    canvas.save();
    canvas.clipRect(size.toRect(), doAntiAlias: false);
    var base = true;
    for (var i = 0; i < _brushes.length; i++) {
      if (!_brushes[i]) continue;
      canvas.drawPicture(_terrain[i] ??= _recordTerrain(i, base));
      base = false;
    }
    if (showDecorations) {
      for (var i = 0; i < _layers.length; i++) {
        if (_layers[i] && asset.layers[i].plane == DualGridPlane.ground) {
          canvas.drawPicture(_decorations[i] ??= _recordLayer(i));
        }
      }
    }
    canvas.restore();
  }

  @override
  void onRemove() {
    for (final pictures in [_terrain, _decorations]) {
      for (var i = 0; i < pictures.length; i++) {
        pictures[i]?.dispose();
        pictures[i] = null;
      }
    }
    super.onRemove();
  }
}

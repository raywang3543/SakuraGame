import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// A regular grid of equal-sized, padded frames. Heights increase row-major.
class SpriteStackLayout {
  SpriteStackLayout._(
    this.texture,
    this.normal,
    this.shadow,
    this.width,
    this.height,
    this.columns,
    this.rows,
    this.layers,
    this.padding,
    this.spacing,
    this.pivot,
  );

  final String texture;
  final String? normal, shadow;
  final int width, height, columns, rows, layers, padding;
  final double spacing;
  final ui.Offset pivot;

  int get atlasWidth => columns * (width + 2 * padding);
  int get atlasHeight => rows * (height + 2 * padding);

  ui.Rect frame(int z) {
    RangeError.checkValidIndex(z, this, 'z', layers);
    return ui.Rect.fromLTWH(
      ((z % columns) * (width + 2 * padding) + padding).toDouble(),
      ((z ~/ columns) * (height + 2 * padding) + padding).toDouble(),
      width.toDouble(),
      height.toDouble(),
    );
  }

  factory SpriteStackLayout.parse(String json) {
    final data = jsonDecode(json);
    if (data is! Map<String, dynamic> ||
        data['version'] != 1 ||
        data['order'] != 'bottom-to-top') {
      throw const FormatException('Expected a bottom-to-top sprite stack v1');
    }
    int integer(String key, int max, {int min = 1}) {
      final value = data[key];
      if (value is! int || value < min || value > max) {
        throw FormatException('Invalid sprite stack field: $key');
      }
      return value;
    }

    String file(String key) {
      final value = data[key];
      if (value is! String || !RegExp(r'^[^/\\:]+\.png$').hasMatch(value)) {
        throw FormatException('Expected a sibling PNG for $key');
      }
      return value;
    }

    final layers = integer('layers', 256);
    final columns = integer('columns', 256);
    final rows = integer('rows', 256);
    final spacing = data['layerSpacing'];
    final pivot = data['pivot'];
    if (rows != (layers + columns - 1) ~/ columns ||
        spacing is! num ||
        !spacing.isFinite ||
        spacing <= 0 ||
        spacing > 64 ||
        pivot is! List ||
        pivot.length != 2 ||
        !pivot.every((v) => v is num && v.isFinite)) {
      throw const FormatException(
        'Invalid sprite stack rows, layerSpacing or pivot',
      );
    }
    final layout = SpriteStackLayout._(
      file('texture'),
      data['normal'] == null ? null : file('normal'),
      data['shadow'] == null ? null : file('shadow'),
      integer('frameWidth', 8192),
      integer('frameHeight', 8192),
      columns,
      rows,
      layers,
      data.containsKey('padding') ? integer('padding', 32, min: 0) : 0,
      spacing.toDouble(),
      ui.Offset((pivot[0] as num).toDouble(), (pivot[1] as num).toDouble()),
    );
    if (layout.atlasWidth > 8192 ||
        layout.atlasHeight > 8192 ||
        layout.atlasWidth * layout.atlasHeight > 32 * 1024 * 1024) {
      throw const FormatException('Sprite stack texture too large');
    }
    return layout;
  }
}

/// Owns decoded images. Dispose once after removing all components using it.
class SpriteStackAsset {
  SpriteStackAsset._(
    this.layout,
    this.texture,
    this.normal,
    this.shadow,
    this.program,
  );
  final SpriteStackLayout layout;
  final ui.Image texture;
  final ui.Image? normal, shadow;
  final ui.FragmentProgram? program;

  /// Accepts custom storage (e.g. GameAsset) as well as Flutter's rootBundle.
  static Future<SpriteStackAsset> load(
    String key, {
    AssetBundle? bundle,
    ui.FragmentProgram? normalProgram,
    bool loadNormals = true,
    bool loadShadow = true,
  }) async {
    final assets = bundle ?? rootBundle;
    final layout = SpriteStackLayout.parse(await assets.loadString(key));
    final prefix = key.substring(0, key.lastIndexOf('/') + 1);
    final decoded = <ui.Image>[];
    Future<ui.Image> image(String name, {bool footprint = false}) async {
      final bytes = await assets.load('$prefix$name');
      final codec = await ui.instantiateImageCodec(
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
      try {
        final img = (await codec.getNextFrame()).image;
        decoded.add(img);
        if (img.width != (footprint ? layout.width : layout.atlasWidth) ||
            img.height != (footprint ? layout.height : layout.atlasHeight)) {
          throw FormatException('Wrong image size for $prefix$name');
        }
        return img;
      } finally {
        codec.dispose();
      }
    }

    try {
      final texture = await image(layout.texture);
      final normal = loadNormals && layout.normal != null
          ? await image(layout.normal!)
          : null;
      final shadow = loadShadow && layout.shadow != null
          ? await image(layout.shadow!, footprint: true)
          : null;
      final program = normal == null
          ? null
          : normalProgram ??
                await ui.FragmentProgram.fromAsset(
                  'packages/kinetic_engine_2d/shaders/sprite_stack.frag',
                );
      return SpriteStackAsset._(layout, texture, normal, shadow, program);
    } catch (_) {
      for (final img in decoded) {
        img.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    texture.dispose();
    normal?.dispose();
    shadow?.dispose();
  }
}

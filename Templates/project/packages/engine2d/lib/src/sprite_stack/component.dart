import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'asset.dart';

/// Parallel light in the ground plane's coordinates, before the sprite turns.
/// Angles are radians. Positive azimuth turns clockwise from +X toward +Y.
class SpriteStackLight {
  const SpriteStackLight({
    this.azimuth = -2.4,
    this.elevation = .85,
    this.ambient = .55,
    this.power = .65,
  });
  final double azimuth, elevation, ambient, power;
}

/// Position is the projected ground pivot. Use [yaw] for 3D-like rotation;
/// the inherited Flame angle rotates the entire projected image in 2D.
class SpriteStackComponent extends PositionComponent {
  SpriteStackComponent({
    required this.asset,
    super.position,
    super.scale,
    this.yaw = 0,
    this.pitch = .61,
    this.light,
    this.groupSize = 1,
    this.shadowOpacity = .32,
    this.sortByY = true,
    this.depthBias = 0,
  }) : super(anchor: Anchor.center) {
    if (groupSize < 1) throw ArgumentError.value(groupSize, 'groupSize');
    final d = asset.layout;
    final x = math.max(d.pivot.dx.abs(), (d.width - d.pivot.dx).abs());
    final y = math.max(d.pivot.dy.abs(), (d.height - d.pivot.dy).abs());
    final radius = math.sqrt(x * x + y * y);
    size = Vector2(2 * radius, 2 * (radius + (d.layers - 1) * d.spacing));
    _frames = List.generate(d.layers, d.frame, growable: false);
    _syncDepth();
  }

  final SpriteStackAsset asset;
  double yaw;

  /// Exploded view: leave additional unfilled space between groups of slices.
  final int groupSize;
  double _gap = 0;
  double get groupGap => _gap;
  set groupGap(double gap) {
    if (!gap.isFinite || gap < 0) throw ArgumentError.value(gap, 'groupGap');
    if (gap == _gap) return;
    size.y += 2 * ((asset.layout.layers - 1) ~/ groupSize) * (gap - _gap);
    _gap = gap;
  }

  /// Elevation in radians, clamped to 0.1 .. pi/2 for horizontal slices.
  double pitch;
  SpriteStackLight? light;
  double shadowOpacity;
  bool sortByY;
  int depthBias;

  late final List<ui.Rect> _frames;
  final _paint = ui.Paint()..isAntiAlias = false;
  final _shadow = ui.Paint()..isAntiAlias = false;
  final _lit = ui.Paint()..isAntiAlias = false;
  ui.FragmentShader? _shader;
  Float32List _src = Float32List(0), _transforms = Float32List(0);

  void _syncDepth() {
    if (sortByY) {
      final next = (position.y * 16).round() + depthBias;
      if (priority != next) priority = next;
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _syncDepth();
  }

  @override
  void onRemove() {
    _lit.shader = null;
    _shader?.dispose();
    _shader = null;
    super.onRemove();
  }

  void _bindLight(SpriteStackLight l) {
    final shader = _shader ??= asset.program!.fragmentShader();
    final az = l.azimuth - yaw;
    final horizontal = math.cos(l.elevation);
    shader
      ..setFloat(0, 1 / asset.texture.width)
      ..setFloat(1, 1 / asset.texture.height)
      ..setFloat(2, math.cos(az) * horizontal)
      ..setFloat(3, math.sin(az) * horizontal)
      ..setFloat(4, math.sin(l.elevation))
      ..setFloat(5, l.ambient)
      ..setFloat(6, l.power)
      ..setImageSampler(0, asset.texture, filterQuality: ui.FilterQuality.none)
      ..setImageSampler(1, asset.normal!, filterQuality: ui.FilterQuality.none);
    _lit.shader = shader;
  }

  @override
  void render(ui.Canvas canvas) {
    final d = asset.layout;
    final view = pitch.clamp(.1, math.pi / 2);
    final flat = math.sin(view);
    final vertical = math.cos(view) / flat;
    final step = d.spacing * vertical;
    final dx = d.pivot.dx, dy = d.pivot.dy;
    final c = math.cos(yaw), s = math.sin(yaw);
    canvas.save();
    canvas.translate(size.x / 2, size.y / 2);
    canvas.scale(1, flat);
    if (asset.shadow != null && shadowOpacity > 0) {
      canvas.save();
      canvas.rotate(yaw);
      _shadow.color = ui.Color.fromRGBO(
        255,
        255,
        255,
        shadowOpacity.clamp(0, 1),
      );
      canvas.drawImage(asset.shadow!, ui.Offset(-dx, -dy), _shadow);
      canvas.restore();
    }

    final lit = light != null && asset.normal != null;
    if (lit) _bindLight(light!);
    // Repeat a slice across large projected gaps; cap grazing-angle overdraw.
    final copies = step.ceil().clamp(1, 12);
    final count = 1 + (d.layers - 1) * copies;
    // CanvasKit's drawAtlas uses linear sampling even with FilterQuality.none.
    final batch = !lit && !kIsWeb;
    if (batch && _src.length != count * 4) {
      _src = Float32List(count * 4);
      _transforms = Float32List(count * 4);
    }
    final tx = dy * s - dx * c, ty = -dx * s - dy * c;
    for (int i = 0; i < count; i++) {
      final layer = (i + copies - 1) ~/ copies;
      final rect = _frames[layer];
      final lift = i * step / copies + (layer ~/ groupSize) * _gap * vertical;
      if (!batch) {
        canvas.save();
        canvas.translate(0, -lift);
        canvas.rotate(yaw);
        canvas.translate(-dx - rect.left, -dy - rect.top);
        if (lit) {
          canvas.drawRect(rect, _lit);
        } else {
          canvas.drawImageRect(asset.texture, rect, rect, _paint);
        }
        canvas.restore();
      } else {
        final k = i * 4;
        _src[k] = rect.left;
        _src[k + 1] = rect.top;
        _src[k + 2] = rect.right;
        _src[k + 3] = rect.bottom;
        _transforms[k] = c;
        _transforms[k + 1] = s;
        _transforms[k + 2] = tx;
        _transforms[k + 3] = ty - lift;
      }
    }
    if (batch) {
      canvas.drawRawAtlas(
        asset.texture,
        _transforms,
        _src,
        null,
        null,
        null,
        _paint,
      );
    }
    canvas.restore();
  }
}

import 'dart:math';
import 'dart:ui';

import 'daylight.dart';
import 'ford_map.dart';
import 'relief.dart';
import 'willows.dart';

class Landscape {
  Landscape._(this.map, this._program);
  final FordMap map;
  final FragmentProgram _program;
  final _materials = <Prop, FragmentShader>{};
  final _meadow = <({Rect bounds, Vertices mesh, FragmentShader shader})>[];
  final _halo = DaylightHalo();
  final _leaves = Willows();
  final _pen = Paint();
  final _shade = Paint()..color = const Color(0x1a000000);
  final _sun = Paint()
    ..blendMode = BlendMode.screen
    ..shader = Gradient.radial(
      const Offset(-1690, -1100),
      5100,
      const [
        Color(0x22ffd58a),
        Color(0x22ffd58a),
        Color(0x1fffd58a),
        Color(0x19ffd58a),
        Color(0x11ffd58a),
        Color(0x09ffd58a),
        Color(0x03ffd58a),
        Color(0x00ffd58a),
      ],
      const [0, .28, .40, .52, .64, .76, .88, 1],
    );
  Image? _ground;
  FragmentShader? _water;

  static Future<Landscape> load() async {
    final wash = await FragmentProgram.fromAsset('$root/shaders/wash.frag');
    final relief = await FragmentProgram.fromAsset(
      '$root/shaders/relief_prop.frag',
    );
    final scene = Landscape._(await FordMap.load(), relief);
    try {
      scene._prepare(wash);
      return scene;
    } catch (_) {
      scene.dispose();
      rethrow;
    }
  }

  static Rect _world(Rect rect) => Rect.fromLTWH(
    Relief.origin.dx + rect.left * Relief.sx,
    Relief.origin.dy + rect.top * Relief.sy,
    rect.width * Relief.sx,
    rect.height * Relief.sy,
  );

  void _prepare(FragmentProgram wash) {
    final mask = _world(map.mask);
    final ground = _ground = Relief.bake(map);
    _water = wash.fragmentShader()
      ..setFloat(0, mw)
      ..setFloat(1, mh)
      ..setFloat(3, mask.left)
      ..setFloat(4, mask.top)
      ..setFloat(5, 1 / mask.width)
      ..setFloat(6, 1 / mask.height)
      ..setImageSampler(0, ground, filterQuality: FilterQuality.low)
      ..setImageSampler(1, map.shadow, filterQuality: FilterQuality.low)
      ..setImageSampler(2, map.ao, filterQuality: FilterQuality.low);
    for (final item in map.meadow) {
      final patch = _world(item.flat);
      final bounds = patch.shift(
        Relief.project(map, patch.center) - patch.center,
      );
      _meadow.add((
        bounds: bounds.inflate(12),
        mesh: Relief.mesh(map, patch: patch, flip: item.flip),
        shader: _material(item, bounds, ground: true),
      ));
    }
  }

  // CanvasKit can defer a draw, so every placement retains its own uniforms.
  FragmentShader _material(Prop item, Rect bounds, {bool ground = false}) {
    final sign = item.flip ? -1.0 : 1.0;
    return _materials[item] = _program.fragmentShader()
      ..setImageSampler(
        0,
        map.images[item.id]!,
        filterQuality: FilterQuality.medium,
      )
      ..setImageSampler(
        1,
        map.normals[item.id]!,
        filterQuality: FilterQuality.medium,
      )
      ..setFloat(0, bounds.center.dx)
      ..setFloat(1, bounds.center.dy)
      ..setFloat(2, sign * bounds.width)
      ..setFloat(3, bounds.height)
      ..setFloat(4, sign * Relief.sy / Relief.sx)
      ..setFloat(5, ground ? 1 : 0);
  }

  void paint(Canvas canvas, Rect view, double time) {
    _water!.setFloat(2, time);
    canvas.drawRect(field, _pen..shader = _water);
    for (final patch in _meadow) {
      if (patch.bounds.overlaps(view)) {
        canvas.drawVertices(
          patch.mesh,
          BlendMode.srcOver,
          _pen..shader = patch.shader,
        );
      }
    }
    canvas.drawRect(field, _sun);
    canvas.drawRect(field, _shade);
    _halo.paint(canvas, time, foreground: false);
    final area = Rect.fromPoints(
      Relief.grid(view.topLeft),
      Relief.grid(view.bottomRight),
    );
    canvas.save();
    canvas.translate(Relief.origin.dx, Relief.origin.dy);
    canvas.scale(Relief.sx, Relief.sy);
    for (final p in map.props) {
      if (!area.overlaps(p.bounds)) continue;
      final box = p.bounds;
      _pen.shader = _materials[p.item] ?? _material(p.item, _world(box));
      canvas.save();
      if (p.item.id == 'reeds') {
        final bend =
            .026 *
            sin(time * 1.85 + p.item.foot.dx * .013 + p.item.foot.dy * .004);
        canvas.translate(-bend * box.bottom, 0);
        canvas.skew(bend, 0);
      }
      canvas.translate(box.center.dx, box.center.dy);
      canvas.scale(p.item.flip ? -box.width : box.width, box.height);
      canvas.drawRect(const Rect.fromLTWH(-.5, -.5, 1, 1), _pen);
      canvas.restore();
    }
    canvas.restore();
    _halo.paint(canvas, time, foreground: true);
    _leaves.paint(canvas, time);
  }

  void dispose() {
    _pen.shader = null;
    _sun.shader?.dispose();
    _halo.dispose();
    _water?.dispose();
    _ground?.dispose();
    for (final patch in _meadow) {
      patch.mesh.dispose();
    }
    for (final shader in _materials.values) {
      shader.dispose();
    }
    _leaves.dispose();
    map.dispose();
  }
}

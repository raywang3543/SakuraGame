import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Ray, Vector4;

import 'geometry.dart';
import 'cut.dart';
import 'materials.dart';
import 'pose.dart';

/// Bake sunlight in model space once, before the pieces move. They retain
/// matching contact shadows and exactly the same colors after reassembly.
class _Sun {
  static const n = 704;
  // The ground of a tall, centered model may sit below y = 0.
  final depth = Float32List(n * n)
    ..fillRange(0, n * n, double.negativeInfinity);
  double u(V p) => 330 + 23 * (p.x + .54 * p.y);
  double v(V p) => 389 + 23 * (p.z - .42 * p.y);
  void draw(Face f) {
    final a = f.a.p, b = f.b.p, c = f.c.p;
    final ax = u(a), bx = u(b), cx = u(c), ay = v(a), by = v(b), cy = v(c);
    final det = (by - cy) * (ax - cx) + (cx - bx) * (ay - cy);
    if (det.abs() < .001) return;
    final l = math.min(ax, math.min(bx, cx)).floor().clamp(0, n - 1),
        r = math.max(ax, math.max(bx, cx)).ceil().clamp(0, n - 1),
        t = math.min(ay, math.min(by, cy)).floor().clamp(0, n - 1),
        d = math.max(ay, math.max(by, cy)).ceil().clamp(0, n - 1);
    for (var y = t; y <= d; y++) {
      for (var x = l; x <= r; x++) {
        final i = ((by - cy) * (x - cx) + (cx - bx) * (y - cy)) / det;
        final j = ((cy - ay) * (x - cx) + (ax - cx) * (y - cy)) / det;
        if (i < 0 || j < 0 || i + j > 1) continue;
        final z = i * a.y + j * b.y + (1 - i - j) * c.y;
        final k = y * n + x;
        if (z > depth[k]) depth[k] = z;
      }
    }
  }

  double shade(V p) {
    final k = v(p).round() * n + u(p).round();
    if (k < n + 1 || k >= depth.length - n - 1) return 1;
    final y = p.y + .115;
    int hit(int i) => depth[i] > y ? 1 : 0;
    return 1 -
        .067 * (hit(k) + hit(k + 1) + hit(k - 1) + hit(k + n) + hit(k - n));
  }
}

MeshGeometry _mesh(Part part, _Sun sun) {
  final n = part.faces.length * 3;
  final xyz = Float32List(n * 3),
      uv = Float32List(n * 2),
      colors = Float32List(n * 4);
  final dir = V(-.54, 1, .42).normalized();
  double linear(int channel) => math.pow((channel & 255) / 255, 2.2).toDouble();
  int i = 0;
  for (final f in part.faces) {
    final normal = f.normal;
    final diffuse =
        .56 + .58 * math.max(0.0, normal.dot(dir)) + .1 * normal.y.abs();
    final r = linear(f.color >> 16) * diffuse * 1.09,
        g = linear(f.color >> 8) * diffuse,
        b = linear(f.color) * diffuse * .94;
    for (final v in [f.a, f.b, f.c]) {
      final p = v.p;
      xyz[i * 3] = p.x;
      xyz[i * 3 + 1] = p.y;
      xyz[i * 3 + 2] = p.z;
      uv[i * 2] = v.u;
      uv[i * 2 + 1] = v.v;
      final k = sun.shade(p);
      colors[i * 4] = r * k + .006;
      colors[i * 4 + 1] = g * k + .005;
      colors[i * 4 + 2] = b * k + .012;
      colors[i * 4 + 3] = 1;
      i++;
    }
  }
  return MeshGeometry.fromArrays(positions: xyz, texCoords: uv, colors: colors);
}

class Stage3D {
  final scene = Scene();
  final cam = OrthographicCamera(
    position: V(0, 0, 385),
    target: V.zero(),
    projection: OrthographicProjection(near: .1, far: 770),
  );
  final nodes = <Node>[], ghosts = <Node>[];
  final mats = <UnlitMaterial>[];
  final shots = <ui.Image>[];
  final PuzzleModel model;
  late Pieces pieces;
  late int buildMs, cutMs;
  Stage3D(this.model);
  Future<void> prepare() async {
    final sw = Stopwatch()..start();
    final faces = model.generate();
    buildMs = sw.elapsedMilliseconds;
    sw.reset();
    pieces = SurfaceCutter(model.field).run(faces);
    cutMs = sw.elapsedMilliseconds;
    final atlas = await paintAtlas();
    scene
      ..toneMapping = ToneMappingMode.linear
      ..antiAliasingMode = AntiAliasingMode.msaa;
    final sun = _Sun();
    for (final part in pieces.parts) {
      part.faces.forEach(sun.draw);
    }
    final ghost = UnlitMaterial()
      ..doubleSided = true
      ..alphaMode = AlphaMode.blend
      ..baseColorFactor = Vector4(1, .67, .24, .22);
    for (final part in pieces.parts) {
      final geometry = _mesh(part, sun);
      final mat = UnlitMaterial(colorTexture: atlas)..doubleSided = true;
      mats.add(mat);
      final node = Node(name: 'piece${part.id}', mesh: Mesh(geometry, mat));
      final guide = Node(name: 'hint', mesh: Mesh(geometry, ghost))
        ..visible = false
        ..raycastable = false;
      scene
        ..add(node)
        ..add(guide);
      nodes.add(node);
      ghosts.add(guide);
      part.faces.clear();
    }
    await scene.warmUp([RenderView(camera: cam)]);
    final pace = scene.maxGpuFramesInFlight;
    scene.maxGpuFramesInFlight = 0;
    for (final view in model.cameras) {
      shots.add(await _capture(view));
    }
    scene.maxGpuFramesInFlight = pace;
  }

  void draw(ui.Canvas canvas, ui.Size size, double scale, double ratio) {
    cam.projection.size = OrthographicSize.height(size.height / scale);
    scene.render(
      cam,
      canvas,
      viewport: ui.Offset.zero & size,
      pixelRatio: ratio,
    );
  }

  Future<ui.Image> _capture(ViewAngle view) async {
    const size = ui.Size(1260, 900);
    final recorder = ui.PictureRecorder(), canvas = ui.Canvas(recorder);
    final pose = Pose(V(0, 2.14, 0), ui.Offset.zero, view.yaw, view.pitch);
    for (final node in nodes) {
      node.localTransform = pose.matrix(0);
    }
    // A paced view may otherwise re-present the preceding camera image.
    // Prime each view before recording the finished reference.
    final scale = size.height / view.span;
    final warm = ui.PictureRecorder();
    draw(ui.Canvas(warm), size, scale, 1);
    warm.endRecording().dispose();
    await Future<void>.delayed(const Duration(milliseconds: 56));
    canvas.drawRect(
      ui.Offset.zero & size,
      ui.Paint()
        ..shader = ui.Gradient.radial(const ui.Offset(632, 416), 780, const [
          ui.Color(0xff96b7a7),
          ui.Color(0xff153e49),
        ]),
    );
    draw(canvas, size, scale, 1);
    final pic = recorder.endRecording();
    try {
      return await pic.toImage(1260, 900);
    } finally {
      pic.dispose();
    }
  }

  int? pick(ui.Offset xy) {
    final result = scene.raycast(
      Ray.originDirection(V(xy.dx, -xy.dy, 385), V(0, 0, -1)),
    );
    return result == null ? null : nodes.indexOf(result.node);
  }

  void dispose() {
    for (final shot in shots) {
      shot.dispose();
    }
    scene.dispose();
  }
}

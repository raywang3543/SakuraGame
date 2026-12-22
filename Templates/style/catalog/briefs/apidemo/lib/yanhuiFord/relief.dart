import 'dart:typed_data';
import 'dart:ui';

import 'ford_map.dart';

const mw = 2070.0, mh = 2050.0, cw = mw / 47;
const field = Rect.fromLTWH(-mw / 2, -mh / 2, mw, mh);

/// Logical cells are centred on the inner corners of the editor grid.
abstract final class Relief {
  static const sx = cw / 48, sy = 25 / 48;
  static const origin = Offset(-mw / 2 - cw / 2, -mh / 2 - 12.5);
  static Offset grid(Offset p) =>
      Offset((p.dx - origin.dx) / sx, (p.dy - origin.dy) / sy);
  static Offset project(FordMap asset, Offset p) =>
      p - Offset(0, asset.elevationAt(grid(p)) * sy);

  /// Project in world units. The same mesh works at any camera scale.
  // A material patch uses exactly the ground triangles under its sprite,
  // with local UV coordinates centred at zero. The shader clips the border.
  static Vertices mesh(FordMap asset, {Rect? patch, bool flip = false}) {
    final points = <Offset>[], uv = <Offset>[], indices = <int>[];
    const cols = 94, rows = 164;
    final left = patch == null
        ? 0
        : ((patch.left / mw + .5) * cols).floor().clamp(0, cols);
    final top = patch == null
        ? 0
        : ((patch.top / mh + .5) * rows).floor().clamp(0, rows);
    final right = patch == null
        ? cols
        : ((patch.right / mw + .5) * cols).ceil().clamp(0, cols);
    final bottom = patch == null
        ? rows
        : ((patch.bottom / mh + .5) * rows).ceil().clamp(0, rows);
    for (var y = top; y <= bottom; y++) {
      for (var x = left; x <= right; x++) {
        final p = Offset((x / cols - .5) * mw, (y / rows - .5) * mh);
        uv.add(
          patch == null
              ? p
              : Offset(
                  (p.dx - patch.center.dx) / patch.width * (flip ? -1 : 1),
                  (p.dy - patch.center.dy) / patch.height,
                ),
        );
        points.add(y == 0 || y == rows ? p : project(asset, p));
        if (x == left || y == top) continue;
        final b = points.length - 1, a = b - (right - left) - 2;
        indices.addAll([a, a + 1, b, b, b - 1, a]);
      }
    }
    return Vertices(
      VertexMode.triangles,
      points,
      textureCoordinates: uv,
      indices: indices,
    );
  }

  /// Map texel coordinates back to the unprojected world rectangle.
  static void warp(Canvas c, Vertices mesh, Image flat, Rect area) {
    // ImageShader retains its own handle. The caller owns the flat buffer.
    final shader = ImageShader(
      flat,
      TileMode.clamp,
      TileMode.clamp,
      Float64List.fromList([
        area.width / flat.width,
        0,
        0,
        0,
        0,
        area.height / flat.height,
        0,
        0,
        0,
        0,
        1,
        0,
        area.left,
        area.top,
        0,
        1,
      ]),
      filterQuality: FilterQuality.low,
    );
    try {
      c.drawVertices(mesh, BlendMode.srcOver, Paint()..shader = shader);
    } finally {
      shader.dispose();
    }
  }

  static Image bake(FordMap grid) {
    const density = 1.5;
    final w = (mw * density).round(), h = (mh * density).round();
    Image raster(void Function(Canvas) draw) {
      final recorder = PictureRecorder();
      final canvas =
          Canvas(recorder, Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()))
            ..scale(density)
            ..translate(-field.left, -field.top);
      draw(canvas);
      final picture = recorder.endRecording();
      try {
        return picture.toImageSync(w, h);
      } finally {
        picture.dispose();
      }
    }

    final flat = raster((c) {
      c.translate(Relief.origin.dx, Relief.origin.dy);
      c.scale(Relief.sx, Relief.sy);
      grid.renderGround(c);
    });
    try {
      final mesh = Relief.mesh(grid);
      try {
        return raster((c) => Relief.warp(c, mesh, flat, field));
      } finally {
        mesh.dispose();
      }
    } finally {
      flat.dispose();
    }
  }
}

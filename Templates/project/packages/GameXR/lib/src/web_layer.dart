import 'dart:js_interop';
import 'dart:ui' as ui;

// Flutter Scene 0.24.3 exposes its shared WebGL context and resolve texture
// only here. Keep this version-specific bridge isolated from native builds.
// ignore: implementation_imports
import 'package:flutter_scene/src/gpu/web/webgl/_webgl.dart'
    show webGlContext, WebGlTexture;
import 'package:kinetic_engine_3d/engine_3d.dart';
import 'package:web/web.dart' as web;

@JS('XRWebGLLayer')
extension type XRLayer._(JSObject _) implements JSObject {
  external XRLayer(
    JSObject session,
    web.WebGL2RenderingContext gl,
    JSObject options,
  );
  external web.XRViewport? getViewport(JSObject view);
  external web.WebGLFramebuffer get framebuffer;
}

typedef _GL = web.WebGL2RenderingContext;
typedef Eye = ({Camera camera, web.XRViewport viewport});

/// Render both eyes in one scene update and present directly on the GPU.
final class XRPresenter {
  static Future<XRLayer> createLayer(JSObject session) async {
    final gl = webGlContext.gl;
    await gl.makeXRCompatible().toDart;
    return XRLayer(
      session,
      gl,
      {
            'antialias': false,
            'alpha': true,
            'depth': false,
            'stencil': false,
          }.jsify()!
          as JSObject,
    );
  }

  XRPresenter(this.layer);
  final XRLayer layer;
  final _gl = webGlContext.gl;
  final _read =
      webGlContext.gl.createFramebuffer() ??
      (throw StateError('Cannot allocate WebXR read framebuffer'));
  final _targets = <RenderTexture>[];

  void draw(Scene scene, List<Eye> eyes) {
    final views = <RenderView>[];
    for (final (i, eye) in eyes.indexed) {
      final v = eye.viewport;
      if (_targets.length == i) {
        _targets.add(RenderTexture(width: v.width, height: v.height));
      } else if (_targets[i].width != v.width ||
          _targets[i].height != v.height) {
        _targets[i].resize(v.width, v.height);
      }
      views.add(RenderView(camera: eye.camera, target: _targets[i], order: i));
    }
    final recorder = ui.PictureRecorder();
    try {
      scene.renderViews(
        views,
        ui.Canvas(recorder),
        region: const ui.Rect.fromLTWH(0, 0, 1, 1),
        pixelRatio: 1,
      );
    } finally {
      recorder.endRecording().dispose();
    }

    final scissor = _gl.isEnabled(_GL.SCISSOR_TEST);
    try {
      _gl.disable(_GL.SCISSOR_TEST);
      _gl.bindFramebuffer(_GL.READ_FRAMEBUFFER, _read);
      _gl.bindFramebuffer(_GL.DRAW_FRAMEBUFFER, layer.framebuffer);
      for (final (i, eye) in eyes.indexed) {
        final texture = _targets[i].texture as WebGlTexture?;
        if (texture == null) continue;
        final v = eye.viewport;
        _gl.framebufferTexture2D(
          _GL.READ_FRAMEBUFFER,
          _GL.COLOR_ATTACHMENT0,
          _GL.TEXTURE_2D,
          texture.glTexture,
          0,
        );
        // Match Flutter Scene's bottom-up WebGL presentation.
        _gl.blitFramebuffer(
          0,
          0,
          v.width,
          v.height,
          v.x,
          v.y + v.height,
          v.x + v.width,
          v.y,
          _GL.COLOR_BUFFER_BIT,
          _GL.NEAREST,
        );
      }
    } finally {
      _gl.bindFramebuffer(_GL.FRAMEBUFFER, null);
      if (scissor) _gl.enable(_GL.SCISSOR_TEST);
    }
  }

  void dispose() {
    _gl.deleteFramebuffer(_read);
    for (final target in _targets) {
      target.dispose();
    }
    _targets.clear();
  }
}

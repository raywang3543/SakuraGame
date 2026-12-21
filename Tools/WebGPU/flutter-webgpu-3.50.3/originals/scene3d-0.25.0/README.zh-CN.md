# scene3d

[English](README.md)

Scene 引擎中独立于 Flutter 的三维模块，包含场景图、PBR 渲染器、材质与 `.fmat` 格式、动画、物理和音频接口、导入器，以及编译引擎着色器的构建工具。

大多数应用依赖 [`flutter_scene`](https://pub.dev/packages/flutter_scene)，它会导出本包的全部内容。需要脱离 Flutter 运行引擎时，可直接使用本包。

## 在普通网页中使用

```dart
import 'package:scene3d/browser.dart';
import 'package:scene3d/scene.dart';
import 'package:vector_math/vector_math.dart';
import 'package:web/web.dart' as web;

Future<void> main() async {
  installBrowserHost();
  // 在创建第一个场景前调用，WebGPU 会在这里获取设备。
  await Scene.preload();
  final scene = Scene()
    ..add(
      Node(
        mesh: Mesh(CuboidGeometry(Vector3.all(1)), PhysicallyBasedMaterial()),
      ),
    );
  BrowserSceneView(
    canvas: web.document.querySelector('#scene')! as web.HTMLCanvasElement,
    scene: scene,
    camera: PerspectiveCamera(position: Vector3(2, 2, 4)),
  ).start();
}
```

运行 `dart run scene3d:build --output web` 编译引擎着色器、`.fmat` 材质和 `assets/` 下的场景，并将结果复制到网页所在目录。用 `dart compile js` 编译网页。启用 WebGPU 时添加 `-Dflutter_scene.webgpu=true`，构建阶段也要加上 `--webgpu`。完整网页示例见 `examples/web_standalone`。

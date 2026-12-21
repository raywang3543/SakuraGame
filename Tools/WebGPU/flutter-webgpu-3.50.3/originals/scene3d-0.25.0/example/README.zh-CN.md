# scene3d 示例

[English](README.md)

在普通网页上显示受光照的立方体，无需 Flutter。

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

运行 `dart run scene3d:build --output web` 将引擎着色器编译到网页所在目录，再执行 `dart compile js`。完整网页示例见 [`examples/web_standalone`](https://github.com/bdero/flutter_scene/tree/master/examples/web_standalone)。

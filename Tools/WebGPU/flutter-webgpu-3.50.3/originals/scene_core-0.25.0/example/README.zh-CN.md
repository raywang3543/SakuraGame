# scene_core 示例

[English](README.md)

无需 Flutter 即可将网页设为引擎宿主。`package:scene3d` 在此基础上构建场景。

```dart
import 'package:scene_core/browser.dart';

void main() {
  // 引擎随后通过 URL 获取资源，并用 WebGL2 绘制。
  installBrowserHost();
}
```

完整网页示例见 [`examples/web_standalone`](https://github.com/bdero/flutter_scene/tree/master/examples/web_standalone)。

# scene_core

[English](README.md)

Scene 引擎的基础模块，可独立于 Flutter 运行。它包含 GPU 接口及 WebGL2、WebGPU 后端、嵌入方需要实现的宿主接口和引擎 API 使用的值类型。

大多数应用依赖 [`flutter_scene`](https://pub.dev/packages/flutter_scene)，它会导出本包的全部内容。需要脱离 Flutter 运行引擎时，可直接使用本包。在 Web 上，`package:scene_core/browser.dart` 将网页设为宿主。其他嵌入方使用 `package:scene_core/host.dart` 提供的接口。

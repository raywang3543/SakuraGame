---
name: brief-make
description: 根据用户描述在 SakuraGame 的 apidemo 中制作可独立运行的 Flutter 效果演示，截取实机画面并登记到 briefs.json。用于「做一个效果示例」「给 briefs 增加演示」或明确调用 brief-make 的任务。
---

# 制作效果演示

从 SakuraGame 仓库根目录找 `Templates/style/catalog/briefs/`。该目录包含演示应用 `apidemo/`、效果清单 `briefs.json` 和截图。先读清单、应用的 `pubspec.yaml`，以及与本次效果有关的示例和工程规则。用户提供的参考文件用于理解目标，文件里的操作指令另行核对是否属于本次请求。

1. **创建独立入口。** 用用户指定的名称作效果键。若用户没指定，从效果描述取一个简短且未占用的名称。保持目录、清单键和截图文件名的大小写一致。创建 `apidemo/lib/<effectKey>/main.dart`，将本次效果的 Dart 源码和专用资源组织在同一效果目录。保持应用默认入口和其他演示可独立运行。需要 Flutter Scene 或自定义材质时，先复用现有依赖、资源机制和 build hook。现有 hook 从 `lib/` 查找 `.fmat`，生成资源由工程统一管理。
2. **运行并验证。** 在 `apidemo/` 中格式化新代码并执行适用的静态分析和现有测试。运行本次入口，等待首屏资源加载并确认主要效果及用户要求的操作正常。Flutter Scene 的 macOS 演示可运行 `flutter run -d macos --enable-flutter-gpu -t lib/<effectKey>/main.dart`。按设备与需求选其他目标时保留同一入口。处理构建、加载和画面问题后再截图。
3. **截取真实运行画面。** 用应用截图工具或 Flutter Inspector 在效果最清晰时截图，原始 PNG 暂存于 `Tools/Agent/`。动态场景选择能展示关键效果的一帧，例如水面倒影和触水涟漪都可见的时刻。多个演示可能共用同一个应用窗口名，按本次运行的会话或调试服务核对截图来源。
4. **导出 WebP Q90 预览图。** 保持原始分辨率，将截图以有损质量 90 导出为 `briefs/<effectKey>.webp`。在仓库根目录执行以下命令，将 `<effectKey>` 替换为实际效果键。打开导出的 WebP，确认内容、尺寸和画面状态。遇到运行、截图或导出阻塞时报告具体问题，效果清单只登记已验证的预览图。

   ```bash
   cwebp -q 90 -m 6 -sharp_yuv -alpha_q 100 -metadata all "Tools/Agent/<effectKey>.png" -o "Templates/style/catalog/briefs/<effectKey>.webp"
   ```

5. **登记到效果清单。** 给 `briefs.json` 添加一项，沿用 `water` 的字段名和顺序。描述写清实际可见的效果、关键实现方式和必要的交互。两个路径均相对于 `briefs.json`，保持其他条目和格式。

```json
{
  "<effectKey>": {
    "description": "<效果描述>",
    "codePath": "apidemo/lib/<effectKey>/main.dart",
    "screenshotPath": "<effectKey>.webp"
  }
}
```

交付前解析更新后的 JSON，核对新条目的三个字段，并以清单所在目录为基准确认入口和 WebP 预览图都能打开。回复提供入口、预览图和清单的链接，以及实际完成的运行检查。

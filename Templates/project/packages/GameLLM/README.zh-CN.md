# GameLLM

[English](README.md)

GameLLM 是一个 Flutter 工作区插件，提供 Model Connect 的配置界面、配置管理和非流式模型调用。整个目录只包含一个 Dart 包 `game_llm`，无需安装 Model Connect 或其他本地插件。

## 接入游戏

将 `GameLLM` 整个目录复制到 `project/packages/`。在 `project/pubspec.yaml` 的 `workspace` 列表中加入 `packages/GameLLM`，保留已有成员。游戏应已启用 `resolution: workspace`。在 `project/game/pubspec.yaml` 的对应节点添加以下字段。

```yaml
dependencies:
  game_llm:
    path: ../packages/GameLLM
flutter:
  uses-material-design: true
```

在游戏目录执行 `flutter pub get`。在 MaterialApp 下调用弹窗，每套配置保留一个实例。

```dart
import 'package:flutter/widgets.dart';
import 'package:game_llm/game_llm.dart';

final llm = GameLLM(
  id: 'npc',
  storage: const LocalLlmConfigStorage(storageKey: 'my-game.llm.v5'),
);

Future<void> configure(BuildContext context) async {
  final saved = await llm.show(context);
  if (saved == null) return;
  // 在这里刷新游戏的模型状态。
}

Future<String?> reply(String prompt) async {
  final profile = await llm.current();
  if (profile == null) return null;
  final client = profile.createClient();
  try {
    final answer = await client.start(
      LlmRequest(messages: [LlmMessage.user(prompt)]),
    );
    return answer.stopReason == LlmStopReason.completed ? answer.text : null;
  } finally {
    client.close();
  }
}
```

## 界面与读取

- `GameLLMOverview(config: llm)` 展示配置摘要、重新读取、两个配置入口、可复制的示例和服务商列表。可选用 `LlmEditorialTheme.theme()`，弹窗自行应用主题。界面使用默认字体，插件不附带字体文件。
- `show(context)` 提供 12 个内置服务商选项和自定义地址，支持模型列表、手动输入、格式、思考模式、强度及联网搜索。切换地区时分别保留草稿。只有点击获取列表才会发起目录请求。
- `showSimple(context)` 仅编辑服务商和 API Key。保留当前服务商的高级设置。仅已配置自定义地址时显示该选项。两个入口共用当前弹窗，取消返回 `null`，保存返回 `LlmConfiguration`。
- `current()` 读取本实例的配置。为保持原有调用方式，`getConfiguration()` 和下列 getter 省略 `id` 时始终读取 `common`。用 `getModelId(id: 'npc')` 指定记录。未配置返回 `null`，存储或解密错误会抛出异常。原类型名 `LlmApiConfig` 也可用。
- 可单独读取 `getBaseUrl`、`getRequestUrl`、`getModelId`、`getApiFormat`、`getThinkingMode`、`getReasoningEffort`、`getWebSearchEnabled` 和 `getApiKey`。直接发送 HTTP 时用完整的 `requestUrl`，调用 SDK 时用 `baseUrl`。

## 请求和工具

客户端支持 Chat Completions、Responses、Anthropic Messages。客户端自动合并思考与搜索选项，自行发送 HTTP 时使用 `profile.applyRequestParameters(body)`。支持的搜索默认开启，可能产生额外费用。内置能力表沿用 Model Connect 快照，实际权限取决于账号与服务商。浏览器可能受 CORS 限制。

通过 `LlmToolDefinition` 声明工具。仅在 `stopReason == LlmStopReason.toolCalls` 时处理调用。宿主检查名称、非空参数、`definition.schema.validate(arguments)` 及业务权限，按每个调用 ID 提交一个 `LlmToolResult`。用同一客户端的 `continueWith(response, results)` 继续，续轮状态只能消费一次。限制轮数并自行保证写操作幂等。插件不会执行游戏动作或自动重试 POST。

## 本地存储

默认保存版本 5 明文 JSON。同源游戏请用独立的 `storageKey`，避免共用同一记录。命名空间不能防止同源脚本读取数据。不要把开发者密钥打包进 Web 游戏，也不要打印密钥。启用加密时，通过 `encryptionKey` 传入宿主保管的 32 字节密钥的 Base64 字符串，只加密 API Key。使用 HTTPS 或 localhost。传入 `migratePlaintext: true` 可在读取已有明文时加密。原密钥缺失时无法解密。损坏记录可确认后备份并重建。可实现 `LlmConfigStorage` 或 `RecoverableLlmConfigStorage` 替换持久层。

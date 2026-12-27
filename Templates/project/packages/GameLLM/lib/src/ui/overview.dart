import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../game_llm.dart';
import '../configuration.dart';
import '../provider.dart';
import 'theme.dart';

const _snippet = '''import 'package:flutter/widgets.dart';
import 'package:game_llm/game_llm.dart';

final llm = GameLLM();

Future<LlmConfiguration?> configure(BuildContext context) {
  return llm.show(context);
}

Future<String?> reply(String prompt) async {
  final config = await llm.current();
  if (config == null) return null;
  final client = config.createClient();
  try {
    final answer = await client.start(
      LlmRequest(messages: [LlmMessage.user(prompt)]),
    );
    return answer.stopReason == LlmStopReason.completed
        ? answer.text : null;
  } finally {
    client.close();
  }
}''';

/// Embeddable settings page. The host owns the configuration instance.
class GameLLMOverview extends StatefulWidget {
  const GameLLMOverview({super.key, required this.config});
  final GameLLM config;
  @override
  State<GameLLMOverview> createState() => _OverviewState();
}

class _OverviewState extends State<GameLLMOverview> {
  late Future<LlmConfiguration?> _profile;
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.config.current();
  }

  @override
  void didUpdateWidget(GameLLMOverview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.config != oldWidget.config) _profile = widget.config.current();
  }

  Future<void> _open(bool simple) async {
    final owner = widget.config;
    setState(() => _editing = true);
    try {
      final value = await (simple
          ? owner.showSimple(context)
          : owner.show(context));
      if (mounted && owner == widget.config) {
        setState(() {
          _profile = owner.current();
        });
        if (value != null) _notify('配置已保存');
      }
    } finally {
      if (mounted) setState(() => _editing = false);
    }
  }

  void _notify(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _settings() => FutureBuilder<LlmConfiguration?>(
    future: _profile,
    builder: (context, snapshot) {
      final pending = snapshot.connectionState != ConnectionState.done;
      final c = pending ? null : snapshot.data;
      final locked = pending || _editing;
      final fields = <String, String?>{
        '服务商': c?.provider.label,
        'API 格式': c?.apiFormat.label,
        '模型 ID': c?.modelId,
        '思考模式': c?.reasoningSelection.thinkingMode.label,
        '思考强度': c?.reasoningSelection.effort.label,
        '联网搜索': c == null
            ? null
            : !c.webSearchCapabilities.supported
            ? '当前组合未支持'
            : c.webSearchEnabled
            ? '已开启'
            : '已关闭',
        'API Key': c == null ? null : '••••••••  已保存',
      };
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 18,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('模型服务', style: LlmEditorialTheme.heading(30)),
              Text(
                snapshot.hasError
                    ? '读取失败'
                    : c == null
                    ? '待配置'
                    : '已保存',
              ),
              TextButton.icon(
                onPressed: locked
                    ? null
                    : () => setState(() {
                        _profile = widget.config.current();
                      }),
                icon: const Icon(Icons.refresh),
                label: const Text('重新读取配置'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton(
                onPressed: locked ? null : () => _open(false),
                child: Text(c == null ? '配置模型服务' : '编辑配置'),
              ),
              OutlinedButton(
                onPressed: locked ? null : () => _open(true),
                child: const Text('精简版配置'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (pending)
            const LinearProgressIndicator()
          else if (snapshot.hasError)
            const Text('无法读取配置，请检查存储权限、加密密钥或配置文件后重试。')
          else
            Table(
              columnWidths: const {0: FractionColumnWidth(.33)},
              border: const TableBorder(
                horizontalInside: BorderSide(
                  color: LlmEditorialTheme.line,
                  width: .5,
                ),
              ),
              children: [
                for (final field in fields.entries)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        child: Text(
                          field.key,
                          style: const TextStyle(
                            color: LlmEditorialTheme.muted,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        child: Text(
                          field.value ?? '尚未配置',
                          style: const TextStyle(fontSize: 17),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          const SizedBox(height: 12),
          const Text('配置默认保存在本机。获取模型列表和调用模型时会访问所选服务商。'),
        ],
      );
    },
  );

  Widget _example() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Wrap(
        spacing: 16,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text('简单接入', style: LlmEditorialTheme.heading(30)),
          TextButton.icon(
            icon: const Icon(Icons.copy_outlined),
            label: const Text('复制示例代码'),
            onPressed: () async {
              try {
                await Clipboard.setData(const ClipboardData(text: _snippet));
                _notify('示例代码已复制');
              } catch (_) {
                _notify('无法访问剪贴板，请手动复制。');
              }
            },
          ),
        ],
      ),
      const SizedBox(height: 20),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: const Text(
          _snippet,
          style: TextStyle(fontSize: 15, height: 1.8),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide =
              box.maxWidth >= 1080 &&
              MediaQuery.textScalerOf(context).scale(16) <= 20;
          const gap = SizedBox(height: 28);
          return SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 56 : 22,
              vertical: 24,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1280),
                child: SelectionArea(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Model Connect',
                        style: LlmEditorialTheme.heading(wide ? 40 : 30),
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      gap,
                      Text(
                        '连接模型，\n让灵感发生。',
                        style: LlmEditorialTheme.heading(wide ? 76 : 36),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        '为你的应用配置大模型服务。选择服务商、API 格式与模型，设置思考强度，开始连接。',
                        style: TextStyle(
                          fontSize: 18,
                          color: LlmEditorialTheme.muted,
                        ),
                      ),
                      gap,
                      const Divider(),
                      gap,
                      if (wide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 6, child: _settings()),
                            const SizedBox(width: 54),
                            Expanded(flex: 5, child: _example()),
                          ],
                        )
                      else ...[
                        _settings(),
                        gap,
                        const Divider(),
                        gap,
                        _example(),
                      ],
                      gap,
                      const Divider(),
                      gap,
                      Text('支持的服务商', style: LlmEditorialTheme.heading(24)),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 22,
                        runSpacing: 10,
                        children: [
                          for (final p in LlmProvider.values)
                            Text(
                              p.label,
                              style: LlmEditorialTheme.heading(
                                20,
                                weight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      gap,
                      const Divider(),
                      gap,
                      const Text(
                        '本地配置存储     ·     跨平台 Flutter     ·     简洁的 Dart API',
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    ),
  );
}

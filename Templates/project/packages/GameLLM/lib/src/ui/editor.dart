import 'package:material_ui/material_ui.dart';

import '../api_format.dart';
import '../configuration.dart';
import '../model_catalog.dart';
import '../provider.dart';
import '../reasoning_capabilities.dart';
import '../web_search.dart';
import 'draft.dart';
import 'theme.dart';

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({
    super.key,
    required this.simple,
    required this.read,
    required this.save,
    required this.loadModels,
    required this.backup,
  });
  final bool simple;
  final Future<LlmConfiguration?> Function() read;
  final Future<void> Function(LlmConfiguration) save;
  final Future<void> Function()? backup;
  final LlmModelLoader loadModels;

  @override
  State<ProfileEditor> createState() => _EditorState();
}

class _EditorState extends State<ProfileEditor> {
  final _drafts = <LlmProvider, ProfileDraft>{};
  final _secret = TextEditingController(),
      _model = TextEditingController(),
      _url = TextEditingController();
  final _form = GlobalKey<FormState>();
  ProfileDraft? _selected;
  bool _busy = true, _hidden = true, _recover = false, _fetching = false;
  String? _error, _notice;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_secret, _model, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _recover = false;
      _error = null;
    });
    try {
      final saved = await widget.read();
      if (!mounted) return;
      _select(saved?.provider ?? LlmProvider.deepseek, saved);
    } catch (e) {
      _error = '无法读取配置，请检查存储权限、加密密钥或配置文件后重试。';
      _recover = e is FormatException && widget.backup != null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _select(LlmProvider provider, [LlmConfiguration? saved]) {
    final d = _drafts.putIfAbsent(
      provider,
      () => ProfileDraft(provider, saved),
    );
    setState(() {
      _selected = d;
      _secret.text = d.key;
      _url.text = d.address;
      _model.text = d.model;
      _hidden = true;
      _error = null;
      _invalidate();
      if (!widget.simple) d.normalize();
    });
  }

  void _invalidate() {
    _ticket++;
    _notice = null;
    _fetching = false;
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('重新配置模型？'),
        content: const Text('先备份无法读取的配置，再重新填写模型和 API Key。更换过密钥时也可以先恢复原密钥。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('备份并重新配置'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;
    setState(() => _busy = true);
    try {
      await widget.backup!();
      if (mounted) await _load();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = '备份失败，请检查存储权限后重试。';
        });
      }
    }
  }

  Future<void> _refresh(ProfileDraft draft) async {
    final token = draft.key.trim();
    if (token.isEmpty) {
      setState(() => _notice = '请先填写此服务商的 API Key，再获取模型列表。');
      return;
    }
    final ticket = ++_ticket;
    setState(() {
      _notice = null;
      _fetching = true;
    });
    try {
      final models = await widget.loadModels(draft.provider, token);
      if (!mounted || ticket != _ticket) return;
      if (models.isEmpty) throw const FormatException();
      draft.models = models.toSet().toList();
      _notice = '已获取 ${draft.models.length} 个模型，请展开选择。';
    } catch (_) {
      if (mounted && ticket == _ticket) {
        _notice = '获取失败，请检查 Key、网络或跨域限制，也可手动输入模型。';
      }
    } finally {
      if (mounted && ticket == _ticket) setState(() => _fetching = false);
    }
  }

  Future<void> _commit() async {
    final d = _selected;
    if (_busy ||
        d == null ||
        !d.provider.supportsApiFormat(d.format) ||
        !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final profile = d.snapshot();
      profile.reasoningCapabilities.validate(profile.reasoningSelection);
      await widget.save(profile);
      if (mounted) Navigator.pop(context, profile);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = switch (e) {
            LlmReasoningConfigurationException() ||
            LlmWebSearchConfigurationException() => e.toString(),
            _ => '无法保存配置，请检查存储权限后重试。',
          };
        });
      }
    }
  }

  Widget _menu<T extends Enum>(
    String title,
    T value,
    Iterable<T> choices,
    String Function(T) label,
    void Function(T) choose, {
    bool Function(T)? allowed,
  }) {
    return DropdownButtonFormField<T>(
      key: ValueKey((title, value)),
      initialValue: value,
      isExpanded: true,
      menuMaxHeight: 320,
      decoration: InputDecoration(labelText: title),
      iconDisabledColor: LlmEditorialTheme.ink,
      items: [
        for (final item in choices)
          DropdownMenuItem(
            value: item,
            enabled: allowed?.call(item) ?? true,
            child: Text(
              label(item),
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: allowed?.call(item) == false
                    ? LlmEditorialTheme.muted
                    : LlmEditorialTheme.ink,
              ),
            ),
          ),
      ],
      onChanged: _busy || choices.length < 2
          ? null
          : (next) {
              if (next != null && next != value) {
                setState(() {
                  choose(next);
                  _selected!.normalize();
                });
              }
            },
    );
  }

  List<Widget> _advanced(ProfileDraft d) {
    final web = d.web;
    final controls = d.controls;
    return [
      _menu(
        'API 格式',
        d.format,
        LlmApiFormat.values,
        (f) => f.label,
        (v) => d.format = v,
        allowed: d.provider.supportsApiFormat,
      ),
      if (d.provider == LlmProvider.custom)
        TextFormField(
          key: const Key('llm-base-url'),
          controller: _url,
          enabled: !_busy,
          autocorrect: false,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(
            labelText: 'Request URL',
            hintText: 'https://example.com/v1',
          ),
          validator: (s) => LlmConfiguration.isValidBaseUrl(s?.trim() ?? '')
              ? null
              : '请输入 HTTPS 地址，本机可使用 HTTP',
          onChanged: (s) => setState(() {
            d.address = s;
            d.normalize();
          }),
        ),
      TextFormField(
        key: const Key('llm-model-id'),
        controller: _model,
        enabled: !_busy,
        enableSuggestions: false,
        autocorrect: false,
        validator: (s) => s == null || s.trim().isEmpty ? '请输入模型 ID' : null,
        onChanged: (s) => setState(() {
          d.model = s;
          d.normalize();
        }),
        decoration: InputDecoration(
          labelText: '模型 ID',
          hintText: '选择或输入模型 ID',
          suffixIcon: d.models.isEmpty
              ? null
              : PopupMenuButton<String>(
                  icon: const Icon(Icons.expand_more),
                  tooltip: '选择模型',
                  enabled: !_busy,
                  itemBuilder: (_) => [
                    for (final name in d.models)
                      PopupMenuItem(value: name, child: Text(name)),
                  ],
                  onSelected: (s) => setState(() {
                    _model.text = d.model = s;
                    d.normalize();
                  }),
                ),
        ),
      ),
      if (d.provider.canListModels)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _busy || _fetching ? null : () => _refresh(d),
            icon: const Icon(Icons.refresh),
            label: Text(_fetching ? '正在获取…' : '获取模型列表'),
          ),
        ),
      if (_notice != null) Text(_notice!),
      _menu(
        '思考模式',
        d.mode,
        controls.thinkingModes,
        (m) => m.label,
        (v) => d.mode = v,
      ),
      _menu('思考强度', d.effort, controls.efforts, (v) => v.label, d.selectLevel),
      Text(controls.hint, style: Theme.of(context).textTheme.bodySmall),
      SwitchListTile(
        key: const Key('llm-web-search'),
        value: d.enabled,
        contentPadding: EdgeInsets.zero,
        title: const Text(
          '联网搜索',
          style: TextStyle(color: LlmEditorialTheme.ink),
        ),
        subtitle: Text(
          web.hint,
          style: const TextStyle(color: LlmEditorialTheme.muted),
        ),
        onChanged: _busy || !web.supported || web.alwaysEnabled
            ? null
            : (v) => setState(() => d.search = v),
      ),
    ];
  }

  Widget _fields(ProfileDraft d) {
    final providers = LlmProvider.values.where(
      (p) =>
          !widget.simple || p != LlmProvider.custom || _drafts.containsKey(p),
    );
    final fields = [
      _menu('服务商', d.provider, providers, (p) => p.label, _select),
      if (!widget.simple) ..._advanced(d),
      TextFormField(
        key: const Key('llm-api-key'),
        controller: _secret,
        enabled: !_busy,
        obscureText: _hidden,
        enableSuggestions: false,
        autocorrect: false,
        keyboardType: TextInputType.visiblePassword,
        onChanged: (s) => setState(() {
          d.key = s;
          _invalidate();
        }),
        onFieldSubmitted: (_) => _commit(),
        validator: (s) => s == null || s.trim().isEmpty ? '请输入 API Key' : null,
        decoration: InputDecoration(
          labelText: 'API Key',
          hintText: '输入 API Key',
          suffixIcon: widget.simple
              ? null
              : IconButton(
                  tooltip: _hidden ? '显示 API Key' : '隐藏 API Key',
                  onPressed: _busy
                      ? null
                      : () => setState(() => _hidden = !_hidden),
                  icon: Icon(
                    _hidden
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
        ),
      ),
    ];
    return Form(
      key: _form,
      child: KeyedSubtree(
        key: ValueKey(d.provider),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in fields)
              Padding(padding: const EdgeInsets.only(top: 16), child: field),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = _selected;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        constraints: const BoxConstraints(maxWidth: 680),
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        title: Text(
          widget.simple ? '精简版配置' : '模型服务',
          style: LlmEditorialTheme.heading(25),
        ),
        content: SizedBox(
          width: 600,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (d != null)
                _fields(d)
              else if (_busy)
                const CircularProgressIndicator()
              else ...[
                OutlinedButton(onPressed: _load, child: const Text('重新读取')),
                if (_recover)
                  TextButton(onPressed: _reset, child: const Text('重新配置')),
              ],
            ],
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed:
                _busy || d == null || !d.provider.supportsApiFormat(d.format)
                ? null
                : _commit,
            child: Text(
              _busy && d != null
                  ? '保存中…'
                  : widget.simple
                  ? '确认'
                  : '确定',
            ),
          ),
        ],
      ),
    );
  }
}

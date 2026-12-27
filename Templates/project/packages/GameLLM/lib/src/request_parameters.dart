import 'configuration.dart';
import 'reasoning_capabilities.dart';
import 'reasoning_parameters.dart';
import 'web_search.dart';

typedef _Body = Map<String, Object?>;

Object? _copy(Object? value) => switch (value) {
  Map() => <String, Object?>{
    for (final e in value.entries) e.key as String: _copy(e.value),
  },
  List() => value.map(_copy).toList(),
  _ => value,
};

bool _hosted(Object? item) {
  final kind = item is Map ? item['type'] : null;
  return kind is String &&
      (kind == 'web_search' || kind.startsWith('web_search_'));
}

extension LlmRequestParameters on LlmConfiguration {
  /// Merge only the fields controlled by this profile. Preserve function
  /// declarations, unrelated nested options and the host's original request.
  Map<String, Object?> applyRequestParameters(Map<String, Object?> body) {
    if (body['model'] != null && body['model'] != modelId) {
      throw const LlmReasoningConfigurationException('请求模型与配置不符。');
    }
    final params = buildReasoningParameters();
    final output = _copy(body) as _Body;
    output.removeWhere(
      (key, _) => const {
        'thinking',
        'reasoning_effort',
        'web_search_options',
      }.contains(key),
    );
    for (final name in ['reasoning', 'output_config']) {
      if (!output.containsKey(name)) continue;
      final old = output.remove(name);
      if (old is! _Body) {
        throw LlmReasoningConfigurationException('$name 必须是对象。');
      }
      old.remove('effort');
      if (params[name] case final _Body options) old.addAll(options);
      if (old.isNotEmpty) params[name] = old;
    }
    output.addAll(params);
    final search = buildWebSearchParameters();
    final tools = output.remove('tools') ?? [];
    if (tools is! List || tools.any((v) => v is! Map)) {
      throw const LlmWebSearchConfigurationException('tools 必须是对象数组。');
    }
    final kept = tools.cast<Map>().where((tool) => !_hosted(tool)).toList();
    final added = (search['tools'] as List? ?? []).cast<Map>();
    final choice = output['tool_choice'];
    final type = choice is Map ? choice['type'] : choice;
    if (type == 'none' && webSearchEnabled) {
      throw const LlmWebSearchConfigurationException('禁止使用工具时无法启用联网搜索。');
    }
    final local = kept.any(
      (t) => switch (t) {
        {'type': 'function', 'name': 'web_search'} ||
        {'type': 'function', 'function': {'name': 'web_search'}} ||
        {'input_schema': Map(), 'name': 'web_search'} => true,
        _ => false,
      },
    );
    if (choice is Map &&
        (_hosted(choice) ||
            type == 'tool' && choice['name'] == 'web_search' && !local)) {
      if (!webSearchEnabled) {
        output.remove('tool_choice');
      } else if (!added.any(
        (t) =>
            t['type'] == type || type == 'tool' && t['name'] == choice['name'],
      )) {
        throw const LlmWebSearchConfigurationException('指定搜索工具与接口不匹配。');
      }
    }
    kept.addAll(added);
    if (kept.isNotEmpty) {
      output['tools'] = kept;
    } else if (type == 'required' || type == 'any') {
      output.remove('tool_choice');
    }
    if (search.containsKey('web_search_options')) {
      output['web_search_options'] = search['web_search_options'];
    }
    return output;
  }
}

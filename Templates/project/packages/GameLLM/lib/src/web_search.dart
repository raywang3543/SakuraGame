import 'api_format.dart';
import 'configuration.dart';
import 'provider.dart';

class LlmWebSearchConfigurationException implements Exception {
  const LlmWebSearchConfigurationException(this.message);
  final String message;
  @override
  String toString() => message;
}

enum _Search {
  off,
  standard,
  anthropic,
  glmChina,
  glmInternational,
  mimo,
  dedicated,
}

const _chat = LlmApiFormat.openaiChatCompletions;
const _responses = LlmApiFormat.openaiResponses;
const _messages = LlmApiFormat.anthropicMessages;
const _glm = {
  'glm-5.3',
  'glm-5.2',
  'glm-5.1',
  'glm-5',
  'glm-4.7',
  'glm-4.6',
  'glm-4.5-air',
  'glm-4.5-airx',
  'glm-4.5-flash',
};
const _mini = {
  'minimax-m3.1-flash',
  'minimax-m3.1-flash-preview',
  'minimax-m3',
};

/// A row binds region, protocol and model. An unknown model never inherits
/// search support merely because its provider supports a different model.
final _routes = <(LlmProvider, LlmApiFormat), (_Search, Set<String>)>{
  (LlmProvider.deepseek, _messages): (
    _Search.anthropic,
    {'deepseek-flash', 'deepseek-v4-pro'},
  ),
  (LlmProvider.deepseek, _responses): (_Search.standard, {'deepseek-v4-pro'}),
  (LlmProvider.minimax, _responses): (_Search.standard, _mini),
  (LlmProvider.minimax, _messages): (_Search.anthropic, _mini),
  (LlmProvider.glm, _chat): (_Search.glmChina, _glm),
  (LlmProvider.glmInternational, _chat): (_Search.glmInternational, _glm),
  (LlmProvider.glm, _responses): (_Search.standard, _glm),
  (LlmProvider.mimo, _chat): (
    _Search.mimo,
    {
      'mimo-v2.6-flash',
      'mimo-v2.6-pro',
      'mimo-v2.6-pro-ultraspeed',
      'mimo-v2.5-pro',
      'mimo-v2.5',
    },
  ),
  (LlmProvider.openai, _chat): (_Search.dedicated, {'gpt-5-search-api'}),
  (LlmProvider.openai, _responses): (
    _Search.standard,
    {
      'gpt-6.1-sol',
      'gpt-6-astra',
      'gpt-6.1-terra',
      'gpt-6-luna',
      'gpt-5',
      'gpt-5-mini',
      'gpt-5.1',
      'gpt-5.2',
      'gpt-5.4',
      'gpt-4.1',
      'gpt-4.1-mini',
    },
  ),
  (LlmProvider.claude, _messages): (
    _Search.anthropic,
    {
      'claude-sonnet-5-5',
      'claude-opus-5-5',
      'claude-haiku-5-5',
      'claude-sonnet-4-6',
      'claude-opus-4-6',
      'claude-opus-4-7',
      'claude-haiku-4-5',
      'claude-haiku-4-5-20251001',
    },
  ),
  (LlmProvider.grok, _responses): (_Search.standard, {'grok-4.7', 'grok-4.6'}),
};

class LlmWebSearchCapabilities {
  const LlmWebSearchCapabilities._(this._kind, this.hint);
  final _Search _kind;
  final String hint;
  bool get supported => _kind != _Search.off;
  bool get alwaysEnabled => _kind == _Search.dedicated;

  factory LlmWebSearchCapabilities.forModel({
    required LlmProvider provider,
    required String modelId,
    required LlmApiFormat apiFormat,
    String? requestUrl,
  }) {
    var source = provider;
    if (source == LlmProvider.custom && requestUrl != null) {
      final address = requestUrl.replaceFirst(RegExp(r'/+$'), '');
      for (final candidate in LlmProvider.values) {
        if (candidate.requestUrlFor(apiFormat) == address) {
          source = candidate;
          break;
        }
      }
    }
    final p = source == LlmProvider.minimaxChina ? LlmProvider.minimax : source;
    final route = _routes[(p, apiFormat)];
    final kind =
        route != null && route.$2.contains(modelId.trim().toLowerCase())
        ? route.$1
        : _Search.off;
    final hint = switch (kind) {
      _Search.off when p.family == LlmProvider.kimi => 'Kimi 搜索需要由宿主单独调用。',
      _Search.off when p == LlmProvider.gemini => 'Gemini 搜索需要原生接口。',
      _Search.off => '此模型与接口组合未确认支持联网搜索。',
      _Search.mimo => '需在 MiMo 控制台开通搜索插件，按使用量计费。',
      _Search.dedicated => '此模型始终联网。如需关闭搜索，请切换模型。',
      _ when p == LlmProvider.minimax => '联网搜索处于 Beta 阶段，可能产生额外费用。',
      _ => '由模型按需联网搜索，可能产生额外费用。',
    };
    return LlmWebSearchCapabilities._(kind, hint);
  }
}

extension LlmWebSearchRequest on LlmConfiguration {
  Map<String, Object?> buildWebSearchParameters() {
    final settings = webSearchCapabilities;
    if (!webSearchEnabled) {
      if (settings.alwaysEnabled) {
        throw LlmWebSearchConfigurationException(settings.hint);
      }
      return {};
    }
    final kind = settings._kind;
    if (!settings.supported) {
      throw LlmWebSearchConfigurationException(settings.hint);
    }
    if (settings.alwaysEnabled) {
      return {'web_search_options': <String, Object?>{}};
    }
    if (modelId.trim().toLowerCase() == 'gpt-5' &&
        reasoningEffort.name == 'minimal') {
      throw const LlmWebSearchConfigurationException('GPT-5 搜索不支持 minimal 强度。');
    }
    final item = <String, Object?>{'type': 'web_search'};
    switch (kind) {
      case _Search.anthropic:
        item['type'] = 'web_search_20250305';
        item['name'] = 'web_search';
      case _Search.mimo:
        item['force_search'] = false;
      case _Search.glmChina || _Search.glmInternational:
        item['web_search'] = {
          'enable': true,
          'search_result': true,
          'search_engine': kind == _Search.glmChina
              ? 'search_pro'
              : 'search_pro_jina',
        };
      default:
        break;
    }
    return {
      'tools': [item],
    };
  }
}

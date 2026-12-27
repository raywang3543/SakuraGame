import 'api_format.dart';

/// Built-in suggestions are a snapshot, not a guarantee of account access.
/// All providers also accept a manually entered model ID.
enum LlmProvider {
  deepseek('DeepSeek', 'https://api.deepseek.com', [
    'deepseek-flash',
    'deepseek-v4-pro',
  ]),
  kimi('Kimi（国内）', 'https://api.moonshot.cn/v1', [
    'kimi-k3.1-pro',
    'kimi-k3.1-pro-highspeed',
    'kimi-k3',
  ]),
  kimiInternational('Kimi（国际）', 'https://api.moonshot.ai/v1', [
    'kimi-k3.1-pro',
    'kimi-k3.1-pro-highspeed',
    'kimi-k3',
  ]),
  glm('GLM（国内）', 'https://open.bigmodel.cn/api/paas/v4', [
    'glm-5.3',
    'glm-5.3-flash',
    'glm-5.2',
  ], canListModels: false),
  glmInternational('GLM（国际）', 'https://api.z.ai/api/paas/v4', [
    'glm-5.3',
    'glm-5.3-flash',
    'glm-5.2',
  ], canListModels: false),
  minimaxChina('MiniMax（国内）', 'https://api.minimax.cn/v1', [
    'MiniMax-M3.1-Flash',
    'MiniMax-M2.7',
  ], canListModels: false),
  minimax('MiniMax（国际）', 'https://api.minimax.io/v1', [
    'MiniMax-M3.1-Flash',
    'MiniMax-M2.7',
  ], canListModels: false),
  mimo('MiMo', 'https://api.xiaomimimo.com/v1', [
    'mimo-v2.6-flash',
    'mimo-v2.6-pro',
  ], canListModels: false),
  openai('OpenAI', 'https://api.openai.com/v1', [
    'gpt-6.1-sol',
    'gpt-6-astra',
    'gpt-6.1-terra',
    'gpt-6-luna',
  ]),
  claude('Claude', 'https://api.anthropic.com/v1', [
    'claude-sonnet-5-5',
    'claude-opus-5-5',
    'claude-haiku-5-5',
  ]),
  gemini('Gemini', 'https://generativelanguage.googleapis.com/v1beta/openai', [
    'gemini-3.8-flash',
    'gemini-3.1-pro-preview',
  ]),
  grok('Grok', 'https://api.x.ai/v1', ['grok-4.7', 'grok-4.6']),
  custom('自定义', '', [], canListModels: false);

  const LlmProvider(
    this.label,
    this._modelCatalogBaseUrl,
    this.modelIds, {
    this.canListModels = true,
  });

  final String label;

  final String _modelCatalogBaseUrl;
  final List<String> modelIds;
  final bool canListModels;

  /// Regional entries share model controls, never endpoint or key selection.
  /// Existing enum names retain their original region for stored v5 records.
  LlmProvider get family => switch (this) {
    kimiInternational => kimi,
    glmInternational => glm,
    minimaxChina => minimax,
    _ => this,
  };

  /// Official SDK prefix for this provider's default format.
  String get baseUrl => sdkBaseUrlFor(defaultApiFormat) ?? '';

  /// Model discovery has its own route, separate from inference and SDK roots.
  String? get modelsUrl =>
      canListModels ? '$_modelCatalogBaseUrl/models' : null;

  /// Explicitly verified public inference endpoints, checked 2026-11-02.
  /// Omitted combinations have no confirmed endpoint in this package.
  Map<LlmApiFormat, String> get requestUrls => switch (this) {
    deepseek => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.deepseek.com/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.deepseek.com/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.deepseek.com/anthropic/v1/messages',
    },
    kimi => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.moonshot.cn/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.moonshot.cn/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.moonshot.cn/anthropic/v1/messages',
    },
    kimiInternational => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.moonshot.ai/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.moonshot.ai/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.moonshot.ai/anthropic/v1/messages',
    },
    glm => const {
      LlmApiFormat.openaiChatCompletions:
          'https://open.bigmodel.cn/api/paas/v4/chat/completions',
      LlmApiFormat.openaiResponses: 'https://open.bigmodel.cn/api/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://open.bigmodel.cn/api/anthropic/v1/messages',
    },
    // The Z.AI general API documents Chat Completions. Coding Plan uses
    // dedicated routes; do not infer Responses/Messages paths from China.
    glmInternational => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.z.ai/api/paas/v4/chat/completions',
    },
    minimaxChina => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.minimax.cn/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.minimax.cn/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.minimax.cn/anthropic/v1/messages',
    },
    minimax => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.minimax.io/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.minimax.io/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.minimax.io/anthropic/v1/messages',
    },
    mimo => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.xiaomimimo.com/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.xiaomimimo.com/v1/responses',
      LlmApiFormat.anthropicMessages:
          'https://api.xiaomimimo.com/anthropic/v1/messages',
    },
    openai => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.openai.com/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.openai.com/v1/responses',
    },
    claude => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.anthropic.com/v1/chat/completions',
      LlmApiFormat.anthropicMessages: 'https://api.anthropic.com/v1/messages',
    },
    gemini => const {
      LlmApiFormat.openaiChatCompletions: 'https://generativelanguage.googleapis.com/v1beta/openai/chat/completions',
    },
    grok => const {
      LlmApiFormat.openaiChatCompletions:
          'https://api.x.ai/v1/chat/completions',
      LlmApiFormat.openaiResponses: 'https://api.x.ai/v1/responses',
    },
    custom => const {},
  };

  String? requestUrlFor(LlmApiFormat format) => requestUrls[format];

  String? sdkBaseUrlFor(LlmApiFormat format) {
    final url = requestUrlFor(format);
    return url?.substring(0, url.length - format.sdkRequestPath.length);
  }

  bool supportsApiFormat(LlmApiFormat format) =>
      this == custom || requestUrls.containsKey(format);

  /// New OpenAI profiles use Responses for the bundled GPT-6 tool models.
  /// Explicitly saved formats are retained by LlmConfiguration.
  LlmApiFormat get defaultApiFormat => switch (this) {
    LlmProvider.claude => LlmApiFormat.anthropicMessages,
    LlmProvider.openai => LlmApiFormat.openaiResponses,
    _ => LlmApiFormat.openaiChatCompletions,
  };
}

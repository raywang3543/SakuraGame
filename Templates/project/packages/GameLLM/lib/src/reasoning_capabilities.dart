import 'api_format.dart';
import 'provider.dart';
import 'reasoning_effort.dart';
import 'thinking_mode.dart';

class LlmReasoningConfigurationException implements Exception {
  const LlmReasoningConfigurationException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Exact official hosts are recognized even when entered as custom endpoints.
/// Model names alone never identify an arbitrary proxy's protocol semantics.
LlmProvider resolveReasoningProvider(LlmProvider provider, String? requestUrl) {
  if (provider != LlmProvider.custom) return provider.family;
  return switch (Uri.tryParse(requestUrl ?? '')?.host.toLowerCase()) {
    'api.deepseek.com' => LlmProvider.deepseek,
    'api.moonshot.cn' || 'api.moonshot.ai' => LlmProvider.kimi,
    'open.bigmodel.cn' || 'api.z.ai' => LlmProvider.glm,
    'api.minimax.cn' ||
    'api.minimaxi.com' ||
    'api.minimax.io' => LlmProvider.minimax,
    'api.xiaomimimo.com' => LlmProvider.mimo,
    'api.openai.com' => LlmProvider.openai,
    'api.anthropic.com' => LlmProvider.claude,
    'generativelanguage.googleapis.com' => LlmProvider.gemini,
    'api.x.ai' => LlmProvider.grok,
    _ => LlmProvider.custom,
  };
}

class LlmReasoningSelection {
  const LlmReasoningSelection(this.effort, this.thinkingMode);
  final LlmThinkingMode thinkingMode;
  final LlmReasoningEffort effort;

  factory LlmReasoningSelection.resolve({
    required LlmProvider provider,
    required String modelId,
    required LlmReasoningEffort effort,
    required LlmThinkingMode thinkingMode,
    String? requestUrl,
  }) {
    final family = resolveReasoningProvider(provider, requestUrl);
    final model = modelId.trim().toLowerCase();
    const glm = {
      LlmReasoningEffort.low: LlmReasoningEffort.high,
      LlmReasoningEffort.medium: LlmReasoningEffort.high,
      LlmReasoningEffort.xhigh: LlmReasoningEffort.max,
    };
    const deep = {
      LlmReasoningEffort.minimal: LlmReasoningEffort.low,
      LlmReasoningEffort.medium: LlmReasoningEffort.high,
      LlmReasoningEffort.xhigh: LlmReasoningEffort.high,
    };
    if (family == LlmProvider.glm && model == 'glm-5.2') {
      if (effort == LlmReasoningEffort.minimal) {
        if (thinkingMode == LlmThinkingMode.enabled ||
            thinkingMode == LlmThinkingMode.betweenTools) {
          throw const LlmReasoningConfigurationException(
            'minimal 会关闭此模型的思考模式。',
          );
        }
        return const LlmReasoningSelection(
          LlmReasoningEffort.auto,
          LlmThinkingMode.disabled,
        );
      }
      return LlmReasoningSelection(glm[effort] ?? effort, thinkingMode);
    }
    if (family == LlmProvider.deepseek &&
        const {'deepseek-flash', 'deepseek-v4-pro'}.contains(model)) {
      return LlmReasoningSelection(deep[effort] ?? effort, thinkingMode);
    }
    return LlmReasoningSelection(effort, thinkingMode);
  }
}

class LlmReasoningCapabilities {
  const LlmReasoningCapabilities({
    required this.efforts,
    required this.thinkingModes,
    required this.hint,
  });
  final String hint;
  final List<LlmThinkingMode> thinkingModes;
  final List<LlmReasoningEffort> efforts;

  void validate(LlmReasoningSelection selection) {
    if (thinkingModes.contains(selection.thinkingMode) &&
        efforts.contains(selection.effort)) {
      return;
    }
    throw LlmReasoningConfigurationException('思考模式或强度不可用。$hint');
  }

  factory LlmReasoningCapabilities.forModel({
    required LlmProvider provider,
    required String modelId,
    required LlmApiFormat apiFormat,
    String? requestUrl,
    LlmThinkingMode thinkingMode = LlmThinkingMode.auto,
  }) {
    const automatic = [LlmReasoningEffort.auto];
    const fallback = '此组合使用服务端默认思考参数。';
    LlmReasoningCapabilities fixed(String hint) => LlmReasoningCapabilities(
      efforts: automatic,
      thinkingModes: const [LlmThinkingMode.auto],
      hint: hint,
    );
    final p = resolveReasoningProvider(provider, requestUrl);
    final m = modelId.toLowerCase().trim();
    final chat = apiFormat == LlmApiFormat.openaiChatCompletions;
    if (!provider.supportsApiFormat(apiFormat) ||
        !p.supportsApiFormat(apiFormat)) {
      return fixed(fallback);
    }
    if (chat && p == LlmProvider.claude) {
      return fixed('请使用 Messages 调节 Claude 思考参数。');
    }
    if (p == LlmProvider.glm && apiFormat == LlmApiFormat.anthropicMessages) {
      return fixed('请使用 Chat 或 Responses 调节 GLM 思考参数。');
    }
    if (!chat &&
        p == LlmProvider.kimi &&
        const {'kimi-k2.6', 'kimi-k2.7-code'}.contains(m)) {
      return fixed('Kimi K2 仅可在 Chat 模式调节。');
    }
    final (available, modes) = _modelControls(p, m);
    final off = thinkingMode == LlmThinkingMode.disabled;
    final haiku = p == LlmProvider.claude && m == 'claude-haiku-5-5';
    final sonnet = p == LlmProvider.claude && m == 'claude-sonnet-5-5';
    final reduced =
        haiku && off || sonnet && thinkingMode == LlmThinkingMode.betweenTools;
    final levels = reduced
        ? const [
            ...automatic,
            LlmReasoningEffort.low,
            LlmReasoningEffort.medium,
            LlmReasoningEffort.high,
          ]
        : off
        ? automatic
        : available;
    final hint = switch (p) {
      LlmProvider.custom => '自定义服务使用标准字段，请确认模型支持所选强度。',
      LlmProvider.glm when !off && m == 'glm-5.2' =>
        'minimal 关闭思考，low 和 medium 使用 high，xhigh 使用 max。',
      LlmProvider.deepseek when levels.length > 1 =>
        'minimal 使用 low，medium 和 xhigh 使用 high。',
      _ when haiku => '关闭思考后支持 low、medium 和 high，默认 medium。',
      _ when sonnet => 'between_tools 关闭回答前的思考，支持 low、medium 和 high。',
      _ when modes.length == 1 => fallback,
      _ when !modes.contains(LlmThinkingMode.disabled) => '此模型无法关闭思考。',
      _ => '选择 auto 可沿用服务端默认值。',
    };
    return LlmReasoningCapabilities(
      efforts: List.unmodifiable(levels),
      thinkingModes: List.unmodifiable(modes),
      hint: hint,
    );
  }
}

/// Model capabilities are defined once, with separate levels and switches.
(List<LlmReasoningEffort>, List<LlmThinkingMode>) _modelControls(
  LlmProvider p,
  String m,
) {
  const defaults = [LlmReasoningEffort.auto];
  const three = [
    ...defaults,
    LlmReasoningEffort.low,
    LlmReasoningEffort.medium,
    LlmReasoningEffort.high,
  ];
  const five = [...three, LlmReasoningEffort.xhigh, LlmReasoningEffort.max];
  const aliases = [
    ...defaults,
    LlmReasoningEffort.minimal,
    LlmReasoningEffort.low,
    LlmReasoningEffort.medium,
    LlmReasoningEffort.high,
    LlmReasoningEffort.xhigh,
    LlmReasoningEffort.max,
  ];
  const lowHighMax = [
    ...defaults,
    LlmReasoningEffort.low,
    LlmReasoningEffort.high,
    LlmReasoningEffort.max,
  ];
  const automatic = [LlmThinkingMode.auto];
  const alwaysOn = [...automatic, LlmThinkingMode.enabled];
  const toggle = [...alwaysOn, LlmThinkingMode.disabled];
  return switch (p) {
    LlmProvider.deepseek
        when {'deepseek-flash', 'deepseek-v4-pro'}.contains(m) =>
      (aliases, toggle),
    LlmProvider.kimi when m.startsWith('kimi-k3') => (lowHighMax, alwaysOn),
    LlmProvider.kimi when m == 'kimi-k2.6' => (defaults, toggle),
    LlmProvider.kimi when m == 'kimi-k2.7-code' => (defaults, alwaysOn),
    LlmProvider.glm when m.startsWith('glm-5.3') => (lowHighMax, alwaysOn),
    LlmProvider.glm when m == 'glm-5.2' => (aliases, toggle),
    LlmProvider.minimax when m == 'minimax-m3.1-flash' => (five, alwaysOn),
    LlmProvider.minimax when m == 'minimax-m3' => (defaults, toggle),
    LlmProvider.minimax when m.startsWith('minimax-m2') => (defaults, alwaysOn),
    LlmProvider.mimo when m.startsWith('mimo-v2.6') => (defaults, toggle),
    LlmProvider.openai
        when {'gpt-6-luna', 'gpt-6-sol', 'gpt-6.1-terra'}.contains(m) =>
      (five, toggle),
    LlmProvider.openai when {'gpt-6.1-sol', 'gpt-6-astra'}.contains(m) => (
      five,
      alwaysOn,
    ),
    LlmProvider.claude when m == 'claude-sonnet-5-5' => (
      five,
      [...alwaysOn, LlmThinkingMode.betweenTools],
    ),
    LlmProvider.claude when m == 'claude-haiku-5-5' => (five, toggle),
    LlmProvider.claude when m == 'claude-opus-5-5' => (five, alwaysOn),
    LlmProvider.gemini
        when {'gemini-3.8-flash', 'gemini-3.1-pro-preview'}.contains(m) =>
      (three, alwaysOn),
    LlmProvider.grok when {'grok-4.7', 'grok-4.6'}.contains(m) => (
      [...three, LlmReasoningEffort.xhigh],
      alwaysOn,
    ),
    LlmProvider.custom => (
      LlmReasoningEffort.values,
      [LlmThinkingMode.auto, LlmThinkingMode.disabled],
    ),
    _ => (defaults, automatic),
  };
}

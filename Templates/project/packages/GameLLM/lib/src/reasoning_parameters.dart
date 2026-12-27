import 'api_format.dart';
import 'configuration.dart';
import 'provider.dart';
import 'reasoning_capabilities.dart';
import 'reasoning_effort.dart';
import 'thinking_mode.dart';

extension LlmReasoningRequest on LlmConfiguration {
  Map<String, Object?> buildReasoningParameters() {
    final family = resolveReasoningProvider(
      provider,
      hasSupportedEndpoint ? requestUrl : null,
    );
    if (!hasSupportedEndpoint || !family.supportsApiFormat(apiFormat)) {
      throw const LlmReasoningConfigurationException('此服务商不支持所选接口。');
    }
    final selection = reasoningSelection;
    reasoningCapabilities.validate(selection);
    final mode = selection.thinkingMode;
    final level = selection.effort;
    final model = modelId.trim().toLowerCase();
    final responses = apiFormat == LlmApiFormat.openaiResponses;
    final messages = apiFormat == LlmApiFormat.anthropicMessages;

    Map<String, Object?> controls({String? thinking, String? strength}) {
      final value = strength ?? level.name;
      return {
        if (thinking != null) 'thinking': {'type': thinking},
        if (value != 'auto')
          if (responses || messages)
            (responses ? 'reasoning' : 'output_config'): {'effort': value}
          else
            'reasoning_effort': value,
      };
    }

    switch (mode) {
      case LlmThinkingMode.auto when level == LlmReasoningEffort.auto:
        return {};
      case LlmThinkingMode.betweenTools:
        return controls(thinking: 'between_tools');
      case LlmThinkingMode.disabled:
        if (family == LlmProvider.claude) return controls(thinking: 'disabled');
        if (responses) return controls(strength: 'none');
        const toggles = {
          LlmProvider.deepseek,
          LlmProvider.glm,
          LlmProvider.minimax,
          LlmProvider.kimi,
          LlmProvider.mimo,
        };
        return messages || toggles.contains(family)
            ? controls(thinking: 'disabled')
            : controls(strength: 'none');
      default:
        break;
    }
    switch (family) {
      case LlmProvider.deepseek || LlmProvider.glm:
        if (!responses) return controls(thinking: 'enabled');
        if (level != LlmReasoningEffort.auto) return controls();
        return controls(strength: family == LlmProvider.glm ? 'max' : 'high');
      case LlmProvider.claude:
        return controls(
          thinking: mode == LlmThinkingMode.enabled ? 'adaptive' : null,
        );
      case LlmProvider.kimi
          when model == 'kimi-k2.6' || model == 'kimi-k2.7-code':
        return controls(thinking: 'enabled');
      case LlmProvider.mimo:
      case LlmProvider.minimax when model == 'minimax-m3':
        if (responses) return controls(strength: 'high');
        return controls(
          thinking: family == LlmProvider.mimo ? 'enabled' : 'adaptive',
        );
      case LlmProvider.openai
          when level == LlmReasoningEffort.auto &&
              const {
                'gpt-6-luna',
                'gpt-6-sol',
                'gpt-6.1-terra',
              }.contains(model):
        return controls(strength: 'medium');
      default:
        return controls();
    }
  }
}

import '../configuration.dart';
import '../api_format.dart';
import '../provider.dart';
import '../reasoning_capabilities.dart';
import '../reasoning_effort.dart';
import '../thinking_mode.dart';
import '../web_search.dart';

/// One draft per provider. Closing the dialog discards all drafts.
final class ProfileDraft {
  ProfileDraft(this.provider, [LlmConfiguration? saved])
    : key = saved?.apiKey ?? '',
      address = provider == LlmProvider.custom
          ? saved?.requestUrl ?? ''
          : provider.baseUrl,
      model = saved?.modelId ?? provider.modelIds.firstOrNull ?? '',
      format = saved?.apiFormat ?? provider.defaultApiFormat,
      mode = saved?.thinkingMode ?? LlmThinkingMode.auto,
      effort = saved?.reasoningEffort ?? LlmReasoningEffort.auto,
      search = saved?.webSearchCapabilities.supported == true
          ? saved?.webSearchEnabled
          : null,
      models = provider.modelIds;

  final LlmProvider provider;
  String key, address, model;
  LlmApiFormat format;
  LlmThinkingMode mode;
  LlmReasoningEffort effort;
  bool? search;
  List<String> models;

  LlmReasoningCapabilities get controls => LlmReasoningCapabilities.forModel(
    provider: provider,
    modelId: model,
    apiFormat: format,
    thinkingMode: mode,
    requestUrl: address,
  );

  LlmWebSearchCapabilities get web => _config(null).webSearchCapabilities;
  bool get enabled {
    final cap = web;
    return cap.supported && (cap.alwaysEnabled || (search ?? true));
  }

  void normalize() {
    if (!controls.thinkingModes.contains(mode)) mode = LlmThinkingMode.auto;
    if (!controls.efforts.contains(effort)) effort = LlmReasoningEffort.auto;
  }

  void selectLevel(LlmReasoningEffort level) {
    final normalized = LlmReasoningSelection.resolve(
      provider: provider,
      modelId: model,
      requestUrl: address,
      effort: level,
      thinkingMode: LlmThinkingMode.auto,
    );
    effort = level;
    if (normalized.thinkingMode == LlmThinkingMode.disabled) {
      mode = LlmThinkingMode.disabled;
      effort = LlmReasoningEffort.auto;
    }
  }

  LlmConfiguration _config(bool? enabled) => LlmConfiguration(
    provider: provider,
    modelId: model.trim(),
    apiFormat: format,
    apiKey: key.trim(),
    baseUrl: address.trim(),
    reasoningEffort: effort,
    thinkingMode: mode,
    webSearchEnabled: enabled,
  );

  LlmConfiguration snapshot() => _config(enabled);
}

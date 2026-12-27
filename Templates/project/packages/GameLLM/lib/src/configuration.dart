import 'dart:convert';

import 'provider.dart';
import 'api_format.dart';
import 'reasoning_capabilities.dart';
import 'reasoning_effort.dart';
import 'thinking_mode.dart';
import 'web_search.dart';

/// Snapshot used for both serialization and request construction.
final class LlmConfiguration {
  const LlmConfiguration({
    required this.provider,
    required String baseUrl,
    required this.apiKey,
    required this.modelId,
    this._apiFormat,
    this._webSearchEnabled,
    this.thinkingMode = LlmThinkingMode.auto,
    this.reasoningEffort = LlmReasoningEffort.auto,
  }) : _address = baseUrl;

  final String modelId, apiKey, _address;
  final LlmProvider provider;
  final LlmApiFormat? _apiFormat;
  final bool? _webSearchEnabled;
  final LlmThinkingMode thinkingMode;
  final LlmReasoningEffort reasoningEffort;
  LlmApiFormat get apiFormat => _apiFormat ?? provider.defaultApiFormat;
  bool get hasSupportedEndpoint => provider.supportsApiFormat(apiFormat);

  static bool isValidBaseUrl(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.userInfo.isNotEmpty ||
        RegExp(r'\s').hasMatch(value)) {
      return false;
    }
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            const {'127.0.0.1', 'localhost', '::1'}.contains(uri.host));
  }

  String get requestUrl {
    if (provider != LlmProvider.custom) {
      return provider.requestUrlFor(apiFormat) ??
          (throw UnsupportedError(
            'No endpoint for ${provider.label} / ${apiFormat.label}',
          ));
    }
    var root = _address.trim().replaceFirst(RegExp(r'/+$'), '');
    root = root.replaceFirst(
      RegExp(r'/(chat/completions|responses|messages)$'),
      '',
    );
    if (apiFormat == LlmApiFormat.anthropicMessages &&
        RegExp(r'/v\d+[a-z0-9]*$').hasMatch(root)) {
      return '$root/messages';
    }
    return '$root${apiFormat.sdkRequestPath}';
  }

  String get baseUrl {
    final url = requestUrl;
    if (url.endsWith(apiFormat.sdkRequestPath)) {
      return url.substring(0, url.length - apiFormat.sdkRequestPath.length);
    }
    return url.substring(0, url.lastIndexOf('/'));
  }

  LlmReasoningSelection get reasoningSelection => LlmReasoningSelection.resolve(
    provider: provider,
    modelId: modelId,
    requestUrl: _address,
    effort: reasoningEffort,
    thinkingMode: thinkingMode,
  );
  LlmReasoningCapabilities get reasoningCapabilities =>
      LlmReasoningCapabilities.forModel(
        provider: provider,
        modelId: modelId,
        apiFormat: apiFormat,
        requestUrl: _address,
        thinkingMode: reasoningSelection.thinkingMode,
      );
  LlmWebSearchCapabilities get webSearchCapabilities =>
      LlmWebSearchCapabilities.forModel(
        provider: provider,
        modelId: modelId,
        apiFormat: apiFormat,
        requestUrl: hasSupportedEndpoint ? requestUrl : null,
      );
  bool get webSearchEnabled =>
      _webSearchEnabled ?? webSearchCapabilities.supported;

  /// The storage adapter handles encryption after JSON encoding.
  String encodeForSecureStorage() {
    final LlmReasoningSelection controls;
    try {
      controls = reasoningSelection;
      reasoningCapabilities.validate(controls);
    } on LlmReasoningConfigurationException catch (e) {
      throw ArgumentError(e.message);
    }
    buildWebSearchParameters();
    return jsonEncode({
      'version': 5,
      'provider': provider.name,
      'modelId': modelId,
      'apiKey': apiKey,
      'apiFormat': apiFormat.name,
      'baseUrl': baseUrl,
      'requestUrl': requestUrl,
      'thinkingMode': controls.thinkingMode.name,
      'reasoningEffort': controls.effort.name,
      'webSearchEnabled': webSearchEnabled,
    });
  }

  factory LlmConfiguration.decodeFromSecureStorage(String value) {
    try {
      final data = jsonDecode(value) as Map<String, dynamic>;
      String field(String key) {
        final s = data[key] as String;
        if (s.trim().isEmpty) throw const FormatException();
        return s;
      }

      if (data['version'] == 5 && isValidBaseUrl(field('baseUrl'))) {
        return LlmConfiguration(
          provider: LlmProvider.values.byName(field('provider')),
          apiFormat: LlmApiFormat.values.byName(field('apiFormat')),
          baseUrl: field('baseUrl'),
          apiKey: field('apiKey'),
          modelId: field('modelId'),
          thinkingMode: LlmThinkingMode.values.byName(field('thinkingMode')),
          reasoningEffort: LlmReasoningEffort.values.byName(
            field('reasoningEffort'),
          ),
          webSearchEnabled: data.containsKey('webSearchEnabled')
              ? data['webSearchEnabled'] as bool
              : null,
        );
      }
    } catch (_) {
      // Do not surface raw JSON, enum values or credentials.
    }
    throw const FormatException('Invalid GameLLM profile.');
  }

  @override
  String toString() =>
      'LlmConfiguration(${provider.name}, $modelId, ${apiFormat.name}, [REDACTED])';
}

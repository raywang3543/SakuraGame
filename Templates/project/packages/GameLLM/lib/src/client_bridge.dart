import 'package:http/http.dart' as http;

import 'api_format.dart';
import 'client/client.dart';
import 'client/models.dart';
import 'configuration.dart';
import 'provider.dart';
import 'request_parameters.dart';
import 'thinking_mode.dart';

extension LlmClientConfiguration on LlmConfiguration {
  LlmProtocol get protocol => switch (apiFormat) {
    LlmApiFormat.anthropicMessages => LlmProtocol.anthropicMessages,
    LlmApiFormat.openaiResponses => LlmProtocol.responses,
    LlmApiFormat.openaiChatCompletions => LlmProtocol.chatCompletions,
  };

  LlmToolCapabilities get toolCapabilities {
    if (!provider.modelIds.contains(modelId) || !hasSupportedEndpoint) {
      return const LlmToolCapabilities();
    }
    const yes = LlmSupport.supported,
        no = LlmSupport.unsupported,
        unknown = LlmSupport.unknown;
    final chat = protocol == LlmProtocol.chatCompletions;
    final messages = protocol == LlmProtocol.anthropicMessages;
    final open = provider == LlmProvider.openai;
    final claude = provider == LlmProvider.claude && messages;
    if (open && chat && modelId.startsWith('gpt-6')) {
      return const LlmToolCapabilities(tools: no);
    }
    final strict = open || claude || provider == LlmProvider.mimo && !messages;
    final parallel = open || claude || provider == LlmProvider.grok;
    final forced =
        parallel && (!claude || thinkingMode == LlmThinkingMode.disabled);
    return LlmToolCapabilities(
      tools: yes,
      strict: strict
          ? yes
          : provider == LlmProvider.deepseek && chat
          ? no
          : unknown,
      forcedChoice: forced ? yes : unknown,
      parallelControl: parallel ? yes : unknown,
    );
  }

  LlmConnection toLlmConnection({LlmToolCapabilities? capabilities}) {
    final open = provider == LlmProvider.openai;
    return LlmConnection(
      protocol: protocol,
      endpoint: Uri.parse(requestUrl),
      model: modelId,
      apiKey: apiKey,
      transformRequest: applyRequestParameters,
      capabilities: capabilities ?? toolCapabilities,
      useMaxCompletionTokens: open,
      includeEncryptedReasoning: open && protocol == LlmProtocol.responses,
    );
  }

  LlmClient createClient({
    http.Client? httpClient,
    Duration timeout = const Duration(seconds: 90),
    LlmToolCapabilities? capabilities,
  }) {
    final connection = toLlmConnection(capabilities: capabilities);
    return LlmClient(
      httpClient: httpClient,
      timeout: timeout,
      connection: connection,
    );
  }
}

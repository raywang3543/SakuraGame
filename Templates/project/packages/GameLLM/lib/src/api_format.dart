/// Request/response protocol selected by the user. The host application is
/// responsible for sending requests in this format to a compatible endpoint.
enum LlmApiFormat {
  openaiChatCompletions('OpenAI Chat Completions'),
  openaiResponses('OpenAI Responses'),
  anthropicMessages('Anthropic Messages');

  const LlmApiFormat(this.label);

  final String label;

  /// Path automatically appended by the corresponding official SDK.
  String get sdkRequestPath => switch (this) {
    openaiChatCompletions => '/chat/completions',
    openaiResponses => '/responses',
    anthropicMessages => '/v1/messages',
  };
}

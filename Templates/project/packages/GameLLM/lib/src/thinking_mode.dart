/// Thinking mode is independent of reasoning depth.
enum LlmThinkingMode {
  auto,
  enabled,
  disabled,
  betweenTools;

  String get label => this == betweenTools ? 'between_tools' : name;
}

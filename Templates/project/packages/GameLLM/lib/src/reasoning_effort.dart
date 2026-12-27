/// A saved preference, not a protocol-independent request parameter.
/// Use configuration.applyRequestParameters(body) for protocol mapping.
/// Thinking switches are represented only by LlmThinkingMode.
enum LlmReasoningEffort {
  auto,
  minimal,
  low,
  medium,
  high,
  xhigh,
  max;

  /// Keep option names consistent with the English API terminology.
  /// [auto] is the plugin's preference for leaving model defaults unchanged.
  String get label => name;
}

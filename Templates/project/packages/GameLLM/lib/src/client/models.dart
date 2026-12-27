import 'dart:async';
import 'dart:convert';

import 'schema.dart';

typedef JsonObject = Map<String, Object?>;

enum LlmProtocol { chatCompletions, responses, anthropicMessages }

enum LlmRole { user, assistant }

enum LlmStopReason { completed, toolCalls, refused, incomplete }

enum LlmStrictMode { disabled, preferred, required }

enum LlmSupport { supported, unsupported, unknown }

enum LlmToolChoiceMode { auto, none, required, named }

class LlmClientException implements Exception {
  const LlmClientException(this.code, this.message, {this.statusCode});
  final int? statusCode;
  final String code, message;
  @override
  String toString() => 'LlmClientException($code) $message';
}

Object? freezeJson(Object? value) => switch (value) {
  null || bool() || String() => value,
  num() when value.isFinite => value,
  List() => List<Object?>.unmodifiable(value.map(freezeJson)),
  Map() when value.keys.every((k) => k is String) =>
    Map<String, Object?>.unmodifiable(
      value.map((k, v) => MapEntry(k as String, freezeJson(v))),
    ),
  _ => throw ArgumentError(
    'Expected JSON with finite numbers and string keys.',
  ),
};

class LlmMessage {
  const LlmMessage(this.role, this.text);
  const LlmMessage.user(String text) : this(LlmRole.user, text);
  const LlmMessage.assistant(String text) : this(LlmRole.assistant, text);
  final String text;
  final LlmRole role;
}

class LlmToolCapabilities {
  const LlmToolCapabilities({
    this.tools = LlmSupport.unknown,
    this.strict = LlmSupport.unknown,
    this.forcedChoice = LlmSupport.unknown,
    this.parallelControl = LlmSupport.unknown,
  });
  final LlmSupport tools, strict, forcedChoice, parallelControl;
}

class LlmToolChoice {
  const LlmToolChoice._(this.mode, [this.name]);
  const LlmToolChoice.auto() : this._(LlmToolChoiceMode.auto);
  const LlmToolChoice.none() : this._(LlmToolChoiceMode.none);
  const LlmToolChoice.required() : this._(LlmToolChoiceMode.required);
  const LlmToolChoice.named(String name)
    : this._(LlmToolChoiceMode.named, name);
  final String? name;
  final LlmToolChoiceMode mode;
  bool get forced =>
      mode == LlmToolChoiceMode.required || mode == LlmToolChoiceMode.named;
}

class LlmToolDefinition {
  LlmToolDefinition({
    required this.name,
    required this.description,
    required JsonObject parameters,
  }) : schema = ToolArgumentSchema(parameters) {
    if (description.trim().isEmpty ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,64}$').hasMatch(name)) {
      throw ArgumentError('Invalid tool name or empty description.');
    }
  }
  final ToolArgumentSchema schema;
  final String name, description;
  JsonObject get parameters => schema.json;
}

class LlmRequest {
  LlmRequest({
    required List<LlmMessage> messages,
    this.maxOutputTokens = 16384,
    this.instructions = '',
    this.strictMode = LlmStrictMode.preferred,
    List<LlmToolDefinition> tools = const [],
    this.allowParallelCalls = false,
    this.toolChoice = const LlmToolChoice.auto(),
  }) : tools = List.unmodifiable(tools),
       messages = List.unmodifiable(messages) {
    if (messages.isEmpty || maxOutputTokens < 1) {
      throw ArgumentError('Missing input or invalid output limit.');
    }
    final names = {for (final item in tools) item.name};
    if (names.length != tools.length) {
      throw ArgumentError('Duplicate tool name.');
    }
    if ((toolChoice.forced && names.isEmpty) ||
        (toolChoice.name != null && !names.contains(toolChoice.name))) {
      throw ArgumentError('Requested tool unavailable.');
    }
  }
  final List<LlmMessage> messages;
  final int maxOutputTokens;
  final String instructions;
  final LlmStrictMode strictMode;
  final List<LlmToolDefinition> tools;
  final bool allowParallelCalls;
  final LlmToolChoice toolChoice;

  LlmRequest withChoice(LlmToolChoice choice) => LlmRequest(
    messages: messages,
    instructions: instructions,
    tools: tools,
    toolChoice: choice,
    strictMode: strictMode,
    allowParallelCalls: allowParallelCalls,
    maxOutputTokens: maxOutputTokens,
  );
}

class LlmUsage {
  LlmUsage(JsonObject data) : raw = freezeJson(data) as JsonObject;
  final JsonObject raw;
  int? _count(String primary, String fallback) {
    final value = raw[primary] ?? raw[fallback];
    return value is int ? value : null;
  }

  int? get inputTokens => _count('input_tokens', 'prompt_tokens');
  int? get outputTokens => _count('output_tokens', 'completion_tokens');
}

class LlmToolCall {
  LlmToolCall({
    required this.id,
    required this.name,
    required JsonObject arguments,
  }) : arguments = freezeJson(arguments) as JsonObject;
  LlmToolCall.invalid({required this.id, required this.name})
    : arguments = null;
  final String name, id;
  final JsonObject? arguments;
  String? get argumentError =>
      arguments == null ? 'Expected an object for tool arguments.' : null;
}

class LlmToolResult {
  LlmToolResult({
    required this.callId,
    required Object? content,
    this.isError = false,
  }) : content = freezeJson(content);
  final String callId;
  final bool isError;
  final Object? content;
  String get encodedContent => switch (content) {
    String s => s,
    _ => jsonEncode(content),
  };
}

class LlmCancellationToken {
  final _done = Completer<void>();
  final _pending = <Object, void Function()>{};
  bool get isCancelled => _done.isCompleted;
  Future<void> get whenCancelled => _done.future;
  void check() {
    if (isCancelled) throw const LlmClientException('cancelled', 'Cancelled.');
  }

  void Function() onCancel(void Function() callback) {
    final handle = Object();
    if (isCancelled) {
      callback();
    } else {
      _pending[handle] = callback;
    }
    return () {
      _pending.remove(handle);
    };
  }

  void cancel() {
    if (isCancelled) return;
    _done.complete();
    final actions = _pending.values.toList();
    _pending.clear();
    for (final action in actions) {
      action();
    }
  }
}

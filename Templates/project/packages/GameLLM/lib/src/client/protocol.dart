import 'dart:convert';

import 'models.dart';

/// Only this adapter translates a turn into provider-specific JSON.
extension ProtocolCodec on LlmProtocol {
  bool get _chat => this == LlmProtocol.chatCompletions;
  bool get _responses => this == LlmProtocol.responses;
  bool get _messages => this == LlmProtocol.anthropicMessages;

  List<JsonObject> begin(LlmRequest input) => [
    if (_chat && input.instructions.isNotEmpty)
      {'role': 'system', 'content': input.instructions},
    for (final m in input.messages) {'role': m.role.name, 'content': m.text},
  ];

  List<JsonObject> feedback(List<LlmToolResult> results) {
    if (_messages) {
      return [
        {
          'role': 'user',
          'content': [
            for (final r in results)
              {
                'type': 'tool_result',
                'tool_use_id': r.callId,
                'content': r.encodedContent,
                'is_error': r.isError,
              },
          ],
        },
      ];
    }
    return results.map((r) {
      final output = r.isError
          ? jsonEncode({'is_error': true, 'content': r.content})
          : r.encodedContent;
      return _chat
          ? <String, Object?>{
              'role': 'tool',
              'tool_call_id': r.callId,
              'content': output,
            }
          : <String, Object?>{
              'type': 'function_call_output',
              'call_id': r.callId,
              'output': output,
            };
    }).toList();
  }

  JsonObject _declare(LlmToolDefinition t, bool? strict) {
    final spec = <String, Object?>{
      'name': t.name,
      'description': t.description,
      _messages ? 'input_schema' : 'parameters': t.parameters,
      'strict': ?strict,
    };
    if (_messages) return spec;
    return {'type': 'function', if (_chat) 'function': spec else ...spec};
  }

  Object _selector(LlmToolChoice choice, bool? parallel) {
    final name = choice.name;
    final mode = choice.mode;
    if (_messages) {
      return {
        'type': name != null
            ? 'tool'
            : choice.forced
            ? 'any'
            : mode.name,
        'name': ?name,
        if (parallel != null && mode != LlmToolChoiceMode.none)
          'disable_parallel_tool_use': !parallel,
      };
    }
    if (name == null) return mode.name;
    return {
      'type': 'function',
      if (_chat) 'function': {'name': name} else 'name': name,
    };
  }

  JsonObject encode(
    LlmRequest request,
    List<JsonObject> transcript, {
    required String model,
    required bool? strict,
    required bool? parallel,
    required bool encrypted,
    required bool completionLimit,
  }) {
    final hasTools = request.tools.isNotEmpty;
    final limit = _responses
        ? 'max_output_tokens'
        : _chat && completionLimit
        ? 'max_completion_tokens'
        : 'max_tokens';
    return {
      'model': model,
      'stream': false,
      limit: request.maxOutputTokens,
      _responses ? 'input' : 'messages': transcript,
      if (_messages && request.instructions.isNotEmpty)
        'system': request.instructions,
      if (_responses) ...{
        'instructions': request.instructions,
        'store': false,
        if (encrypted) 'include': ['reasoning.encrypted_content'],
      },
      if (hasTools)
        'tools': [for (final tool in request.tools) _declare(tool, strict)],
      if (hasTools || request.toolChoice.mode == LlmToolChoiceMode.none)
        'tool_choice': _selector(
          request.toolChoice,
          hasTools ? parallel : null,
        ),
      if (hasTools && !_messages && parallel != null)
        'parallel_tool_calls': parallel,
    };
  }

  ModelTurn decode(JsonObject data) {
    final turn = ModelTurn(
      LlmUsage(data['usage'] is JsonObject ? data['usage'] as JsonObject : {}),
    );
    switch (this) {
      case LlmProtocol.chatCompletions:
        final choices = _items(data['choices']);
        if (choices.isEmpty) _bad();
        final message = choices.first['message'];
        if (message is! JsonObject) _bad();
        final end = choices.first['finish_reason'];
        turn.history.add({...message, 'role': 'assistant'});
        turn.refused = message['refusal'] != null;
        turn.content(message['content'], 'text');
        for (final item in _items(message['tool_calls'] ?? [])) {
          if (item case {'type': 'function', 'function': final JsonObject fn}) {
            turn.addCall(
              item['id'],
              fn['name'],
              fn['arguments'],
              encoded: true,
            );
          } else {
            _bad();
          }
        }
        if (end == 'tool_calls' && turn.calls.isEmpty) _bad();
        turn.finished = end == 'stop' || end == 'tool_calls';
      case LlmProtocol.responses:
        turn.history.addAll(_items(data['output']));
        for (final item in turn.history) {
          switch (item['type']) {
            case 'message':
              turn.content(item['content'], 'output_text');
            case 'function_call':
              turn.addCall(
                item['call_id'],
                item['name'],
                item['arguments'],
                encoded: true,
              );
          }
        }
        turn.finished = data['status'] == 'completed';
      case LlmProtocol.anthropicMessages:
        final blocks = _items(data['content']);
        turn.history.add({'role': 'assistant', 'content': blocks});
        turn.content(blocks, 'text');
        for (final block in blocks.where((b) => b['type'] == 'tool_use')) {
          if (block['toolset_name'] != null) _bad();
          turn.addCall(
            block['id'],
            block['name'],
            block['input'],
            encoded: false,
          );
        }
        final end = data['stop_reason'];
        if (end == 'tool_use' && turn.calls.isEmpty) _bad();
        turn.refused |= end == 'refusal';
        turn.finished = const {
          'tool_use',
          'end_turn',
          'stop_sequence',
        }.contains(end);
    }
    return turn;
  }
}

Never _bad() =>
    throw const LlmClientException('protocol', 'Malformed model response.');
List<JsonObject> _items(Object? raw) {
  if (raw is! List || !raw.every((v) => v is JsonObject)) _bad();
  return raw.cast<JsonObject>();
}

final class ModelTurn {
  ModelTurn(this.usage);
  final LlmUsage usage;
  final history = <JsonObject>[];
  final calls = <LlmToolCall>[];
  final text = StringBuffer();
  bool refused = false, finished = false;

  LlmStopReason get reason {
    if (refused) return LlmStopReason.refused;
    if (!finished) return LlmStopReason.incomplete;
    return calls.isEmpty ? LlmStopReason.completed : LlmStopReason.toolCalls;
  }

  void content(Object? raw, String kind) {
    if (raw == null) return;
    if (raw is String) {
      text.write(raw);
      return;
    }
    for (final part in _items(raw)) {
      if (part['type'] == 'refusal') refused = true;
      if (part['type'] == kind && part['text'] is String) {
        text.write(part['text']);
      }
    }
  }

  void addCall(
    Object? id,
    Object? name,
    Object? args, {
    required bool encoded,
  }) {
    if (id is! String ||
        id.isEmpty ||
        name is! String ||
        name.isEmpty ||
        calls.length >= 32 ||
        calls.any((v) => v.id == id)) {
      _bad();
    }
    try {
      final value = encoded ? (args is String ? jsonDecode(args) : null) : args;
      if (value is JsonObject) {
        calls.add(LlmToolCall(id: id, name: name, arguments: value));
        return;
      }
    } on FormatException {
      // The host can report bad JSON as a tool error without executing it.
    } on ArgumentError {
      // Non-finite values also need correction.
    }
    calls.add(LlmToolCall.invalid(id: id, name: name));
  }
}

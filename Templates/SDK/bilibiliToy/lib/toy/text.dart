import 'dart:convert';

import 'text_stub.dart' if (dart.library.js_interop) 'text_web.dart';

enum ToyInputSafety {
  ok,
  rejected,
  unavailable;

  bool get passed => this == ok;
}

enum ToyChatRole { system, user, assistant }

typedef ToyChatMessage = ({ToyChatRole role, String content});
typedef ToyChatReply = ({
  String content,
  String finishReason,
  ({int inputTokens, int outputTokens}) usage,
});

class ToyTextException implements Exception {
  const ToyTextException(this.type, {this.code, this.llmCode, this.message});

  final String type;
  final int? code;
  final String? llmCode;
  final String? message;

  @override
  String toString() => 'ToyTextException($type, $code, $llmCode)';
}

/// Text checks and optional, non-streaming chat for Bilibili Toy.
abstract final class ToyText {
  static Future<bool> supportsInputSafety() => _supports('checkInputSafety');
  static Future<bool> supportsChat() => _supports('llmChat');

  static Future<bool> _supports(String ability) async {
    try {
      return await _call('isSupport', {'ability': ability}) == true;
    } on ToyTextException {
      return false;
    }
  }

  /// Only an explicit positive result allows the exact submitted text.
  /// Do not send placeholder text at startup or check each keystroke.
  static Future<ToyInputSafety> checkInputSafety({
    required String text,
    String? scene,
  }) async {
    if (text.isEmpty || utf8.encode(text).length > 16384) {
      throw ArgumentError('Expected 1–16384 UTF-8 bytes', 'text');
    }
    if (scene != null &&
        (scene.length > 64 ||
            scene.isEmpty ||
            RegExp(r'[^A-Za-z0-9_.:-]').hasMatch(scene))) {
      throw ArgumentError(
        'Expected 1–64 characters from A-Za-z0-9_.:-',
        'scene',
      );
    }
    final data = await _call('checkInputSafety', {
      'text': text,
      'scene': ?scene,
    });
    return switch (data) {
      {'status': 'ok', 'passed': true} => ToyInputSafety.ok,
      {'status': 'rejected', 'passed': false} => ToyInputSafety.rejected,
      _ => ToyInputSafety.unavailable,
    };
  }

  /// Call only on an explicit chat action. Check new player text first.
  /// The creator configures credentials and quotas in the Toy dashboard.
  static Future<ToyChatReply> llmChat({
    required List<ToyChatMessage> messages,
    int? maxTokens,
    double? temperature,
  }) async {
    RangeError.checkValueInInterval(messages.length, 1, 50, 'messages.length');
    if (!messages.any((m) => m.role == ToyChatRole.user) ||
        messages.any((m) => m.content.trim().isEmpty) ||
        messages.fold<int>(0, (n, m) => n + m.content.length) > 20000) {
      throw ArgumentError(
        'Expected nonblank messages including a user turn, up to 20000 characters',
        'messages',
      );
    }
    if (maxTokens != null) {
      RangeError.checkValueInInterval(maxTokens, 1, 2048, 'maxTokens');
    }
    if (temperature != null &&
        (!temperature.isFinite || temperature < 0 || temperature > 2)) {
      throw RangeError.range(temperature, 0, 2, 'temperature');
    }
    final data = await _call('llmChat', {
      'messages': [
        for (final m in messages) {'role': m.role.name, 'content': m.content},
      ],
      'maxTokens': ?maxTokens,
      'temperature': ?temperature,
    });
    if (data
        case {
          'content': String content,
          'finishReason': String finishReason,
          'usage': {
            'inputTokens': int inputTokens,
            'outputTokens': int outputTokens,
          },
        }
        when inputTokens >= 0 && outputTokens >= 0) {
      return (
        content: content,
        finishReason: finishReason,
        usage: (inputTokens: inputTokens, outputTokens: outputTokens),
      );
    }
    throw const ToyTextException('invalid_response');
  }

  static Future<Object?> _call(
    String method,
    Map<String, Object> params,
  ) async {
    const unavailable = ToyTextException('unavailable');
    if (!const bool.fromEnvironment('BILIBILI_TOY')) throw unavailable;
    final result = await callToyText(method, params);
    if (result == null) throw unavailable;
    if (result['error'] case String type) {
      throw ToyTextException(
        type,
        code: result['code'] is int ? result['code'] as int : null,
        llmCode: result['llmCode'] as String?,
        message: result['message'] as String?,
      );
    }
    return result['data'];
  }
}

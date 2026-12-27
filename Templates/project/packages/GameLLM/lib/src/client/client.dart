import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';
import 'protocol.dart';
import 'transport.dart';

typedef LlmRequestTransform = JsonObject Function(JsonObject body);

class LlmConnection {
  LlmConnection({
    required this.endpoint,
    required this.apiKey,
    required this.model,
    required this.protocol,
    this.capabilities = const LlmToolCapabilities(),
    this.transformRequest,
    this.includeEncryptedReasoning = false,
    this.useMaxCompletionTokens = false,
  }) {
    final local =
        endpoint.scheme == 'http' &&
        const {'localhost', '127.0.0.1', '::1'}.contains(endpoint.host);
    if (endpoint.host.isEmpty ||
        endpoint.hasFragment ||
        endpoint.hasQuery ||
        endpoint.userInfo.isNotEmpty ||
        (!local && endpoint.scheme != 'https')) {
      throw ArgumentError('Invalid inference URL.');
    }
    if (apiKey.trim().isEmpty || model.trim().isEmpty) {
      throw ArgumentError('Missing model or credential.');
    }
  }
  final Uri endpoint;
  final String apiKey, model;
  final LlmProtocol protocol;
  final LlmToolCapabilities capabilities;
  final LlmRequestTransform? transformRequest;
  final bool includeEncryptedReasoning, useMaxCompletionTokens;

  bool _strict(LlmRequest r) {
    if (r.tools.isEmpty) return false;
    const yes = LlmSupport.supported;
    if (capabilities.tools != yes ||
        r.toolChoice.forced && capabilities.forcedChoice != yes ||
        r.allowParallelCalls && capabilities.parallelControl != yes) {
      throw const LlmClientException(
        'capability',
        'Unsupported tool settings.',
      );
    }
    final supported =
        capabilities.strict == yes &&
        r.tools.every((t) => t.schema.isStrictCompatible);
    if (!supported && r.strictMode == LlmStrictMode.required) {
      throw const LlmClientException(
        'strict_unavailable',
        'Cannot guarantee strict tool arguments.',
      );
    }
    return supported && r.strictMode != LlmStrictMode.disabled;
  }

  JsonObject _body(LlmRequest request, List<JsonObject> history, bool strict) {
    final raw = protocol.encode(
      request,
      history,
      model: model,
      strict: capabilities.strict == LlmSupport.supported ? strict : null,
      parallel: capabilities.parallelControl == LlmSupport.supported
          ? request.allowParallelCalls
          : null,
      encrypted: includeEncryptedReasoning,
      completionLimit: useMaxCompletionTokens,
    );
    if (transformRequest == null) return raw;
    final selection = jsonEncode(raw['tool_choice']);
    final functions = (raw['tools'] as List? ?? []).map(jsonEncode).toList();
    final body = transformRequest!(raw);
    final tools = body['tools'];
    if (body['model'] != model ||
        body['stream'] != false ||
        selection != 'null' && selection != jsonEncode(body['tool_choice']) ||
        functions.isNotEmpty &&
            (tools is! List ||
                !tools.map(jsonEncode).toSet().containsAll(functions))) {
      throw const LlmClientException(
        'configuration',
        'Invalid request transformation.',
      );
    }
    return body;
  }
}

class LlmResponse {
  LlmResponse._(ModelTurn turn, this.strictApplied, this._next)
    : text = turn.text.toString(),
      stopReason = turn.reason,
      usage = turn.usage,
      toolCalls = List.unmodifiable(turn.calls);
  final String text;
  final LlmStopReason stopReason;
  final LlmUsage usage;
  final bool strictApplied;
  final List<LlmToolCall> toolCalls;
  _Resume? _next;
}

typedef _Resume = ({
  Object owner,
  LlmRequest request,
  List<JsonObject> history,
  Set<String> seen,
});

/// A turn is submitted exactly once. The host validates and executes game tools.
class LlmClient {
  LlmClient({
    required this.connection,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 90),
    this.maxResponseBytes = 2097152,
  }) : _http = httpClient ?? http.Client(),
       _owned = httpClient == null {
    if (timeout <= Duration.zero || maxResponseBytes < 1) {
      throw ArgumentError('Invalid request limits.');
    }
  }
  final LlmConnection connection;
  final Duration timeout;
  final int maxResponseBytes;
  final http.Client _http;
  final bool _owned;
  final _identity = Object();
  final _closed = LlmCancellationToken();

  Future<LlmResponse> start(
    LlmRequest request, {
    LlmCancellationToken? cancellation,
  }) => _turn(
    request,
    connection.protocol.begin(request),
    const {},
    cancellation,
  );

  Future<LlmResponse> continueWith(
    LlmResponse previous,
    List<LlmToolResult> results, {
    LlmCancellationToken? cancellation,
    LlmToolChoice toolChoice = const LlmToolChoice.auto(),
  }) {
    final next = previous._next;
    if (next == null || next.owner != _identity) {
      throw const LlmClientException(
        'continuation',
        'Unavailable continuation.',
      );
    }
    final pending = previous.toolCalls.map((c) => c.id).toSet();
    if (!results.every((r) => pending.remove(r.callId)) || pending.isNotEmpty) {
      throw const LlmClientException(
        'tool_results',
        'Expected one result per invocation.',
      );
    }
    _closed.check();
    cancellation?.check();
    final request = next.request.withChoice(toolChoice);
    // Consume before dispatch. Even a timeout may have reached the provider.
    previous._next = null;
    return _turn(
      request,
      [...next.history, ...connection.protocol.feedback(results)],
      next.seen,
      cancellation,
    );
  }

  Future<LlmResponse> _turn(
    LlmRequest request,
    List<JsonObject> history,
    Set<String> seen,
    LlmCancellationToken? token,
  ) async {
    _closed.check();
    token?.check();
    final strict = connection._strict(request);
    final body = connection._body(request, history, strict);
    final data = await _post(body, token);
    _closed.check();
    token?.check();
    if (data['error'] != null) {
      throw const LlmClientException('provider', 'Model service error.');
    }
    final turn = connection.protocol.decode(data);
    final choice = request.toolChoice;
    final ids = {...seen};
    for (final call in turn.calls) {
      if (!ids.add(call.id)) {
        throw const LlmClientException(
          'duplicate_call',
          'Repeated invocation.',
        );
      }
      if (request.tools.isEmpty ||
          choice.mode == LlmToolChoiceMode.none ||
          choice.name != null && call.name != choice.name) {
        throw const LlmClientException(
          'unexpected_call',
          'Tool selection mismatch.',
        );
      }
    }
    if (choice.forced && turn.reason == LlmStopReason.completed) {
      throw const LlmClientException(
        'missing_call',
        'Expected a tool invocation.',
      );
    }
    _Resume? resume;
    if (turn.reason == LlmStopReason.toolCalls) {
      final transcript = [
        ...history,
        ...turn.history,
      ].map((m) => freezeJson(m) as JsonObject).toList();
      resume = (
        owner: _identity,
        request: request,
        history: transcript,
        seen: ids,
      );
    }
    return LlmResponse._(turn, strict, resume);
  }

  Future<JsonObject> _post(JsonObject body, LlmCancellationToken? token) async {
    final abort = Completer<void>();
    final result = Completer<JsonObject>();
    void fail(LlmClientException error) {
      if (result.isCompleted) return;
      result.completeError(error);
      abort.complete();
    }

    void cancel() =>
        fail(const LlmClientException('cancelled', 'Request cancelled.'));
    final remove = [
      _closed.onCancel(cancel),
      if (token != null) token.onCancel(cancel),
    ];
    final timer = Timer(
      timeout,
      () => fail(const LlmClientException('timeout', 'Request timed out.')),
    );
    Future<void> run() async {
      try {
        final httpRequest =
            http.AbortableRequest(
                'POST',
                connection.endpoint,
                abortTrigger: abort.future,
              )
              ..headers.addAll(
                authHeaders(
                  connection.apiKey,
                  anthropic:
                      connection.protocol == LlmProtocol.anthropicMessages,
                ),
              )
              ..headers['Content-Type'] = 'application/json'
              ..bodyBytes = utf8.encode(jsonEncode(body));
        final response = await readObject(_http, httpRequest, maxResponseBytes);
        if (!result.isCompleted) result.complete(response);
      } on LlmClientException catch (e) {
        fail(e);
      } catch (_) {
        fail(
          const LlmClientException(
            'network',
            'Unable to contact the model service.',
          ),
        );
      }
    }

    try {
      if (!result.isCompleted) unawaited(run());
      return await result.future;
    } finally {
      timer.cancel();
      for (final unsubscribe in remove) {
        unsubscribe();
      }
    }
  }

  void close() {
    if (_closed.isCancelled) return;
    _closed.cancel();
    if (_owned) _http.close();
  }
}

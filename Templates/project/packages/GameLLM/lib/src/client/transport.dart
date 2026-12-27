import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'models.dart';

Map<String, String> authHeaders(String key, {required bool anthropic}) =>
    anthropic
    ? {
        'x-api-key': key,
        'anthropic-version': '2023-06-01',
        'anthropic-dangerous-direct-browser-access': 'true',
      }
    : {'Authorization': 'Bearer $key'};

/// Shared response bounds for model discovery and inference.
Future<JsonObject> readObject(
  http.Client httpClient,
  http.BaseRequest request,
  int limit,
) async {
  request.followRedirects = false;
  final response = await httpClient.send(request);
  const tooBig = LlmClientException(
    'response_too_large',
    'Response exceeds the byte limit.',
  );
  if ((response.contentLength ?? 0) > limit) throw tooBig;
  final buffer = BytesBuilder();
  await for (final bytes in response.stream) {
    if (buffer.length + bytes.length > limit) throw tooBig;
    buffer.add(bytes);
  }
  if (response.statusCode != 200) {
    throw LlmClientException(
      'http',
      'Request rejected.',
      statusCode: response.statusCode,
    );
  }
  try {
    final payload = jsonDecode(utf8.decode(buffer.takeBytes()));
    if (payload is JsonObject) return payload;
  } on FormatException {
    // Ignore untrusted content.
  }
  throw const LlmClientException('protocol', 'Expected a response object.');
}

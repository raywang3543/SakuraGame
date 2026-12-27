import 'package:http/http.dart' as http;

import 'client/transport.dart';
import 'provider.dart';

typedef LlmModelLoader = Future<List<String>> Function(
  LlmProvider provider,
  String apiKey,
);

abstract final class LlmModelCatalog {
  /// Only initiated by an explicit user action.
  static Future<List<String>> fetch(LlmProvider provider, String apiKey) async {
    final endpoint = provider.modelsUrl;
    if (endpoint == null) {
      throw UnsupportedError('No model directory for this provider.');
    }
    final client = http.Client();
    try {
      return await _list(
        client,
        Uri.parse(endpoint),
        apiKey,
        provider == LlmProvider.claude,
      ).timeout(const Duration(seconds: 15));
    } finally {
      client.close();
    }
  }

  static Future<List<String>> _list(
    http.Client client,
    Uri base,
    String key,
    bool claude,
  ) async {
    final ids = <String>{};
    final cursors = <String>{};
    var uri = base;
    while (true) {
      final request = http.Request('GET', uri)
        ..headers.addAll(authHeaders(key, anthropic: claude));
      final data = await readObject(client, request, 2 * 1024 * 1024);
      if (data['data'] is! List) {
        throw const FormatException('Invalid catalog.');
      }
      for (final item in data['data'] as List) {
        if (item case {'id': String name} when name.trim().isNotEmpty) {
          ids.add(name);
        }
      }
      if (!claude || data['has_more'] != true) break;
      final next = data['last_id'];
      if (next is! String ||
          next.isEmpty ||
          !cursors.add(next) ||
          cursors.length > 100) {
        throw const FormatException('Invalid catalog cursor.');
      }
      uri = base.replace(queryParameters: {'after_id': next});
    }
    if (ids.isEmpty) throw const FormatException('Empty catalog.');
    return ids.toList()..sort();
  }
}

import 'dart:convert';

import 'storage_preferences.dart' if (dart.library.io) 'storage_files.dart';

abstract interface class LlmConfigStorage {
  Future<String?> read({String id = 'common'});
  Future<void> write(String value, {String id = 'common'});
}

abstract interface class RecoverableLlmConfigStorage
    implements LlmConfigStorage {
  bool get canReset;
  Future<void> backupAndReset({String id = 'common'});
}

/// Use a distinct storageKey for each game sharing the same web origin.
final class LocalLlmConfigStorage implements RecoverableLlmConfigStorage {
  const LocalLlmConfigStorage({
    this.storageKey = 'llm_api_config.configuration.v5',
  });
  final String storageKey;

  ProfileRecord _record(String id) {
    String part(String s) => base64UrlEncode(utf8.encode(s)).split('=').first;
    return ProfileRecord(part(storageKey), part(id));
  }

  @override
  bool get canReset => true;
  @override
  Future<String?> read({String id = 'common'}) => _record(id).read();
  @override
  Future<void> write(String value, {String id = 'common'}) =>
      _record(id).save(value);
  @override
  Future<void> backupAndReset({String id = 'common'}) => _record(id).archive();
}

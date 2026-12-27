import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import 'storage.dart';

/// Decorates any record store. Only the credential field is sealed.
final class ApiKeyStorage implements RecoverableLlmConfigStorage {
  ApiKeyStorage(
    this._store, {
    String? encryptionKey,
    this.migratePlaintext = false,
  }) : _secret = encryptionKey == null ? null : _parse(encryptionKey);

  final LlmConfigStorage _store;
  final bool migratePlaintext;
  final SecretKey? _secret;
  static final _cipher = AesGcm.with256bits();

  static SecretKey _parse(String input) {
    try {
      final key = base64Decode(input);
      if (key.length == 32) return SecretKey(key);
    } on FormatException {
      // Never forward the decoder's message with the key in it.
    }
    throw ArgumentError('Expected a Base64-encoded 32-byte key.');
  }

  @override
  bool get canReset => _store is RecoverableLlmConfigStorage && _store.canReset;
  @override
  Future<void> backupAndReset({String id = 'common'}) {
    if (!canReset) throw UnsupportedError('Storage cannot archive profiles.');
    return (_store as RecoverableLlmConfigStorage).backupAndReset(id: id);
  }

  Map<String, dynamic> _record(String data) {
    try {
      if (jsonDecode(data) case final Map<String, dynamic> record) {
        return record;
      }
    } on FormatException {
      // Normalize malformed JSON without echoing credentials.
    }
    throw const FormatException('Invalid profile.');
  }

  List<int> _context(String id) => utf8.encode('llm_api_config.apiKey.v1:$id');

  @override
  Future<void> write(String value, {String id = 'common'}) async {
    final record = _record(value);
    final token = record['apiKey'];
    if (token is! String) throw const FormatException('Expected an API key.');
    if (_secret == null) return _store.write(value, id: id);
    final box = await _cipher.encrypt(
      utf8.encode(token),
      secretKey: _secret,
      aad: _context(id),
    );
    record['apiKey'] = {
      'version': 1,
      'algorithm': 'AES-256-GCM',
      'tag': base64Encode(box.mac.bytes),
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
    };
    await _store.write(jsonEncode(record), id: id);
  }

  @override
  Future<String?> read({String id = 'common'}) async {
    final raw = await _store.read(id: id);
    if (raw == null) return null;
    final profile = _record(raw);
    final field = profile['apiKey'];
    if (field is String) {
      if (migratePlaintext && _secret != null) await write(raw, id: id);
      return raw;
    }
    if (field is! Map) throw const FormatException('Missing API key.');
    if (_secret == null) {
      throw StateError('This profile needs its original encryption key.');
    }
    try {
      if (field case {
        'version': 1,
        'algorithm': 'AES-256-GCM',
        'nonce': String iv,
        'tag': String tag,
        'ciphertext': String data,
      }) {
        final box = SecretBox(
          base64Decode(data),
          nonce: base64Decode(iv),
          mac: Mac(base64Decode(tag)),
        );
        if (box.nonce.length == 12 && box.mac.bytes.length == 16) {
          final bytes = await _cipher.decrypt(
            box,
            secretKey: _secret,
            aad: _context(id),
          );
          profile['apiKey'] = utf8.decode(bytes);
          return jsonEncode(profile);
        }
      }
    } catch (_) {
      // Authentication, decoding and structure errors share the same message.
    }
    throw const FormatException('Cannot open the saved API key.');
  }
}

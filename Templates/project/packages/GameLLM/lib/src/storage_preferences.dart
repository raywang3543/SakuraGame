import 'package:shared_preferences/shared_preferences.dart';

final class ProfileRecord {
  ProfileRecord(String scope, String name)
    : _key = 'flutter.llm_api_config.local.$scope.$name';
  final String _key;
  final _prefs = SharedPreferencesAsync();

  Future<String?> read() => _prefs.getString(_key);
  Future<void> save(String value) => _prefs.setString(_key, value);

  Future<void> archive() async {
    final old = await read();
    if (old == null) return;
    final copy = '$_key.recovery-${DateTime.now().microsecondsSinceEpoch}';
    await _prefs.setString(copy, old);
    if (await _prefs.getString(copy) != old || await read() != old) {
      throw StateError('Unable to confirm profile backup.');
    }
    await _prefs.remove(_key);
  }
}

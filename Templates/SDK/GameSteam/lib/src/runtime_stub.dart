import '../game_steam.dart' show SteamIdentity;

void runCallbacks() {}
SteamIdentity readIdentity() =>
    throw UnsupportedError('Requires Windows or macOS');
bool? readAchievement(String key) =>
    throw UnsupportedError('Requires Windows or macOS');

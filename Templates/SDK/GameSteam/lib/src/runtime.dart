import 'dart:ffi';
import 'dart:io';

import "package:ffi/ffi.dart";

import '../game_steam.dart' show SteamIdentity;

// Use the image already loaded by flutter_steamworks, after successful init.
// Steam flat API versions provided by the bundled Steamworks runtime.
final _library = Platform.isMacOS
    ? DynamicLibrary.process()
    : DynamicLibrary.open('steam_api64.dll');
typedef _Get = Pointer<Void> Function();
Pointer<Void> _interface(String name) {
  final value = _library.lookupFunction<Pointer<Void> Function(), _Get>(name)();
  if (value == nullptr) throw StateError('Steam interface unavailable: $name');
  return value;
}

void runCallbacks() => _run();
final _run = _library.lookupFunction<Void Function(), void Function()>(
  'SteamAPI_RunCallbacks',
);
SteamIdentity readIdentity() {
  final utils = _interface('SteamAPI_SteamUtils_v010');
  final user = _interface('SteamAPI_SteamUser_v023');
  final app = _library
      .lookupFunction<
        Uint32 Function(Pointer<Void>),
        int Function(Pointer<Void>)
      >('SteamAPI_ISteamUtils_GetAppID');
  final loggedIn = _library
      .lookupFunction<
        Bool Function(Pointer<Void>),
        bool Function(Pointer<Void>)
      >('SteamAPI_ISteamUser_BLoggedOn');
  final id = _library
      .lookupFunction<
        Uint64 Function(Pointer<Void>),
        int Function(Pointer<Void>)
      >('SteamAPI_ISteamUser_GetSteamID');
  return (appId: app(utils), steamId: id(user), online: loggedIn(user));
}

// The method channel returns false for both a failed query and a locked
// achievement. Preserve the flat API's success flag separately on both OSes.
bool? readAchievement(String key) => using((arena) {
  final stats = _interface('SteamAPI_SteamUserStats_v013');
  final value = arena<Bool>();
  final query = _library
      .lookupFunction<
        Bool Function(Pointer<Void>, Pointer<Utf8>, Pointer<Bool>),
        bool Function(Pointer<Void>, Pointer<Utf8>, Pointer<Bool>)
      >('SteamAPI_ISteamUserStats_GetAchievement');
  return query(stats, key.toNativeUtf8(allocator: arena), value)
      ? value.value
      : null;
});

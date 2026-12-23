import 'dart:async';

import 'package:flutter_steamworks/flutter_steamworks.dart';

import 'src/runtime_stub.dart'
    if (dart.library.io) 'src/runtime.dart'
    as native;

/// Read back from Steam, never inferred from the requested AppID.
typedef SteamIdentity = ({int appId, int steamId, bool online});

class SteamStatus {
  const SteamStatus(
    this.requested, {
    this.identity,
    this.stats = false,
    this.error,
  });
  final int requested;
  final SteamIdentity? identity;
  final bool stats;
  final String? error;
  bool get connected =>
      identity?.appId == requested &&
      (identity?.steamId ?? 0) != 0 &&
      error == null;
  bool get online => connected && identity!.online;

  /// Safe to attach to a support ticket. No account identifiers.
  Map<String, Object?> toJson() => {
    'requested': requested,
    'actual': identity?.appId,
    'userValid': (identity?.steamId ?? 0) != 0,
    'online': online,
    'connected': connected,
    'statsInterface': stats,
    'error': error,
  };
}

/// One session per process. Call from Flutter's main isolate.
class GameSteam {
  GameSteam._(this._api, this._read, this._pump, this._query);
  static final instance = GameSteam._(
    FlutterSteamworks(),
    native.readIdentity,
    native.runCallbacks,
    native.readAchievement,
  );

  /// Inject a fake platform for unit tests without starting the Steam client.
  GameSteam.forTesting(
    FlutterSteamworks api,
    SteamIdentity Function() read, {
    bool? Function(String)? query,
  }) : this._(api, read, () {}, query ?? (_) => null);

  final FlutterSteamworks _api;
  final SteamIdentity Function() _read;
  final void Function() _pump;
  final bool? Function(String) _query;
  Timer? _timer;
  int? _bound;
  Future<SteamStatus>? _pending;
  int? _requested;
  SteamStatus? _status;

  /// Includes a pending initialization, before Steam has returned an identity.
  int? get requestedAppId => _requested;
  SteamStatus? get status => _status;

  Future<SteamStatus> connect(int appId) {
    if (appId < 1 || appId > 0xffffffff) {
      throw RangeError.range(appId, 1, 0xffffffff);
    }
    if ((_bound != null && _bound != appId) ||
        (_pending != null && _requested != appId)) {
      throw StateError('Restart the application to change AppID.');
    }
    _requested = appId;
    return _pending ??= _connect(appId).whenComplete(() => _pending = null);
  }

  Future<SteamStatus> _connect(int id) async {
    try {
      if (_bound == null) {
        if (!await _api.initSteam(id)) {
          return _status = SteamStatus(
            id,
            error: 'Steam initialization failed',
          );
        }
        _bound = id;
      }
      _pump();
      final identity = _read();
      if (identity.appId != id || identity.steamId == 0) {
        stopCallbacks();
        return _status = SteamStatus(
          id,
          identity: identity,
          error: 'Invalid Steam identity or AppID mismatch',
        );
      }
      _timer ??= Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => _pump(),
      );
      final stats = await _api.requestCurrentStats();
      return _status = SteamStatus(id, identity: identity, stats: stats);
    } catch (e) {
      stopCallbacks();
      return _status = SteamStatus(id, error: e.toString());
    }
  }

  void _check(String key) {
    if (_status?.connected != true || !_status!.stats) {
      throw StateError('Steam stats unavailable');
    }
    if (key.trim().isEmpty || key.contains('\x00')) {
      throw ArgumentError.value(key);
    }
  }

  /// Null indicates a failed query, including an unknown API name.
  bool? isUnlocked(String key) {
    _check(key);
    return _query(key);
  }

  /// True means StoreStats accepted the request, not a server acknowledgement.
  Future<bool> submitAchievement(String key, {bool clear = false}) async {
    _check(key);
    final changed = clear
        ? await _api.clearAchievement(key)
        : await _api.setAchievement(key);
    return changed && await _api.storeStats();
  }

  /// FlutterSteamworks owns native shutdown when the engine is destroyed.
  void stopCallbacks() {
    _timer?.cancel();
    _timer = null;
  }
}

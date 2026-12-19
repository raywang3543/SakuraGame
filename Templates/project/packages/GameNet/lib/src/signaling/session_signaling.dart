import 'dart:async';
import 'dart:math' as math;

import '../protocol.dart';
import 'client.dart';
import 'messages.dart';

/// Manages the HTTP registration, lease and poll for one session.
final class SessionSignaling {
  SessionSignaling(this._client, {required this.relay});

  final SignalingClient _client;
  final bool relay;
  RoomMembership? _member;
  Future<RoomMembership>? _registering;
  Timer? _heartbeat;
  bool _closed = false, _renewing = false;
  String? _resumeRequestId, _error;

  RoomMembership? get member => _member;
  String? get error => _error;

  Future<RoomMembership> create(RoomSpec spec) {
    final id = newCredential();
    return _register(
      () => _client.createRoom(spec, requestId: id, relay: relay),
    );
  }

  Future<RoomMembership> join(String roomId) {
    final id = newCredential();
    return _register(
      () => _client.joinRoom(roomId, requestId: id, relay: relay),
    );
  }

  Future<RoomMembership> resume(Duration remaining) async {
    final previous = _member!;
    final id = _resumeRequestId ??= newCredential();
    final restored = await _register(
      () => _client.joinRoom(
        previous.roomId,
        resume: previous,
        requestId: id,
        relay: relay,
      ),
      remaining: remaining,
    );
    _resumeRequestId = null;
    return restored;
  }

  Future<RoomMembership> _register(
    Future<RoomMembership> Function() operation, {
    Duration? remaining,
  }) async {
    Future<RoomMembership> attempt() async {
      try {
        return await operation();
      } on SignalingException catch (error) {
        if (_closed || !error.transient) rethrow;
        return operation();
      }
    }

    final running = _registering = remaining == null
        ? attempt()
        : attempt().timeout(remaining);
    try {
      final member = await running;
      if (!_closed) _member = member;
      return member;
    } finally {
      _registering = null;
    }
  }

  void listen(
    void Function(RoomMembership, SignalEvent) handle,
    Duration interval,
  ) {
    final member = _member!;
    unawaited(_poll(member, handle));
    if (member.isHost) {
      _heartbeat = Timer.periodic(interval, (_) => unawaited(_renew(member)));
    }
  }

  Future<void> _poll(
    RoomMembership member,
    void Function(RoomMembership, SignalEvent) handle,
  ) async {
    bool current() => !_closed && identical(_member, member);
    var cursor = 0;
    while (current()) {
      try {
        final events = await _client.readSignals(member, cursor);
        if (!current()) return;
        _error = null;
        for (final event in events) {
          if (!current()) return;
          cursor = math.max(cursor, event.cursor);
          handle(member, event);
        }
      } catch (error) {
        if (!current()) return;
        _error = error.toString();
        if (error is SignalingException && !error.transient) return;
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }
    }
  }

  Future<void> _renew(RoomMembership member) async {
    if (_closed || _renewing) return;
    _renewing = true;
    try {
      await _client.renewRoom(member);
      if (!_closed) _error = null;
    } catch (error) {
      if (!_closed) _error = error.toString();
    } finally {
      _renewing = false;
    }
  }

  Future<void> removeGuest(String id, [int? generation]) async {
    try {
      await _client.leaveRoom(_member!, guestId: id, generation: generation);
    } on Exception {
      // Another generation may have registered, or HTTP may be offline.
    }
  }

  Future<void> unregister({required bool peerEnded}) async {
    _closed = true;
    _heartbeat?.cancel();
    try {
      var member = _member;
      final registering = _registering;
      if (registering != null) {
        try {
          member = await registering;
        } catch (_) {
          // A failed reconnect still has its previous membership to clean up.
        }
      }
      if (member == null || peerEnded) return;
      await (member.isHost
              ? _client.closeRoom(member)
              : _client.leaveRoom(member))
          .timeout(const Duration(seconds: 2));
    } on Exception {
      // Room leases and reserved slot expiry cover offline exits.
    }
  }
}

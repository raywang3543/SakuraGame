import 'dart:async';
import 'dart:collection';

import '../protocol.dart';
import '../transport.dart';
import 'messages.dart';

final class RoomRegistry {
  RoomRegistry({
    this.lease = const Duration(seconds: 60),
    this.negotiationLifetime = const Duration(seconds: 25),
    this.eventLifetime = const Duration(seconds: 30),
    this.maxRooms = 256,
    int Function()? now,
  }) : _now = now ?? _monotonicClock();

  final Duration lease, negotiationLifetime, eventLifetime;
  final int maxRooms;
  final int Function() _now;
  final Map<String, _Room> _rooms = {};
  final Map<String, String> _creationRequests = {};
  static const _maxEvents = 128;

  int get roomCount => _rooms.length;

  List<RoomListing> listRooms(String gameId) {
    sweep();
    return [
      for (final room in _rooms.values)
        if (!room.started &&
            room.spec.gameId == gameId &&
            room.spec.visibility == RoomVisibility.public)
          RoomListing(room.id, room.spec, room.members.length),
    ];
  }

  /// Freeze membership at the host's handshake boundary. Pending guests
  /// must not be able to turn a pre-start join token into a reconnect.
  void startGame(
    String roomId,
    String? token,
    int? generation,
    Set<String> guestIds,
  ) {
    final room = _room(roomId);
    _host(room, token, generation);
    if (room.started) return;
    room.started = true;
    for (final guest in room.members.values.toList()) {
      if (guest != room.host && !guestIds.contains(guest.id)) {
        _remove(room, guest);
      }
    }
  }

  RoomMembership create(RoomSpec spec, String requestId) {
    sweep();
    final previous = _rooms[_creationRequests[requestId]];
    if (previous != null) {
      if (!previous.spec.matches(spec)) {
        throw const SignalingException(
          409,
          'Creation request already used with different settings',
        );
      }
      return previous.membership(previous.host);
    }
    if (_rooms.length >= maxRooms) {
      throw const SignalingException(503, 'Room service capacity reached');
    }
    var roomId = newCredential(6).toLowerCase();
    while (_rooms.containsKey(roomId)) {
      roomId = newCredential(6).toLowerCase();
    }
    final room = _Room(roomId, requestId, spec, _now() + lease.inMicroseconds);
    _rooms[roomId] = room;
    _creationRequests[requestId] = roomId;
    return room.membership(room.host);
  }

  RoomMembership join(
    String roomId,
    String requestId,
    String? credential,
    int? generation,
  ) {
    final room = _room(roomId);
    final now = _now();
    if (credential != null) {
      final guest = _credential(room, credential);
      if (guest == room.host) {
        throw const SignalingException(403, 'Host cannot rejoin its own room');
      }
      if (guest.joinRequest == requestId &&
          generation == guest.generation - 1) {
        return room.membership(guest);
      }
      if (generation != guest.generation) _stale();
      _checkQueue(room.host);
      guest.generation++;
      guest.viaRelay = null;
      guest.relaySides = 0;
      guest.events.clear();
      guest.notify();
      guest.joinRequest = requestId;
      _enqueue(room.host, guest, null);
      return room.membership(guest);
    }

    if (room.started) {
      throw const SignalingException(409, 'Room admission closed');
    }
    final existing = room.members.values
        .where((member) => member.joinRequest == requestId)
        .firstOrNull;
    if (existing != null && existing.generation == 1) {
      return room.membership(existing);
    }
    if (room.members.length >= room.spec.maxPlayers) {
      throw const SignalingException(409, 'Room is full');
    }
    _checkQueue(room.host);
    final guest = _Member(newCredential(8))
      ..joinRequest = requestId
      ..pendingUntil = now + negotiationLifetime.inMicroseconds;
    room.members[guest.id] = guest;
    _enqueue(room.host, guest, null);
    return room.membership(guest);
  }

  /// Only the host can commit a transport, once per connection generation.
  void selectTransport(
    String roomId,
    String? token,
    int? senderGeneration,
    String guestId,
    int generation, {
    required bool viaRelay,
  }) {
    final room = _room(roomId);
    _host(room, token, senderGeneration);
    final guest = room.members[guestId];
    if (guest == null || guest == room.host) {
      throw const SignalingException(
        403,
        'Invalid guest for transport selection',
      );
    }
    if (guest.generation != generation) _stale();
    if (guest.viaRelay == viaRelay) return;
    if (guest.viaRelay != null) _stale();
    _checkQueue(guest);
    guest.viaRelay = viaRelay;
    if (!viaRelay) guest.pendingUntil = null;
    _enqueue(
      guest,
      room.host,
      null,
      generation: generation,
      viaRelay: viaRelay,
    );
  }

  /// Authenticate the first WebSocket frame. Each side can bind only once.
  void bindRelay(
    String roomId,
    String guestId,
    int generation,
    String token,
    int senderGeneration,
  ) {
    final room = _room(roomId);
    final sender = _auth(room, token, senderGeneration);
    final guest = room.members[guestId];
    if (guest == null ||
        guest == room.host ||
        guest.viaRelay != true ||
        (sender != room.host && sender != guest)) {
      throw const SignalingException(403, 'Relay not authorized');
    }
    final host = sender == room.host;
    final side = host ? 1 : 2;
    if (guest.generation != generation || (guest.relaySides & side) != 0) {
      _stale();
    }
    guest.relaySides |= side;
    if (guest.relaySides == 3) guest.pendingUntil = null;
  }

  bool relayActive(String roomId, String guestId, int generation) {
    final room = _rooms[roomId];
    final guest = room?.members[guestId];
    return room != null &&
        _now() < room.expiresAt &&
        guest != null &&
        guest.generation == generation &&
        guest.viaRelay == true;
  }

  void signal(
    String roomId,
    String? token,
    int? senderGeneration,
    String peerId,
    int generation,
    PeerSignal signal,
  ) {
    final room = _room(roomId);
    final sender = _auth(room, token, senderGeneration);
    final target = room.members[peerId];
    if (target == null ||
        target == sender ||
        (sender != room.host && target != room.host)) {
      throw const SignalingException(403, 'Unknown peer in this room');
    }
    final guest = sender == room.host ? target : sender;
    if (guest.generation != generation) _stale();
    if ((signal.kind == SignalKind.offer && sender != room.host) ||
        (signal.kind == SignalKind.answer && sender == room.host)) {
      throw const SignalingException(403, 'Invalid negotiation direction');
    }
    _checkQueue(target);
    _enqueue(target, sender, signal, generation: generation);
  }

  Future<List<SignalEvent>> events(
    String roomId,
    String? token,
    int? generation,
    int after,
    Duration wait,
  ) async {
    final room = _room(roomId);
    final member = _auth(room, token, generation);
    if (after > member.cursor) {
      throw const SignalingException(400, 'Cursor out of range');
    }
    member.events.removeWhere((entry) => entry.event.cursor <= after);
    if (member.events.isEmpty && wait > Duration.zero) {
      // Multiple readers share one notification without growing a listener queue.
      if (member.reading) {
        throw const SignalingException(429, 'A signal poll is already pending');
      }
      member.reading = true;
      try {
        await member.changed.future.timeout(wait, onTimeout: () {});
      } finally {
        member.reading = false;
      }
      // An already-authorized long poll wakes when its seat is revoked.
      // Return no events; a new request must authenticate as usual.
      sweep();
      if (_rooms[roomId] != room ||
          room.members[member.id] != member ||
          member.generation != generation) {
        return [];
      }
    }
    return [
      for (final entry in member.events)
        if (entry.event.cursor > after) entry.event,
    ];
  }

  void heartbeat(String roomId, String? token, int? generation) {
    final room = _room(roomId);
    _host(room, token, generation);
    room.expiresAt = _now() + lease.inMicroseconds;
  }

  void removeMember(
    String roomId,
    String? token,
    int? generation,
    String id,
    int? targetGeneration,
  ) {
    final room = _room(roomId);
    // A guest leaves via the ordered channel and HTTP at the same time.
    // The host may have already removed this exact membership.
    final removed = room.departed[id];
    if (removed != null &&
        removed.generation == generation &&
        removed.token == token &&
        !room.members.containsKey(id)) {
      return;
    }
    final sender = _auth(room, token, generation);
    if (id == room.host.id || (sender != room.host && sender.id != id)) {
      throw const SignalingException(403, 'Cannot remove this member');
    }
    final member = room.members[id];
    if (member == null) return;
    if (targetGeneration != null && member.generation != targetGeneration) {
      _stale();
    }
    _remove(room, member);
    if (sender == member && room.host.events.length < _maxEvents) {
      _enqueue(room.host, member, null, left: true);
    }
  }

  void closeRoom(String roomId, String? token, int? generation) {
    final room = _room(roomId);
    _host(room, token, generation);
    _delete(room);
  }

  void clear() {
    for (final room in _rooms.values.toList()) {
      _delete(room);
    }
  }

  void sweep() {
    final now = _now();
    for (final room in _rooms.values.toList()) {
      if (now >= room.expiresAt) {
        _delete(room);
        continue;
      }
      room.departed.removeWhere((_, record) => now >= record.expires);
      for (final member in room.members.values.toList()) {
        final deadline = member.pendingUntil;
        if (deadline != null && now >= deadline) {
          _remove(room, member);
        } else {
          member.events.removeWhere((entry) => now >= entry.expiresAt);
        }
      }
    }
  }

  void _remove(_Room room, _Member guest) {
    room.members.remove(guest.id);
    if (room.departed.length >= 16) {
      room.departed.remove(room.departed.keys.first);
    }
    room.departed[guest.id] = (
      generation: guest.generation,
      token: guest.token,
      expires: _now() + 5000000,
    );
    guest.notify();
    room.host.events.removeWhere((entry) => entry.event.peerId == guest.id);
  }

  void _delete(_Room room) {
    _rooms.remove(room.id);
    _creationRequests.remove(room.requestId);
    for (final member in room.members.values) {
      member.notify();
    }
  }

  _Room _room(String id) {
    sweep();
    final room = _rooms[id];
    if (room == null) {
      throw const SignalingException(404, 'Room expired or unknown');
    }
    return room;
  }

  _Member _credential(_Room room, String? token) {
    final member = room.members.values
        .where((member) => member.token == token)
        .firstOrNull;
    if (member == null) {
      throw const SignalingException(403, 'Invalid room credential');
    }
    return member;
  }

  _Member _auth(_Room room, String? token, int? generation) {
    final member = _credential(room, token);
    if (member.generation != generation) _stale();
    return member;
  }

  void _host(_Room room, String? token, int? generation) {
    if (_auth(room, token, generation) != room.host) {
      throw const SignalingException(403, 'Host credential required');
    }
  }

  Never _stale() =>
      throw const SignalingException(409, 'Stale connection generation');

  void _checkQueue(_Member member) {
    if (member.events.length >= _maxEvents) {
      throw const SignalingException(429, 'Signal queue is full');
    }
  }

  void _enqueue(
    _Member target,
    _Member peer,
    PeerSignal? signal, {
    int? generation,
    bool left = false,
    bool? viaRelay,
  }) {
    target.events.add((
      event: SignalEvent(
        ++target.cursor,
        peer.id,
        generation ?? peer.generation,
        signal,
        left: left,
        viaRelay: viaRelay,
      ),
      expiresAt: _now() + eventLifetime.inMicroseconds,
    ));
    target.notify();
  }
}

final class _Room {
  _Room(this.id, this.requestId, this.spec, this.expiresAt) {
    members[host.id] = host;
  }

  final String id, requestId;
  final RoomSpec spec;
  bool started = false;
  int expiresAt;
  final host = _Member(newCredential(8));
  final Map<String, _Member> members = {};
  final departed = <String, ({int generation, String token, int expires})>{};

  RoomMembership membership(_Member member) => RoomMembership(
    roomId: id,
    memberId: member.id,
    hostId: host.id,
    credential: member.token,
    generation: member.generation,
    spec: spec,
  );
}

final class _Member {
  _Member(this.id);

  final String id;
  final token = newCredential();
  int cursor = 0, generation = 1;
  int? pendingUntil;
  String? joinRequest;
  bool reading = false;
  bool? viaRelay;
  int relaySides = 0;
  final events = Queue<({SignalEvent event, int expiresAt})>();
  Completer<void> changed = Completer<void>();

  void notify() {
    changed.complete();
    changed = Completer<void>();
  }
}

int Function() _monotonicClock() {
  final clock = Stopwatch()..start();
  return () => clock.elapsedMicroseconds;
}

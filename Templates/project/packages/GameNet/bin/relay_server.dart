import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:game_net/src/protocol.dart';
import 'package:game_net/src/signaling/room_registry.dart';

typedef _Route = ({String room, String guest, int generation});

/// One instance per signaling server. Pairing is scoped to a single guest
/// generation and never uses a reusable, game-specific rendezvous key.
final class RelayServer {
  RelayServer(this.rooms, this.allowedOrigin);
  final RoomRegistry rooms;
  final String? allowedOrigin;
  final _clients = <_Client>{};
  final _waiting = <_Route, _Client>{};
  int _upgrading = 0;
  bool _closed = false;

  Future<void> accept(HttpRequest request) async {
    try {
      final origin = request.headers.value('origin');
      // Browser requests must match exactly. Native clients have no Origin.
      if (_closed ||
          _clients.length + _upgrading >= 192 ||
          !WebSocketTransformer.isUpgradeRequest(request) ||
          (origin != null &&
              origin != (allowedOrigin ?? request.requestedUri.origin))) {
        request.response.statusCode = HttpStatus.forbidden;
        await request.response.close();
        return;
      }
      _upgrading++;
      late WebSocket socket;
      try {
        socket = await WebSocketTransformer.upgrade(
          request,
          compression: CompressionOptions.compressionOff,
        );
      } finally {
        _upgrading--;
      }
      if (_closed) {
        await socket.close();
        return;
      }
      socket.pingInterval = const Duration(seconds: 10);
      final client = _Client(socket);
      _clients.add(client);
      client.timer = Timer(const Duration(seconds: 9), () => _drop(client));
      socket.listen(
        (message) {
          try {
            _read(client, message);
          } catch (_) {
            // Invalid frame, stale credentials, lost peer or a closed sink.
            _drop(client);
          }
        },
        onError: (Object _) => _drop(client),
        onDone: () => _drop(client),
      );
    } on Exception {
      // Upgrade may be interrupted by the caller.
    }
  }

  void _read(_Client client, Object? message) {
    if (!_clients.contains(client)) return;
    final route = client.route;
    final limit = route == null ? 1024 : maxPacketBytes;
    if (message is! String ||
        message.length > limit ||
        utf8.encode(message).length > limit) {
      _drop(client);
      return;
    }
    if (route == null) {
      final data = readObject(jsonDecode(message));
      final key = (
        room: readId(data['roomId'], 'room'),
        guest: readId(data['guestId'], 'guest'),
        generation: readInt(
          data['generation'],
          'connection generation',
          min: 1,
        ),
      );
      rooms.bindRelay(
        key.room,
        key.guest,
        key.generation,
        readId(data['credential'], 'credential'),
        readInt(data['senderGeneration'], 'member generation', min: 1),
      );
      client.route = key;
      final first = _waiting.remove(key);
      if (first == null) {
        _waiting[key] = client;
        return;
      }
      // The registry rejects a second connection from the same side.
      client.peer = first;
      first.peer = client;
      first.timer.cancel();
      client.timer.cancel();
      first.socket.add('paired');
      client.socket.add('paired');
      return;
    }
    final peer = client.peer;
    if (peer == null ||
        !rooms.relayActive(route.room, route.guest, route.generation)) {
      _drop(client);
      return;
    }
    peer.socket.add(message);
  }

  void _drop(_Client client) {
    if (!_clients.remove(client)) return;
    final key = client.route;
    if (key != null && _waiting[key] == client) _waiting.remove(key);
    client.timer.cancel();
    unawaited(client.socket.close().catchError((Object _) {}));
    final peer = client.peer;
    client.peer = null;
    if (peer != null) _drop(peer);
  }

  void sweep() {
    for (final client in _clients.toList()) {
      final route = client.route;
      if (route != null &&
          !rooms.relayActive(route.room, route.guest, route.generation)) {
        _drop(client);
      }
    }
  }

  void close() {
    _closed = true;
    for (final client in _clients.toList()) {
      _drop(client);
    }
  }
}

final class _Client {
  _Client(this.socket);
  final WebSocket socket;
  late final Timer timer;
  _Route? route;
  _Client? peer;
}

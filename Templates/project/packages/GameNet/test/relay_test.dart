import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:game_net/game_net.dart';
import 'package:test/test.dart';

import '../bin/signaling_server.dart';
import 'session_regression_test.dart' show Counter;

final class _Unavailable implements NetPeerFactory {
  const _Unavailable({this.stall = false});
  final bool stall;
  @override
  Future<NetPeer> create({
    required bool initiator,
    required void Function(PeerSignal) onSignal,
  }) {
    if (stall) return Completer<NetPeer>().future;
    throw StateError('Direct unavailable');
  }
}

void main() {
  final spec = RoomSpec(
    gameId: 'counter',
    mode: SyncMode.state,
    simulationVersion: 1,
  );
  Future<Uri> serve({bool relay = true}) async {
    final server = await serveSignaling(
      port: 0,
      enableRelay: relay,
      pollWait: const Duration(milliseconds: 100),
    );
    addTearDown(() => server.close(force: true));
    return Uri.parse('http://127.0.0.1:${server.port}/');
  }

  NetSession<int> session(
    Uri base, {
    bool Function()? allow,
    bool stall = false,
  }) {
    final sim = Counter();
    final s = NetSession<int>(
      gameId: spec.gameId,
      simulationVersion: 1,
      signaling: SignalingClient(base),
      peers: _Unavailable(stall: stall),
      simulation: sim,
      codec: sim,
      allowNewGuest: allow,
      relayAfter: const Duration(milliseconds: 100),
    );
    addTearDown(s.close);
    return s;
  }

  test('sessions default to direct and reserve time for the handshake', () {
    final client = SignalingClient(Uri.parse('http://127.0.0.1/'));
    addTearDown(client.close);
    final sim = Counter();
    NetSession<int> create([Duration? delay]) => NetSession<int>(
      gameId: spec.gameId,
      simulationVersion: 1,
      signaling: client,
      peers: const _Unavailable(),
      simulation: sim,
      codec: sim,
      relayAfter: delay,
    );
    final direct = create();
    addTearDown(direct.close);
    expect(direct.relayAfter, isNull);
    expect(direct.allowNewGuest, isNull);
    for (final delay in [
      const Duration(milliseconds: -1),
      Duration.zero,
      direct.handshakeTimeout,
      direct.handshakeTimeout + const Duration(seconds: 1),
    ]) {
      expect(() => create(delay), throwsArgumentError);
    }
  });

  test('relay URL follows the signaling scheme and path prefix', () {
    final client = SignalingClient(
      Uri.parse('https://example.test/lan/signal/'),
    );
    addTearDown(client.close);
    expect(client.relayUri.toString(), 'wss://example.test/lan/signal/wire');
    expect(
      () => SignalEvent.fromJson({
        'cursor': 1,
        'peerId': 'g',
        'generation': 1,
        'viaRelay': 'bad',
      }),
      throwsFormatException,
    );
  });

  test('server starts direct-only, and both clients must opt in', () async {
    for (final enabled in [false, true]) {
      final client = SignalingClient(await serve(relay: enabled));
      addTearDown(client.close);
      final host = await client.createRoom(spec, relay: true);
      final ordinary = await client.joinRoom(host.roomId);
      final opted = await client.joinRoom(host.roomId, relay: true);
      expect(host.relayEnabled, enabled);
      expect(ordinary.relayEnabled, isFalse);
      expect(opted.relayEnabled, enabled);
      final other = await client.createRoom(spec);
      expect(
        (await client.joinRoom(other.roomId, relay: true)).relayEnabled,
        isFalse,
      );
      if (!enabled) {
        await expectLater(
          WebSocket.connect(client.relayUri.toString()),
          throwsA(isA<WebSocketException>()),
        );
      }
    }
  });
  test('opted-in peers preserve direct choice and cannot change it', () async {
    final c = SignalingClient(await serve());
    addTearDown(c.close);
    final h = await c.createRoom(spec, relay: true);
    final g = await c.joinRoom(h.roomId, relay: true);
    await c.selectTransport(h, g.memberId, 1, viaRelay: false);
    expect((await c.readSignals(g, 0)).single.viaRelay, isFalse);
    await expectLater(
      c.selectTransport(h, g.memberId, 1, viaRelay: true),
      throwsA(isA<SignalingException>()),
    );
  });
  test(
    'connection failure falls back before hello and respects admission policy',
    () async {
      final base = await serve();
      var unlocked = true;
      final h = session(base, allow: () => unlocked);
      final id = await h.createRoom(spec);
      final guest = session(base);
      await guest.joinRoom(id);
      expect(h.connectedMask, 3);
      expect(h.reservedMask, 3);
      expect(guest.slot, 1);
      expect(guest.connectedMask, 0);
      expect(guest.reservedMask, 0);
      expect(guest.stats.peers.single.localIce, 'websocket');
      unlocked = false;
      await expectLater(
        session(base).joinRoom(id),
        throwsA(
          predicate<Object>(
            (e) => e.toString().contains(NetSession.admissionClosed),
          ),
        ),
      );
      expect(h.connectedMask, 3);
      final resumed = guest.statusChanges.firstWhere(
        (status) => status == NetStatus.active,
      );
      guest.reconnect();
      await resumed.timeout(const Duration(seconds: 4));
      expect(guest.slot, 1);
      expect(guest.stats.peers.single.generation, 2);
      expect(h.connectedMask, 3);
      await guest.close();
      await h.close();
    },
  );
  test('a stalled direct factory cannot prevent the host timeout', () async {
    final base = await serve();
    final h = session(base, stall: true);
    final g = session(base, stall: true);
    await g
        .joinRoom(await h.createRoom(spec))
        .timeout(const Duration(seconds: 3));
    expect(g.slot, 1);
    expect(h.connectedMask, 3);
  });
  test('relay requires a matching origin and valid first frame, and limits UTF-8 bytes', () async {
    final url = await serve();
    final c = SignalingClient(url);
    addTearDown(c.close);
    final uri = c.relayUri.toString();
    await expectLater(
      WebSocket.connect(uri, headers: {'origin': 'https://invalid.example'}),
      throwsA(isA<WebSocketException>()),
    );
    final host = await c.createRoom(spec, relay: true);
    final guest = await c.joinRoom(host.roomId, relay: true);
    await c.selectTransport(host, guest.memberId, 1, viaRelay: true);
    Future<StreamIterator<dynamic>> connect(
      String token,
      List<WebSocket> sockets,
    ) async {
      final socket = await WebSocket.connect(
        uri,
        headers: {'origin': url.origin},
      );
      sockets.add(socket);
      addTearDown(socket.close);
      socket.add(
        jsonEncode({
          'credential': token,
          'roomId': host.roomId,
          'guestId': guest.memberId,
          'generation': 1,
          'senderGeneration': 1,
        }),
      );
      return StreamIterator(socket);
    }

    final sockets = <WebSocket>[];
    final wrong = await connect('unknown', sockets);
    expect(await wrong.moveNext(), isFalse);
    final h = await connect(host.credential, sockets);
    final g = await connect(guest.credential, sockets);
    for (final side in [h, g]) {
      expect(await side.moveNext(), isTrue);
      expect(side.current, 'paired');
    }
    final exact = 'a' * maxPacketBytes;
    sockets.last.add(exact);
    expect(await h.moveNext(), isTrue);
    expect(h.current, exact);
    sockets.last.add('杉' * 22000);
    expect(await h.moveNext(), isFalse);
    expect(await g.moveNext(), isFalse);
  });
}

import 'dart:convert';
import 'dart:io';

import 'package:game_net/game_net.dart';
import 'package:game_net/src/signaling/room_registry.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';

import '../bin/signaling_server.dart';

RoomSpec room({
  RoomVisibility visibility = RoomVisibility.public,
  String gameId = 'arena',
  int version = 1,
  int maxPlayers = 2,
}) => RoomSpec(
  gameId: gameId,
  simulationVersion: version,
  mode: SyncMode.state,
  maxPlayers: maxPlayers,
  visibility: visibility,
  roomName: '春日小队',
);

Matcher status(int code) =>
    throwsA(isA<SignalingException>().having((e) => e.status, 'status', code));

/// Exercise the host-side gate while the signaling server is still unlocked.
class _InterruptStart extends http.BaseClient {
  final inner = http.Client();
  bool interrupted = false;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request.url.path.endsWith('/start') && !interrupted) {
      interrupted = true;
      throw http.ClientException('Offline');
    }
    return inner.send(request);
  }

  @override
  void close() => inner.close();
}

/// Force the real relay path so session tests also run on the Dart VM.
class _RelayOnly implements NetPeerFactory {
  @override
  Future<NetPeer> create({
    required bool initiator,
    required void Function(PeerSignal) onSignal,
  }) async => throw UnsupportedError('No RTC on this test platform');
}

class _Simulation implements NetSimulation<int>, SnapshotCodec<int> {
  int value = 0;
  @override
  void step(int tick, List<NetInput> inputs) => value = tick;
  @override
  int save() => value;
  @override
  void restore(int state) => value = state;
  @override
  int encode(int state) => state;
  @override
  int decode(Object? payload) => payload as int;
  @override
  String digest(int state) => canonicalDigest(state);
}

void main() {
  late HttpServer server;
  late Uri base;
  late SignalingClient client;
  late int now;
  setUp(() async {
    now = 0;
    server = await serveSignaling(
      port: 0,
      registry: RoomRegistry(now: () => now),
    );
    base = Uri.parse('http://127.0.0.1:${server.port}/');
    client = SignalingClient(base);
  });
  tearDown(() async {
    client.close();
    await server.close(force: true);
  });

  NetSession<int> session({bool Function()? allow, http.Client? transport}) {
    final simulation = _Simulation();
    final value = NetSession<int>(
      gameId: 'arena',
      simulationVersion: 1,
      simulation: simulation,
      codec: simulation,
      peers: _RelayOnly(),
      signaling: SignalingClient(base, client: transport),
      allowNewGuest: allow,
    );
    addTearDown(value.close);
    return value;
  }

  test('default private, strict visibility and name parsing', () async {
    final json = room().toJson()..remove('visibility');
    expect(RoomSpec.fromJson(json).visibility, RoomVisibility.private);
    expect(
      () => RoomSpec.fromJson({...json, 'visibility': 'friends'}),
      throwsFormatException,
    );
    for (final name in ['   ', 'a\nb', 'x' * 49]) {
      expect(
        () => RoomSpec.fromJson({...json, 'roomName': name}),
        throwsFormatException,
      );
    }
    expect((await http.get(base.resolve('rooms'))).statusCode, 400);
    final host = await client.createRoom(RoomSpec.fromJson(json));
    expect(await client.listRooms('arena'), isEmpty);
    expect((await client.joinRoom(host.roomId)).spec.roomName, '春日小队');
  });

  test('directory isolates games and versions and omits secrets', () async {
    final host = await client.createRoom(room());
    await client.createRoom(room(gameId: 'other'));
    await client.createRoom(room(version: 2));
    final hidden = await client.createRoom(
      room(visibility: RoomVisibility.private),
    );
    final raw = (await http.get(base.resolve('rooms?gameId=arena'))).body;
    expect(raw, isNot(contains(hidden.roomId)));
    expect(raw, isNot(contains(host.credential)));
    expect(raw, isNot(contains(host.memberId)));
    final entries = jsonDecode(raw)['rooms'] as List;
    expect(entries, hasLength(2));
    expect(
      entries.first.keys,
      unorderedEquals(['roomId', 'spec', 'playerCount']),
    );
    final browser = session();
    final entry = (await browser.listRooms()).single;
    expect(browser.status, NetStatus.idle);
    expect(entry.roomId, host.roomId);
    expect(entry.spec.roomName, '春日小队');
    expect(entry.playerCount, 1);
    expect(entry.isFull, isFalse);
    await client.closeRoom(host);
    expect(await browser.listRooms(), isEmpty);
  });

  test('only one concurrent join gets the last seat', () async {
    final host = await client.createRoom(room());
    final results = await Future.wait(
      List.generate(5, (_) async {
        try {
          await client.joinRoom(host.roomId);
          return 200;
        } on SignalingException catch (error) {
          return error.status;
        }
      }),
    );
    expect(results, unorderedEquals([200, 409, 409, 409, 409]));
  });

  test('last seat reservation is retryable and expires', () async {
    final host = await client.createRoom(room());
    final id = newCredential();
    final guest = await client.joinRoom(host.roomId, requestId: id);
    expect(
      (await client.joinRoom(host.roomId, requestId: id)).memberId,
      guest.memberId,
    );
    await expectLater(client.joinRoom(host.roomId), status(409));
    expect((await client.listRooms('arena')).single.isFull, isTrue);
    now = const Duration(seconds: 26).inMicroseconds;
    expect((await client.listRooms('arena')).single.playerCount, 1);
    final next = await client.joinRoom(host.roomId);
    await client.leaveRoom(next);
    expect((await client.listRooms('arena')).single.playerCount, 1);
    now = const Duration(seconds: 61).inMicroseconds;
    expect(await client.listRooms('arena'), isEmpty);
  });

  test('only host can start, pending credentials cannot bypass lock', () async {
    final host = await client.createRoom(room());
    final guest = await client.joinRoom(host.roomId);
    await expectLater(client.startGame(guest, guestIds: []), status(403));
    expect(await client.listRooms('arena'), hasLength(1));
    await client.startGame(host, guestIds: []);
    await client.startGame(host, guestIds: [guest.memberId]);
    expect(await client.listRooms('arena'), isEmpty);
    await expectLater(client.joinRoom(host.roomId, resume: guest), status(403));
    await expectLater(client.joinRoom(host.roomId), status(409));
  });

  for (final visibility in RoomVisibility.values) {
    test('$visibility locks late joins while preserving reconnects', () async {
      final host = session(), guest = session();
      final id = await host.createRoom(
        room(visibility: visibility, maxPlayers: 4),
      );
      if (visibility == RoomVisibility.public) {
        await guest.joinRoom((await guest.listRooms()).single.roomId);
      } else {
        expect(await guest.listRooms(), isEmpty);
        await guest.joinRoom(id);
      }
      expect(host.connectedMask, 3);
      expect(guest.gameStarted, isFalse);
      await expectLater(guest.startGame(), throwsStateError);
      await Future.wait([host.startGame(), host.startGame()]);
      expect(host.gameStarted, isTrue);
      await guest.confirmations
          .firstWhere((_) => guest.gameStarted)
          .timeout(const Duration(seconds: 3));
      expect(await client.listRooms('arena'), isEmpty);
      await expectLater(session().joinRoom(id), status(409));
      final restored = guest.statusChanges.firstWhere(
        (s) => s == NetStatus.active,
      );
      guest.reconnect();
      await restored.timeout(const Duration(seconds: 5));
      expect(guest.slot, 1);
      expect(guest.gameStarted, isTrue);
      expect(host.stats.peers.single.generation, 2);
      await guest.close();
      await expectLater(client.joinRoom(id), status(409));
      await host.close();
      await expectLater(client.joinRoom(id), status(404));
    });
  }

  test('a failed start stays locked locally and can be retried', () async {
    final host = session(transport: _InterruptStart());
    final id = await host.createRoom(room());
    await expectLater(host.startGame(), status(0));
    expect(host.gameStarted, isFalse);
    expect(await client.listRooms('arena'), hasLength(1));
    final lateGuest = session();
    await expectLater(lateGuest.joinRoom(id), throwsStateError);
    expect(lateGuest.error, contains(NetSession.admissionClosed));
    expect(host.reservedMask, 1);
    await host.startGame();
    expect(host.gameStarted, isTrue);
    expect(await client.listRooms('arena'), isEmpty);
  });

  test('a custom admission rejection frees the seat', () async {
    final host = session(allow: () => false);
    final id = await host.createRoom(room());
    await expectLater(session().joinRoom(id), throwsStateError);
    expect(host.reservedMask, 1);
    expect((await client.listRooms('arena')).single.playerCount, 1);
  });
}

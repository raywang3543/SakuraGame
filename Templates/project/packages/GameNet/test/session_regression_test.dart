import 'package:game_net/game_net.dart';
import 'package:game_net/src/host_room.dart';
import 'package:game_net/src/signaling/room_registry.dart';
import 'package:game_net/src/state_sync.dart';
import 'package:test/test.dart';

final class Counter implements NetSimulation<int>, SnapshotCodec<int> {
  int tick = 0;
  @override
  int save() => tick;
  @override
  void restore(int state) => tick = state;
  @override
  void step(int tick, List<NetInput> inputs) => this.tick = tick;
  @override
  int decode(Object? payload) => payload as int;
  @override
  int encode(int state) => state;
  @override
  String digest(int state) => canonicalDigest(state);
}

void main() {
  final spec = RoomSpec(
    gameId: 'counter',
    mode: SyncMode.state,
    simulationVersion: 1,
  );
  test('late window unblocks scheduling even if the ACK never advanced', () {
    final sync = StateSync(Counter(), spec, 1)..restore(0, 0, 0, 'initial', 0);
    for (int i = 1; i <= 12; i++) {
      expect(sync.schedule(NetInputFrame(i + 2, i, NetInput.neutral)), isTrue);
    }
    expect(sync.pendingInputs, 12);
    expect(sync.apply(14, 0, 14, 'new', 470000), isTrue);
    expect(sync.pendingInputs, 0);
    expect(sync.local, 14);
    expect(sync.schedule(NetInputFrame(17, 13, NetInput.neutral)), isTrue);
  });
  test('only future unacknowledged input is replayed', () {
    final sync = StateSync(Counter(), spec, 1)..restore(0, 0, 0, 'initial', 0);
    for (int i = 1; i <= 5; i++) {
      sync.schedule(NetInputFrame(i + 2, i, NetInput.neutral));
    }
    expect(sync.apply(5, 1, 5, 'next', 170000), isTrue);
    expect(sync.replayedInputs, 2);
    expect(sync.local, 7);
    expect(sync.apply(4, 2, 4, 'stale', 200000), isFalse);
    expect(sync.pendingInputs, 2);
  });
  test(
    'slot masks distinguish active, reserved, resumed and expired guests',
    () {
      final sim = Counter();
      final host = HostRoom(spec, sim, sim, const Duration(seconds: 1));
      const a = (memberId: 'a', generation: 1),
          b = (memberId: 'b', generation: 1);
      const resume = (memberId: 'a', generation: 2);
      expect(host.connectedMask, 1);
      final key = host.attach(a, null, 0).recoveryKey;
      host.attach(b, null, 0);
      expect(host.connectedMask, 7);
      host.disconnect(a, 1);
      expect(host.connectedMask, 5);
      expect(host.reservedMask, 7);
      expect(() => host.attach(resume, 'wrong', 2), throwsFormatException);
      expect(host.attach(resume, key, 3).index, 1);
      expect(host.connectedMask, 7);
      host.disconnect(b, 4, leave: true);
      expect(host.reservedMask, 3);
      host.disconnect(resume, 5);
      host.expire(1000005);
      expect(host.reservedMask, 1);
    },
  );
  test(
    'already-authorized poll exits cleanly and duplicate leave is scoped',
    () async {
      var now = 0;
      final rooms = RoomRegistry(now: () => now);
      final h = rooms.create(spec, 'h');
      final g = rooms.join(h.roomId, 'g', null, null);
      final poll = rooms.events(
        h.roomId,
        g.credential,
        1,
        0,
        const Duration(seconds: 2),
      );
      rooms.removeMember(h.roomId, h.credential, 1, g.memberId, 1);
      expect(await poll, isEmpty);
      void leave(String token, int generation) =>
          rooms.removeMember(h.roomId, token, generation, g.memberId, null);
      leave(g.credential, 1);
      final denied = throwsA(isA<SignalingException>());
      expect(() => leave('wrong', 1), denied);
      expect(() => leave(g.credential, 2), denied);
      await expectLater(
        rooms.events(h.roomId, g.credential, 1, 0, Duration.zero),
        denied,
      );
      now = 5000000;
      expect(() => leave(g.credential, 1), denied);
    },
  );

  test(
    'a previous poll never receives a new generation or expired room',
    () async {
      var now = 0;
      final rooms = RoomRegistry(now: () => now);
      final h = rooms.create(spec, 'h');
      final g = rooms.join(h.roomId, 'g', null, null);
      Future<List<SignalEvent>> poll(RoomMembership member) => rooms.events(
        h.roomId,
        member.credential,
        member.generation,
        0,
        const Duration(seconds: 2),
      );
      final previous = poll(g);
      final resumed = rooms.join(h.roomId, 'resume', g.credential, 1);
      expect(await previous, isEmpty);
      await expectLater(poll(g), throwsA(isA<SignalingException>()));
      final current = poll(resumed);
      now = rooms.lease.inMicroseconds;
      rooms.sweep();
      expect(await current, isEmpty);
      await expectLater(poll(resumed), throwsA(isA<SignalingException>()));
    },
  );

  test(
    'only both opted-in members may bind once in the current generation',
    () {
      final rooms = RoomRegistry();
      final host = rooms.create(spec, 'host', relay: true);
      final id = host.roomId;
      final a = rooms.join(id, 'a', null, null, relay: true);
      final b = rooms.join(id, 'b', null, null);
      final other = rooms.create(spec, 'other', relay: true);
      final denied = throwsA(isA<SignalingException>());
      void select(String token, RoomMembership guest) => rooms.selectTransport(
        id,
        token,
        1,
        guest.memberId,
        1,
        viaRelay: true,
      );
      expect(() => select(a.credential, a), denied);
      expect(() => select(host.credential, b), denied);
      select(host.credential, a);
      expect(
        () => rooms.selectTransport(
          id,
          host.credential,
          1,
          a.memberId,
          1,
          viaRelay: false,
        ),
        denied,
      );
      void bind(String token) => rooms.bindRelay(id, a.memberId, 1, token, 1);
      expect(() => bind(other.credential), denied);
      expect(() => bind(b.credential), denied);
      bind(host.credential);
      expect(() => bind(host.credential), denied);
      bind(a.credential);
      expect(rooms.relayActive(id, a.memberId, 1), isTrue);
      rooms.join(id, 'resume', a.credential, 1, relay: true);
      expect(rooms.relayActive(id, a.memberId, 1), isFalse);
      expect(() => bind(host.credential), denied);
      expect(() => select(host.credential, a), denied);
    },
  );
}

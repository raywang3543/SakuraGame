import 'dart:async';

import 'frame_sync.dart';
import 'guest_sync.dart';
import 'host_room.dart';
import 'network_config.dart';
import 'protocol.dart';
import 'session_link.dart';
import 'signaling/client.dart';
import 'signaling/messages.dart';
import 'simulation.dart';
import 'signaling/session_signaling.dart';
import 'tick_clock.dart';
import 'transport.dart';

enum NetStatus {
  idle,
  creating,
  joining,
  connecting,
  active,
  reconnecting,
  ended,
  failed,
  closed,
}

typedef NetConfirmation = ({
  int tick,
  int sequence,
  String digest,
  bool checkpoint,
});

typedef PeerDiagnostics = ({
  String memberId,
  int generation,
  bool open,
  String? localIce,
  String? remoteIce,
});

final class NetStats {
  const NetStats({
    required this.tick,
    required this.confirmedTick,
    required this.confirmedSequence,
    this.activePredictionWindow = 0,
    this.activeInputLead = 0,
    required this.digest,
    required this.peers,
    required this.pendingInputs,
    required this.replayedInputs,
    required this.rollbackCount,
    required this.lastRollbackTick,
    required this.lastDesyncTick,
    required this.lastCheckpointTick,
    required this.snapshotAge,
    required this.droppedClockTicks,
    required this.lastInput,
    required this.lastEventId,
  });

  final int tick,
      confirmedTick,
      confirmedSequence,
      pendingInputs,
      replayedInputs;
  final int rollbackCount, droppedClockTicks;

  /// Current guest scheduling limits in ticks. Both are zero on the host.
  final int activePredictionWindow, activeInputLead;
  final int? lastRollbackTick, lastDesyncTick, lastCheckpointTick;
  final String digest;
  final List<PeerDiagnostics> peers;
  final Duration? snapshotAge;
  final NetInputFrame? lastInput;
  final String? lastEventId;
}

/// Owns one game's lifetime. Create a fresh session for another room.
final class NetSession<S> {
  NetSession({
    required this.gameId,
    required this.simulationVersion,
    this.protocolVersion = 1,
    required this.signaling,
    required this.peers,
    required this.simulation,
    required this.codec,
    this.allowNewGuest,
    this.reconnectGrace = GameNetConfig.reconnectGrace,
    this.handshakeTimeout = GameNetConfig.handshakeTimeout,
    this.heartbeatInterval = GameNetConfig.heartbeatInterval,
    this.peerTimeout = GameNetConfig.peerTimeout,
  }) {
    if (handshakeTimeout <= GameNetConfig.directConnectTimeout) {
      throw ArgumentError.value(
        handshakeTimeout,
        'handshakeTimeout',
        'Must exceed the direct connection timeout',
      );
    }
  }

  /// Host-only admission policy. A returning reserved guest still has to
  /// authenticate its recovery key and generation in HostRoom.attach.
  final bool Function()? allowNewGuest;
  static const admissionClosed = 'Room admission closed';

  /// Bit zero is the host. These read-only masks are zero on guests.
  int get connectedMask => _host?.connectedMask ?? 0;
  int get reservedMask => _host?.reservedMask ?? 0;
  final String gameId;
  final int protocolVersion, simulationVersion;
  final SignalingClient signaling;
  final NetPeerFactory peers;
  final NetSimulation<S> simulation;
  final SnapshotCodec<S> codec;
  final Duration reconnectGrace,
      handshakeTimeout,
      heartbeatInterval,
      peerTimeout;

  final _time = Stopwatch()..start();
  final _input = InputAccumulator();
  final _statusChanges = StreamController<NetStatus>.broadcast();
  final _events = StreamController<String>.broadcast();
  final _confirmations = StreamController<NetConfirmation>.broadcast();
  final _links = <GuestConnection, SessionLink>{};
  final _eventIds = <String, int>{};
  late final _registration = SessionSignaling(signaling);
  RoomMembership? get _membership => _registration.member;
  NetStatus _status = NetStatus.idle;
  HostRoom<S>? _host;
  GuestSync<S>? _guest;
  TickClock? _clock;
  Timer? _timer;
  Future<void>? _closing;
  Completer<void>? _firstJoin;
  SessionLink? _upstream;
  NetInputFrame? _hostInput;
  String? _memberRecoveryKey, _error, _lastEventId;
  int? _slot, _recoveryDeadline;
  int _nextRecovery = 0, _nextCheckpoint = 0;
  bool _peerEnded = false;
  bool _paused = false, _stopping = false;
  bool _admissionLocked = false, _gameStarted = false;
  Future<void>? _starting;

  /// True after the server has locked the roster and the host has announced it.
  bool get gameStarted => _gameStarted;

  NetStatus get status => _status;
  Stream<NetStatus> get statusChanges => _statusChanges.stream;
  Stream<String> get committedEvents => _events.stream;
  Stream<NetConfirmation> get confirmations => _confirmations.stream;
  String? get roomId => _membership?.roomId;
  RoomSpec? get roomSpec => _membership?.spec;
  int? get slot => _slot;
  bool get isHost => _membership?.isHost ?? false;
  String? get error => _error;
  String? get signalingError => _registration.error;
  int get confirmedTick => _host?.tick ?? _guest?.confirmedTick ?? 0;
  int get _now => _time.elapsedMicroseconds;

  NetStats get stats => NetStats(
    tick: _host?.tick ?? _guest?.tick ?? 0,
    confirmedTick: confirmedTick,
    confirmedSequence: _guest?.confirmedSequence ?? _hostInput?.sequence ?? 0,
    activePredictionWindow: _guest?.activePredictionWindow ?? 0,
    activeInputLead: _guest?.activeInputLead ?? 0,
    digest: _host?.digest ?? _guest?.digest ?? '',
    peers: List.unmodifiable(
      _links.values.map(
        (link) => (
          memberId: link.key.memberId,
          generation: link.key.generation,
          open: link.open,
          localIce: link.localIce,
          remoteIce: link.remoteIce,
        ),
      ),
    ),
    pendingInputs: _guest?.pendingInputs ?? 0,
    replayedInputs: _guest?.replayedInputs ?? 0,
    rollbackCount: _guest?.rollbackCount ?? 0,
    lastRollbackTick: _guest?.lastRollbackTick,
    lastDesyncTick: _guest?.lastDesyncTick,
    lastCheckpointTick: _guest?.lastCheckpoint,
    snapshotAge: _guest?.snapshotAge(_now),
    droppedClockTicks: _clock?.droppedTicks ?? 0,
    lastInput: _guest?.lastInput ?? _hostInput,
    lastEventId: _lastEventId,
  );

  /// Discover compatible public rooms without committing to a session.
  Future<List<RoomListing>> listRooms() async {
    final rooms = await signaling.listRooms(gameId);
    return rooms.where((room) => _compatible(room.spec)).toList();
  }

  /// Close admission permanently. Retrying after a lost response is safe.
  /// The network clock already runs while players are in the lobby.
  Future<void> startGame() async {
    final host = _host;
    if (host == null || status != NetStatus.active) {
      throw StateError('Only an active host can start the game');
    }
    if (_gameStarted) return;
    // Stop pending handshakes before the HTTP round trip. A timeout may mean
    // the server has already committed, so never reopen admission on error.
    _admissionLocked = true;
    try {
      await (_starting ??= signaling.startGame(
        _membership!,
        guestIds: host.guestIds,
      ));
      if (_stopping) throw StateError('Session closed');
      if (_gameStarted) return;
      _gameStarted = true;
      for (final link in _links.values) {
        if (link.ready) link.send(PacketType.started, {});
      }
    } finally {
      _starting = null;
    }
  }

  Future<String> createRoom(RoomSpec spec) async {
    _requireIdle();
    _checkCompatibility(spec);
    _setStatus(NetStatus.creating);
    try {
      final member = await _registration.create(spec);
      if (_stopping) throw StateError('Session closed');
      _host = HostRoom(spec, simulation, codec, reconnectGrace);
      _slot = 0;
      _startClock();
      _registration.listen(_handleSignalEvent, heartbeatInterval);
      _setStatus(NetStatus.active);
      return member.roomId;
    } catch (error) {
      _finish(NetStatus.failed, error.toString());
      rethrow;
    }
  }

  Future<void> joinRoom(String roomId) async {
    _requireIdle();
    _setStatus(NetStatus.joining);
    try {
      final member = await _registration.join(roomId);
      if (_stopping) throw StateError('Session closed');
      _checkCompatibility(member.spec);
      final first = _firstJoin = Completer<void>();
      _setStatus(NetStatus.connecting);
      _beginGuest(member);
      await first.future;
      if (status != NetStatus.active) {
        throw StateError(_error ?? 'Room closed before the handshake');
      }
    } catch (error) {
      _finish(NetStatus.failed, error.toString());
      rethrow;
    } finally {
      _firstJoin = null;
    }
  }

  void submitInput(NetInput input) {
    if (!_paused && status == NetStatus.active) _input.add(input);
  }

  void pauseInput() {
    if (_paused) return;
    _paused = true;
    _discardLocalInput();
    final link = _upstream;
    if (link?.ready ?? false) link!.send(PacketType.neutral, {});
  }

  void resume() => _paused = false;

  /// Replace the guest connection and recover its slot. A transport failure
  /// runs the same procedure automatically.
  void reconnect() {
    final link = _upstream;
    if (link != null && link.ready && !isHost) {
      _drop(link, 'Reopening peer connection');
    }
  }

  NetPresentation<S>? samplePresentation() {
    final host = _host;
    if (host == null) return _guest?.sample(_now);
    return NetPresentation.single(host.state, confirmedTick);
  }

  Future<void> close() => _shutdown(NetStatus.closed);

  Future<void> _shutdown(NetStatus terminal) {
    if (_closing case final closing?) return closing;
    _stopping = true;
    _setStatus(terminal);
    _firstJoin?.completeIfPending();
    _timer?.cancel();
    _clock = null;
    final closingLinks = _links.values.toList();
    _links.clear();
    _upstream = null;
    _discardLocalInput();
    _host = null;
    _guest = null;
    _eventIds.clear();
    final completion = Completer<void>();
    _closing = completion.future;
    unawaited(() async {
      try {
        await Future.wait([
          for (final link in closingLinks) _finishLink(link, terminal),
          _registration.unregister(peerEnded: _peerEnded),
        ]);
      } finally {
        signaling.close();
        unawaited(_statusChanges.close());
        unawaited(_events.close());
        unawaited(_confirmations.close());
        completion.complete();
      }
    }());
    return completion.future;
  }

  Future<void> _finishLink(SessionLink link, NetStatus terminal) async {
    if (link.ready && terminal == NetStatus.closed) {
      await link
          .trySend(isHost ? PacketType.ended : PacketType.leave, {})
          .timeout(const Duration(milliseconds: 500), onTimeout: () => false);
    }
    await link.close().timeout(const Duration(seconds: 2), onTimeout: () {});
  }

  void _beginGuest(RoomMembership member) {
    _upstream = _newLink((
      memberId: member.hostId,
      generation: member.generation,
    ));
    _registration.listen(_handleSignalEvent, heartbeatInterval);
    _ensureTimer();
  }

  SessionLink _newLink(GuestConnection key) {
    final member = _membership!;
    final link = SessionLink(key, member, signaling, () => _now, _drop);
    _links[key] = link;
    unawaited(
      link.connect(
        peers: peers,
        handshakeTimeout: handshakeTimeout,
        onMessage: (message) => _read(link, message),
        onOpen: () {
          if (!_owns(link) || member.isHost) return;
          link.send(PacketType.hello, {
            'memberId': member.memberId,
            'spec': member.spec.toJson(),
            'recovery': _memberRecoveryKey,
          });
        },
      ),
    );
    return link;
  }

  void _handleSignalEvent(RoomMembership member, SignalEvent event) {
    final key = (memberId: event.peerId, generation: event.generation);
    if (member.isHost && event.left) {
      _host?.releaseMember(event.peerId);
      for (final link
          in _links.values
              .where((link) => link.key.memberId == event.peerId)
              .toList()) {
        _drop(link, 'Guest left', unregister: false);
      }
      return;
    }
    if (member.isHost && event.signal == null) {
      final obsolete = _links.values
          .where(
            (link) =>
                link.key.memberId == key.memberId &&
                link.key.generation < key.generation &&
                !link.ready,
          )
          .toList();
      for (final link in obsolete) {
        _drop(link, 'Superseded negotiation', unregister: false);
      }
      if (!_links.containsKey(key)) _newLink(key);
      return;
    }
    _links[key]?.negotiate(event);
  }

  void _read(SessionLink link, String data) {
    if (!_owns(link) || _expireRecovery(_now)) return;
    try {
      final packet = Packet.decode(
        data,
        roomId!,
        link.key.generation,
        protocolVersion,
      );
      if (isHost) {
        _readGuest(link, packet);
      } else {
        _readHost(link, packet);
      }
      link.received();
    } on FormatException catch (error) {
      if (!link.ready) {
        if (isHost) {
          unawaited(_reject(link, error.message));
        } else {
          _drop(link, error.message);
        }
      }
    } catch (error) {
      _finish(NetStatus.failed, 'Simulation failed: $error');
    }
  }

  void _readGuest(SessionLink link, Packet packet) {
    final host = _host!;
    final body = packet.body;
    if (!link.ready) {
      if (packet.type != PacketType.hello ||
          body['memberId'] != link.key.memberId ||
          !host.spec.matches(RoomSpec.fromJson(readObject(body['spec'])))) {
        throw const FormatException('Incompatible game handshake');
      }
      final token = body['recovery'];
      if (host.slotFor(link.key.memberId) == null &&
          (_admissionLocked || allowNewGuest?.call() == false)) {
        throw const FormatException(admissionClosed);
      }
      final slot = host.attach(
        link.key,
        token == null ? null : readId(token, 'recovery key'),
        _now,
      );
      final other = _links.values
          .where(
            (candidate) =>
                candidate != link &&
                candidate.key.memberId == link.key.memberId,
          )
          .toList();
      link.accept(slot);
      link.send(PacketType.welcome, {
        ...host.snapshot(slot, checkpoint: true),
        'slot': slot.index,
        'recovery': slot.recoveryKey,
        'started': _gameStarted,
        'spec': host.spec.toJson(),
      });
      for (final old in other) {
        _drop(old, 'Replaced by a new connection', unregister: false);
      }
      return;
    }

    final slot = link.guest!;
    if (slot.generation != link.key.generation) return;
    switch (packet.type) {
      case PacketType.input:
        host.accept(slot, NetInputFrame.fromJson(body));
      case PacketType.neutral:
        host.neutralize(slot);
      case PacketType.checkpointRequest:
        if (link.allowCheckpoint()) {
          link.send(
            PacketType.checkpoint,
            host.snapshot(slot, checkpoint: true),
          );
        }
      case PacketType.ping:
        link.send(PacketType.pong, {});
      case PacketType.pong:
        break;
      case PacketType.leave:
        _drop(link, 'Guest left', leave: true);
      default:
        throw const FormatException('Unexpected guest message');
    }
  }

  void _readHost(SessionLink link, Packet packet) {
    final body = packet.body;
    if (packet.type == PacketType.ended || packet.type == PacketType.reject) {
      final reason = packet.type == PacketType.ended
          ? 'Host closed the room'
          : readString(body['reason'], 'rejection', max: 512);
      _peerEnded = true;
      _finish(
        packet.type == PacketType.ended ? NetStatus.ended : NetStatus.failed,
        reason,
      );
      return;
    }
    if (!link.ready) {
      if (packet.type != PacketType.welcome ||
          !roomSpec!.matches(RoomSpec.fromJson(readObject(body['spec'])))) {
        throw const FormatException('Incompatible host handshake');
      }
      final index = readInt(
        body['slot'],
        'slot',
        min: 1,
        max: roomSpec!.maxPlayers - 1,
      );
      final recovery = readId(body['recovery'], 'recovery key');
      if (_slot != null && (_slot != index || _memberRecoveryKey != recovery)) {
        throw const FormatException('Host changed the recovery slot or key');
      }
      _applyCheckpoint(body, index, welcome: true);
      _guest!.observeRoundTrip(link.takeRoundTrip());
      _slot = index;
      _memberRecoveryKey = recovery;
      _gameStarted = body['started'] == true;
      link.accept();
      _recoveryDeadline = null;
      _error = null;
      _setStatus(NetStatus.active);
      _firstJoin?.completeIfPending();
      return;
    }

    switch (packet.type) {
      case PacketType.started:
        _gameStarted = true;
      case PacketType.frame:
        final guest = _guest!;
        final events = guest.confirmFrame(body);
        if (guest.recovering) {
          _requestCheckpoint(link);
        } else if (events != null) {
          _commit(guest.confirmedTick, events);
          _confirmGuest(guest);
        }
      case PacketType.snapshot:
        final guest = _guest!;
        if (guest.applySnapshot(body, _now)) _confirmGuest(guest);
      case PacketType.checkpoint:
        _applyCheckpoint(body, _slot!);
      case PacketType.ping:
        link.send(PacketType.pong, {});
      case PacketType.pong:
        _guest!.observeRoundTrip(link.takeRoundTrip());
      default:
        throw const FormatException('Unexpected host message');
    }
  }

  void _applyCheckpoint(JsonObject body, int slot, {bool welcome = false}) {
    final guest = _guest ?? GuestSync(roomSpec!, slot, simulation, codec);
    if (!guest.restore(body, _now, welcome: welcome)) {
      if (welcome) throw const FormatException('Host sent an old checkpoint');
      return;
    }
    _guest = guest;
    _confirmGuest(guest, checkpoint: true);
    _startClock();
  }

  void _confirmGuest(GuestSync<S> guest, {bool checkpoint = false}) {
    _publishConfirmation(
      guest.confirmedTick,
      guest.digest,
      guest.confirmedSequence,
      checkpoint: checkpoint,
    );
  }

  void _startClock() {
    final settings = roomSpec!.ticks;
    _clock = TickClock(settings.rate, settings.maxCatchUp, _now);
    _ensureTimer();
  }

  void _ensureTimer() {
    _timer ??= Timer.periodic(
      const Duration(milliseconds: 8),
      (_) => _update(),
    );
  }

  void _update() {
    if (_stopping) return;
    try {
      final now = _now;
      if (_expireRecovery(now)) return;
      for (final link in _links.values.toList()) {
        link.maintain(now, peerTimeout);
      }
      if (status == NetStatus.reconnecting &&
          _upstream == null &&
          now >= _nextRecovery) {
        _nextRecovery = maxCounter * Duration.microsecondsPerSecond;
        unawaited(_recover());
      }
      final host = _host;
      if (host != null) {
        for (final memberId in host.expire(now)) {
          unawaited(_registration.removeGuest(memberId));
        }
      }
      if (status != NetStatus.active) return;
      final steps = _clock!.advance(now);
      for (var i = 0; i < steps; i++) {
        if (host != null) {
          _hostTick(host);
        } else {
          _guestStep();
        }
      }
    } catch (error) {
      _finish(NetStatus.failed, 'Network tick failed: $error');
    }
  }

  void _hostTick(HostRoom<S> host) {
    final input = _hostInput = host.addLocal(
      _input.take(),
      (_hostInput?.sequence ?? 0) + 1,
    );
    final confirmed = host.step();
    _commit(confirmed.tick, readStepEvents(simulation));
    _publishConfirmation(confirmed.tick, confirmed.digest, input.sequence);
    final frameRoom = host.spec.mode == SyncMode.frame;
    if (!frameRoom && confirmed.tick % host.spec.ticks.snapshotInterval != 0) {
      return;
    }
    if (_links.isEmpty) return;
    final inputs = frameRoom
        ? confirmed.inputs.map((input) => input.toJson()).toList()
        : null;
    final snapshot = frameRoom ? null : codec.encode(confirmed.state);
    for (final link in _links.values.toList()) {
      final slot = link.guest;
      if (slot == null || slot.generation != link.key.generation) continue;
      link.send(frameRoom ? PacketType.frame : PacketType.snapshot, {
        'tick': confirmed.tick,
        'digest': confirmed.digest,
        'ack': slot.acknowledged,
        if (frameRoom) 'inputs': inputs else 'state': snapshot,
      });
    }
  }

  void _guestStep() {
    final link = _upstream;
    if (link == null || !link.ready) return;
    final guest = _guest!;
    if (guest.recovering) {
      _requestCheckpoint(link);
      return;
    }
    final frame = guest.schedule(_input);
    if (frame != null) link.send(PacketType.input, frame.toJson());
  }

  void _requestCheckpoint(SessionLink link) {
    if (_now < _nextCheckpoint) return;
    _nextCheckpoint = _now + Duration.microsecondsPerSecond;
    link.send(PacketType.checkpointRequest, {});
  }

  void _publishConfirmation(
    int tick,
    String digest,
    int sequence, {
    bool checkpoint = false,
  }) {
    if (_confirmations.hasListener) {
      _confirmations.add((
        tick: tick,
        digest: digest,
        sequence: sequence,
        checkpoint: checkpoint,
      ));
    }
  }

  void _commit(int tick, List<String> ids) {
    if (_eventIds.isNotEmpty) {
      final cutoff = tick - roomSpec!.ticks.history;
      _eventIds.removeWhere((_, at) => at < cutoff);
    }
    for (final id in ids) {
      if (_eventIds.containsKey(id)) continue;
      _eventIds[id] = tick;
      _lastEventId = id;
      _events.add(id);
    }
  }

  void _discardLocalInput() {
    _input.clear();
    _guest?.clearLocal();
  }

  // One deadline covers backoff, HTTP retries, transport and welcome.
  // Recheck at async boundaries even if the periodic timer was throttled.
  bool _expireRecovery(int now) {
    final deadline = _recoveryDeadline;
    if (deadline == null || now < deadline) return false;
    _finish(NetStatus.ended, 'Host offline or recovery period expired');
    return true;
  }

  Future<void> _recover() async {
    final now = _now;
    if (_stopping || _expireRecovery(now)) return;
    try {
      final remaining = Duration(microseconds: _recoveryDeadline! - now);
      final restored = await _registration.resume(remaining);
      if (_stopping || _expireRecovery(_now)) return;
      _beginGuest(restored);
    } catch (error) {
      if (_stopping || _expireRecovery(_now)) return;
      if (error is SignalingException && !error.transient) {
        _finish(
          NetStatus.ended,
          error.status == 404
              ? 'Host offline or room expired'
              : error.toString(),
        );
      } else {
        _error = error.toString();
        _nextRecovery = _now + const Duration(milliseconds: 650).inMicroseconds;
      }
    }
  }

  Future<void> _reject(SessionLink link, String reason) async {
    await link.trySend(PacketType.reject, {'reason': reason});
    _drop(link, reason);
  }

  void _drop(
    SessionLink link,
    String reason, {
    bool leave = false,
    bool unregister = true,
  }) {
    if (!_owns(link)) return;
    _links.remove(link.key);
    unawaited(link.close());
    if (isHost) {
      _host?.disconnect(link.key, _now, leave: leave);
      if (unregister && (leave || _host?.slotFor(link.key.memberId) == null)) {
        unawaited(
          _registration.removeGuest(link.key.memberId, link.key.generation),
        );
      }
      return;
    }
    _upstream = null;
    _discardLocalInput();
    if (_memberRecoveryKey == null) {
      _finish(NetStatus.failed, reason);
      return;
    }
    _error = reason;
    _recoveryDeadline ??= _now + reconnectGrace.inMicroseconds;
    _nextRecovery = _now + const Duration(milliseconds: 350).inMicroseconds;
    _setStatus(NetStatus.reconnecting);
  }

  bool _owns(SessionLink link) =>
      !_stopping && identical(_links[link.key], link);

  void _requireIdle() {
    if (status != NetStatus.idle) {
      throw StateError('Create a new session for another room');
    }
  }

  bool _compatible(RoomSpec spec) =>
      gameId == spec.gameId &&
      protocolVersion == spec.protocolVersion &&
      simulationVersion == spec.simulationVersion;

  void _checkCompatibility(RoomSpec spec) {
    if (!_compatible(spec)) {
      throw const FormatException(
        'Incompatible game, protocol or simulation version',
      );
    }
  }

  void _finish(NetStatus terminal, String reason) {
    if (_stopping) return;
    _error = reason;
    unawaited(_shutdown(terminal));
  }

  void _setStatus(NetStatus status) {
    if (_status == status) return;
    _status = status;
    _statusChanges.add(status);
  }
}

extension on Completer<void> {
  void completeIfPending() {
    if (!isCompleted) complete();
  }
}

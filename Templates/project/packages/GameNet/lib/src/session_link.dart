import 'dart:async';

import 'host_room.dart';
import 'protocol.dart';
import 'relay_peer.dart';
import 'signaling/client.dart';
import 'signaling/messages.dart';
import 'transport.dart';

/// One connection generation. Async work never consults a newer membership.
final class SessionLink {
  SessionLink(
    this.key,
    this._member,
    this._signaling,
    this._now,
    this._onFailure,
  ) : _lastReceived = _now();

  final GuestConnection key;
  final RoomMembership _member;
  final SignalingClient _signaling;
  final int Function() _now;
  final void Function(SessionLink, String) _onFailure;
  late final Future<NetPeer> _peer;
  NetTransport? _channel;
  StreamSubscription<String>? _subscription;
  Timer? _deadline;
  GuestSlot? _guest;
  bool _ready = false, _inspecting = false, _closed = false;
  int? _probeSentAt;
  int _lastReceived, _nextPing = 0, _nextCheckpoint = 0;
  String? _localIce, _remoteIce;
  Future<void> _incoming = Future.value(), _outgoing = Future.value();

  GuestSlot? get guest => _guest;
  bool get ready => _ready;
  bool get open => _channel != null;
  String? get localIce => _localIce;
  String? get remoteIce => _remoteIce;

  void accept([GuestSlot? slot]) {
    _guest = slot;
    _ready = true;
    _deadline?.cancel();
  }

  void _fail(String reason) {
    if (!_closed) _onFailure(this, reason);
  }

  Future<void> connect({
    required NetPeerFactory peers,
    required Duration handshakeTimeout,
    required Duration? relayAfter,
    required void Function() onOpen,
    required void Function(String) onMessage,
  }) async {
    _deadline = Timer(
      handshakeTimeout,
      () => _fail('Connection or game handshake timed out'),
    );
    _peer = Future.sync(() {
      if (relayAfter != null) {
        return RelayPeer(
          direct: peers,
          signaling: _signaling,
          member: _member,
          guestId: _member.isHost ? key.memberId : _member.memberId,
          generation: key.generation,
          relayAfter: relayAfter,
          onSignal: _queueOutgoing,
        );
      }
      return peers.create(initiator: _member.isHost, onSignal: _queueOutgoing);
    });
    try {
      final peer = await _peer;
      if (_closed) return;
      final channel = await peer.opened;
      if (_closed) return;
      _channel = channel;
      _lastReceived = _now();
      if (!_member.isHost) _probeSentAt = _lastReceived; // hello → welcome
      _subscription = channel.messages.listen(
        (message) {
          if (!_closed) onMessage(message);
        },
        onError: (Object error) => _fail('DataChannel error: $error'),
        onDone: () => _fail('DataChannel closed'),
      );
      unawaited(_inspectCandidates());
      onOpen();
    } catch (error) {
      _fail('Peer connection failed: $error');
    }
  }

  void _queueOutgoing(PeerSignal signal) {
    _outgoing = _outgoing.then((_) async {
      if (_closed) return;
      try {
        await _signaling.sendSignal(
          _member,
          key.memberId,
          key.generation,
          signal,
        );
      } catch (error) {
        if (ready && error is SignalingException) return;
        _fail('Cannot exchange WebRTC signaling: $error');
      }
    });
  }

  void negotiate(SignalEvent event) {
    // Relay selection must bypass stalled RTC operations in the signal queue.
    if (!_member.isHost && event.viaRelay != null) {
      unawaited(
        _peer.then<void>((peer) {
          if (!_closed && peer is RelayPeer) peer.select(event.viaRelay!);
        }, onError: (Object _) {}),
      );
      return;
    }
    final signal = event.signal;
    if (signal == null) return;
    _incoming = _incoming.then((_) async {
      if (_closed) return;
      try {
        final peer = await _peer;
        if (!_closed) await peer.receiveSignal(signal);
      } catch (error) {
        _fail('WebRTC negotiation failed: $error');
      }
    });
  }

  void received() => _lastReceived = _now();

  int? takeRoundTrip() {
    final start = _probeSentAt;
    _probeSentAt = null;
    return start == null ? null : _now() - start;
  }

  void maintain(int now, Duration peerTimeout) {
    if (!ready || _closed) return;
    if (now - _lastReceived >= peerTimeout.inMicroseconds) {
      _fail('Peer stopped responding');
      return;
    }
    // There is no ping identifier on the ordered channel. Keep at most
    // one guest probe in flight so a slow pong cannot match a later ping.
    if (now < _nextPing || _probeSentAt != null) return;
    if (!_member.isHost) _probeSentAt = now;
    _nextPing = now + Duration.microsecondsPerSecond;
    send(PacketType.ping, {});
    if (_localIce == null || _remoteIce == null) {
      unawaited(_inspectCandidates());
    }
  }

  bool allowCheckpoint() {
    final now = _now();
    if (now < _nextCheckpoint) return false;
    _nextCheckpoint = now + const Duration(milliseconds: 250).inMicroseconds;
    return true;
  }

  Future<void> _inspectCandidates() async {
    if (_inspecting) return;
    _inspecting = true;
    try {
      final candidates = await (await _peer).selectedCandidates();
      if (_closed) return;
      _localIce = candidates.local;
      _remoteIce = candidates.remote;
    } catch (_) {
      // Diagnostics may be unavailable during ICE selection or shutdown.
    } finally {
      _inspecting = false;
    }
  }

  void send(PacketType type, JsonObject body) {
    unawaited(
      trySend(type, body).then((success) {
        if (!success) _fail('DataChannel send failed');
      }),
    );
  }

  Future<bool> trySend(PacketType type, JsonObject body) async {
    try {
      final channel = _channel;
      if (_closed || channel == null) return false;
      await channel.send(
        Packet(
          type,
          body,
        ).encode(_member.roomId, key.generation, _member.spec.protocolVersion),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _deadline?.cancel();
    try {
      await _subscription?.cancel();
    } catch (_) {
      // A failed stream must not prevent disposal of its peer.
    }
    try {
      await (await _peer).close();
    } catch (_) {
      // Factory or transport already failed.
    }
  }
}

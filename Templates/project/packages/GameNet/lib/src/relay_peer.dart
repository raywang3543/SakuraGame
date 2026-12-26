import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import 'network_config.dart';
import 'protocol.dart';
import 'signaling/client.dart';
import 'signaling/messages.dart';
import 'transport.dart';

/// Each connection starts with WebRTC and falls back to WebSocket.
/// The host commits one path before the game handshake. A later disconnect
/// goes through normal session recovery with a fresh connection generation.
final class RelayPeer implements NetPeer {
  RelayPeer({
    required NetPeerFactory direct,
    required this.signaling,
    required this.member,
    required this.guestId,
    required this.generation,
    required void Function(PeerSignal) onSignal,
  }) {
    if (member.isHost) {
      _deadline = Timer(GameNetConfig.directConnectTimeout, () => select(true));
    }
    _peer = Future.sync(
      () => direct.create(
        initiator: member.isHost,
        onSignal: (signal) {
          if (!_closed && _relay != true) onSignal(signal);
        },
      ),
    );
    unawaited(_watchDirect());
  }

  final SignalingClient signaling;
  final RoomMembership member;
  final String guestId;
  final int generation;
  late final Future<NetPeer> _peer;
  late final _directOpened = _peer.then((peer) => peer.opened);
  NetTransport? _directChannel;
  final _open = Completer<NetTransport>();
  Timer? _deadline;
  bool? _relay;
  bool _closed = false;
  _RelayTransport? _wire;
  Future<void>? _closingDirect;

  @override
  Future<NetTransport> get opened => _open.future;

  Future<void> _watchDirect() async {
    try {
      _directChannel = await _directOpened;
      if (member.isHost) select(false);
    } catch (_) {
      if (member.isHost) select(true);
    }
  }

  void select(bool viaRelay) {
    if (_closed || _relay != null) return;
    _relay = viaRelay;
    _deadline?.cancel();
    unawaited(_connect(viaRelay));
  }

  Future<void> _connect(bool viaRelay) async {
    try {
      if (member.isHost) {
        await signaling.selectTransport(
          member,
          guestId,
          generation,
          viaRelay: viaRelay,
        );
      }
      if (_closed) return;
      final NetTransport transport;
      if (viaRelay) {
        unawaited(_closeDirect());
        final wire = _wire = _RelayTransport(signaling.relayUri);
        await wire.pair(member, guestId, generation);
        transport = wire;
      } else {
        // The host's choice can reach a guest before its channel opens.
        transport = _directChannel ?? await _directOpened;
      }
      if (!_closed) _open.complete(transport);
    } catch (error, stack) {
      if (!_closed) _open.completeError(error, stack);
    }
  }

  @override
  Future<void> receiveSignal(PeerSignal signal) async {
    if (_closed || _relay == true) return;
    try {
      final direct = await _peer;
      if (!_closed && _relay != true) await direct.receiveSignal(signal);
    } catch (_) {
      if (_closed || _relay == true) return;
      if (_relay == false) rethrow;
      if (member.isHost) select(true);
      // A guest waits for the host's single decision, bounded by NetSession.
    }
  }

  @override
  Future<({String? local, String? remote})> selectedCandidates() async {
    if (_relay == true) return (local: 'websocket', remote: 'websocket');
    return (await _peer).selectedCandidates();
  }

  Future<void> _closeDirect() => _closingDirect ??= _release();
  Future<void> _release() async {
    try {
      await (await _peer).close();
    } catch (_) {
      // Creation may already have failed.
    }
  }

  @override
  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _deadline?.cancel();
    if (!_open.isCompleted) _open.completeError(StateError('Peer closed'));
    await _wire?.close();
    // A factory can be stuck in platform initialization. Clean it up as
    // soon as it resolves without holding up the selected relay on exit.
    if (_relay == true) {
      unawaited(_closeDirect());
    } else {
      await _closeDirect();
    }
  }
}

final class _RelayTransport implements NetTransport {
  _RelayTransport(Uri uri) : _channel = WebSocketChannel.connect(uri);
  final WebSocketChannel _channel;
  final _paired = Completer<void>();
  late final _messages = StreamController<String>(
    onListen: () => _listening = true,
  );
  bool _listening = false;
  int _buffered = 0;

  Future<void> pair(
    RoomMembership member,
    String guestId,
    int generation,
  ) async {
    // Attach both handlers before waiting for the connection. Some backends
    // report failed handshakes on both the stream and the ready future.
    _channel.stream.listen(
      _read,
      onDone: close,
      onError: (Object _) => close(),
    );
    unawaited(_authenticate(member, guestId, generation));
    return _paired.future;
  }

  Future<void> _authenticate(
    RoomMembership member,
    String guestId,
    int generation,
  ) async {
    try {
      await _channel.ready;
      if (_messages.isClosed) return;
      _channel.sink.add(
        jsonEncode({
          'roomId': member.roomId,
          'guestId': guestId,
          'generation': generation,
          'credential': member.credential,
          'senderGeneration': member.generation,
        }),
      );
    } catch (_) {
      await close();
    }
  }

  void _read(Object? data) {
    if (_messages.isClosed) return;
    if (!_paired.isCompleted) {
      if (data == 'paired') {
        _paired.complete();
      } else {
        unawaited(close());
      }
      return;
    }
    if (data is! String ||
        data.length > maxPacketBytes ||
        utf8.encode(data).length > maxPacketBytes ||
        (!_listening && ++_buffered > 32)) {
      unawaited(close());
      return;
    }
    _messages.add(data);
  }

  @override
  Stream<String> get messages => _messages.stream;

  @override
  Future<void> send(String message) async {
    if (_messages.isClosed) throw StateError('Relay closed');
    if (message.length > maxPacketBytes ||
        utf8.encode(message).length > maxPacketBytes) {
      throw const FormatException('Packet exceeds 64 KiB');
    }
    _channel.sink.add(message);
  }

  @override
  Future<void> close() async {
    if (_messages.isClosed) return;
    unawaited(_messages.close());
    if (!_paired.isCompleted) {
      _paired.completeError(StateError('Relay pairing failed'));
    }
    try {
      await _channel.sink.close();
    } catch (_) {
      // The server or platform may already have closed the channel.
    }
  }
}

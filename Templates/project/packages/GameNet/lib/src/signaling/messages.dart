import 'dart:convert';
import 'dart:math';

import '../protocol.dart';
import '../transport.dart';

String newCredential([int bytes = 24]) {
  final random = Random.secure();
  return base64Url
      .encode(List.generate(bytes, (_) => random.nextInt(256)))
      .replaceAll('=', '');
}

final class RoomMembership {
  const RoomMembership({
    required this.roomId,
    required this.memberId,
    required this.hostId,
    required this.credential,
    required this.generation,
    required this.spec,
    this.relayEnabled = false,
  });

  factory RoomMembership.fromJson(JsonObject json) => RoomMembership(
    roomId: readId(json['roomId'], 'room ID'),
    memberId: readId(json['memberId'], 'member ID'),
    hostId: readId(json['hostId'], 'host ID'),
    credential: readId(json['credential'], 'member credential'),
    generation: readInt(json['generation'], 'connection generation', min: 1),
    spec: RoomSpec.fromJson(readObject(json['spec'])),
    relayEnabled: json['relay'] == true,
  );

  final String roomId, memberId, hostId, credential;
  final int generation;
  final RoomSpec spec;
  final bool relayEnabled;
  bool get isHost => memberId == hostId;

  JsonObject toJson() => {
    'roomId': roomId,
    'memberId': memberId,
    'hostId': hostId,
    'credential': credential,
    'generation': generation,
    'spec': spec.toJson(),
    if (relayEnabled) 'relay': true,
  };
}

final class SignalEvent {
  SignalEvent(
    this.cursor,
    this.peerId,
    this.generation,
    this.signal, {
    this.left = false,
    this.relayEnabled = false,
    this.viaRelay,
  });

  factory SignalEvent.fromJson(JsonObject json) {
    final signal = json['signal'];
    final viaRelay = json['viaRelay'];
    if (viaRelay != null &&
        (viaRelay is! bool || signal != null || json['left'] == true)) {
      throw const FormatException('Invalid transport selection');
    }
    return SignalEvent(
      readInt(json['cursor'], 'cursor', min: 1),
      readId(json['peerId'], 'peer ID'),
      readInt(json['generation'], 'generation', min: 1),
      signal == null ? null : PeerSignal.fromJson(readObject(signal)),
      left: json['left'] == true,
      relayEnabled: json['relay'] == true,
      viaRelay: viaRelay as bool?,
    );
  }

  final int cursor, generation;
  final String peerId;
  final PeerSignal? signal;
  final bool left, relayEnabled;

  /// Host selection for this generation. Null for ordinary signaling events.
  final bool? viaRelay;

  JsonObject toJson() => {
    'cursor': cursor,
    'peerId': peerId,
    'generation': generation,
    'signal': signal?.toJson(),
    if (left) 'left': true,
    if (relayEnabled) 'relay': true,
    if (viaRelay != null) 'viaRelay': viaRelay,
  };
}

final class SignalingException implements Exception {
  const SignalingException(this.status, this.message);
  final int status;
  final String message;
  bool get transient => status == 0 || status >= 500 || status == 429;
  @override
  String toString() => message;
}

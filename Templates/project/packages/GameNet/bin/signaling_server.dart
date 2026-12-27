import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:game_net/src/protocol.dart';
import 'package:game_net/src/signaling/messages.dart';
import 'package:game_net/src/signaling/room_registry.dart';
import 'package:game_net/src/transport.dart';

import 'relay_server.dart';

Future<void> main(List<String> args) async {
  if (args.length > 3 || args.any((arg) => arg.startsWith('--'))) {
    stderr.writeln(
      'Usage: dart run bin/signaling_server.dart [port] [bind-address] '
      '[allowed-web-origin]',
    );
    exitCode = 64;
    return;
  }
  final port = args.isEmpty ? 8787 : int.parse(args[0]);
  final host = args.length > 1 ? args[1] : '127.0.0.1';
  final server = await serveSignaling(
    address: host,
    port: port,
    allowedOrigin: args.length > 2 ? args[2] : null,
  );
  stdout.writeln(
    'GameNet signaling listening on http://${server.address.address}:${server.port}',
  );
}

/// For cross-origin requests, set [allowedOrigin] to the game's exact origin.
Future<HttpServer> serveSignaling({
  Object address = '127.0.0.1',
  int port = 8787,
  String? allowedOrigin,
  RoomRegistry? registry,
  Duration pollWait = const Duration(seconds: 8),
}) async {
  final rooms = registry ?? RoomRegistry();
  final server = await HttpServer.bind(address, port);
  final relay = RelayServer(rooms, allowedOrigin);
  final timer = Timer.periodic(const Duration(seconds: 1), (_) {
    rooms.sweep();
    relay.sweep();
  });
  server.listen(
    (request) {
      if (request.uri.path == '/wire') {
        unawaited(relay.accept(request));
        return;
      }
      unawaited(_handle(request, rooms, allowedOrigin, pollWait));
    },
    onDone: () {
      timer.cancel();
      relay.close();
      rooms.clear();
    },
  );
  return server;
}

Future<void> _handle(
  HttpRequest request,
  RoomRegistry rooms,
  String? allowedOrigin,
  Duration wait,
) async {
  final response = request.response;
  response.headers
    ..contentType = ContentType.json
    ..set(HttpHeaders.cacheControlHeader, 'no-store')
    ..set('X-Content-Type-Options', 'nosniff');
  try {
    final origin = request.headers.value('origin');
    if (origin != null && origin == allowedOrigin) {
      response.headers
        ..set('Access-Control-Allow-Origin', origin)
        ..set('Vary', 'Origin')
        ..set('Access-Control-Allow-Methods', 'GET, POST, DELETE, OPTIONS')
        ..set(
          'Access-Control-Allow-Headers',
          'Authorization, Content-Type, X-GameNet-Generation',
        );
    }
    if (request.method == 'OPTIONS') {
      if (origin == null || origin != allowedOrigin) {
        throw const SignalingException(403, 'Origin not allowed');
      }
      response.statusCode = 204;
    } else {
      response.write(jsonEncode(await _route(request, rooms, wait)));
    }
  } on SignalingException catch (error) {
    response.statusCode = error.status;
    response.write(jsonEncode({'error': error.message}));
  } on FormatException catch (error) {
    response.statusCode = 400;
    response.write(jsonEncode({'error': error.message}));
  } on TimeoutException {
    response.statusCode = 408;
    response.write(jsonEncode({'error': 'Request body timed out'}));
  } on HttpException {
    // The caller disconnected before its request could be read.
  } catch (error, stack) {
    stderr.writeln('$error\n$stack');
    response.statusCode = 500;
    response.write(jsonEncode({'error': 'Signaling service error'}));
  } finally {
    try {
      await response.close();
    } on Exception {
      // A long-polling caller may already have gone away.
    }
  }
}

Future<JsonObject> _route(
  HttpRequest request,
  RoomRegistry rooms,
  Duration wait,
) async {
  final path = request.uri.pathSegments;
  final method = request.method;
  final authorization = request.headers.value(HttpHeaders.authorizationHeader);
  final token = authorization != null && authorization.startsWith('Bearer ')
      ? authorization.substring(7)
      : null;
  final generation = int.tryParse(
    request.headers.value('X-GameNet-Generation') ?? '',
  );
  if (path.isEmpty || path.first != 'rooms') {
    throw const SignalingException(404, 'Unknown signaling route');
  }
  if (path.length == 1 && method == 'GET') {
    final gameId = readId(request.uri.queryParameters['gameId'], 'game ID');
    return {
      'rooms': [for (final room in rooms.listRooms(gameId)) room.toJson()],
    };
  }
  if (path.length == 1 && method == 'POST') {
    final json = await _readBody(request);
    return rooms
        .create(RoomSpec.fromJson(readObject(json['spec'])), _requestId(json))
        .toJson();
  }
  if (path.length < 2) {
    throw const SignalingException(404, 'Unknown signaling route');
  }
  final id = readId(path[1], 'room ID');
  switch ((method, path.skip(2).toList())) {
    case ('POST', ['start']):
      final json = await _readBody(request);
      final ids = json['guestIds'];
      if (ids is! List || ids.length > 3) {
        throw const FormatException('Invalid guest list');
      }
      rooms.startGame(id, token, generation, {
        for (final guest in ids) readId(guest, 'guest ID'),
      });
    case ('POST', ['join']):
      final json = await _readBody(request);
      return rooms.join(id, _requestId(json), token, generation).toJson();
    case ('POST', ['transport']):
      final json = await _readBody(request);
      final viaRelay = json['viaRelay'];
      if (viaRelay is! bool) {
        throw const FormatException('Invalid transport selection');
      }
      rooms.selectTransport(
        id,
        token,
        generation,
        readId(json['peerId'], 'peer ID'),
        readInt(json['generation'], 'generation', min: 1),
        viaRelay: viaRelay,
      );
    case ('POST', ['signals']):
      final json = await _readBody(request);
      rooms.signal(
        id,
        token,
        generation,
        readId(json['peerId'], 'peer ID'),
        readInt(json['generation'], 'generation', min: 1),
        PeerSignal.fromJson(readObject(json['signal'])),
      );
    case ('GET', ['signals']):
      final cursor = readInt(
        int.tryParse(request.uri.queryParameters['after'] ?? '0'),
        'cursor',
      );
      return {
        'events': [
          for (final event in await rooms.events(
            id,
            token,
            generation,
            cursor,
            wait,
          ))
            event.toJson(),
        ],
      };
    case ('POST', ['heartbeat']):
      rooms.heartbeat(id, token, generation);
    case ('DELETE', ['members', final memberId]):
      final query = request.uri.queryParameters['generation'];
      rooms.removeMember(
        id,
        token,
        generation,
        readId(memberId, 'member ID'),
        query == null
            ? null
            : readInt(int.tryParse(query), 'target generation', min: 1),
      );
    case ('DELETE', []):
      rooms.closeRoom(id, token, generation);
    default:
      throw const SignalingException(404, 'Unknown signaling route');
  }
  return {};
}

String _requestId(JsonObject json) {
  final id = readId(json['requestId'], 'request ID');
  if (id.length < 22) {
    throw const FormatException('Request ID must be at least 22 characters');
  }
  return id;
}

Future<JsonObject> _readBody(HttpRequest request) async {
  const maxBytes = 40 * 1024;
  if (request.contentLength > maxBytes) {
    throw const SignalingException(413, 'Request too large');
  }
  final bytes = <int>[];
  await for (final chunk in request.timeout(const Duration(seconds: 5))) {
    if (bytes.length + chunk.length > maxBytes) {
      throw const SignalingException(413, 'Request too large');
    }
    bytes.addAll(chunk);
  }
  return readObject(jsonDecode(utf8.decode(bytes)));
}

# GameNet

[简体中文](README.zh-CN.md)

`game_net` provides fixed ticks, frame and state synchronization, room sessions and an HTTP signaling client in pure Dart. The Flutter adapter `game_net_flutter` uses reliable, ordered WebRTC DataChannels. Integrate either Flame or Flutter Scene using the same session.

## Shared network settings

Flutter games use `GameNet.createSession()`. The adapter reads [GameNetConfig](lib/src/network_config.dart) and creates a separate signaling client for each session. Keep the game ID, versions, simulation, codec and admission policy in the game. The host still specifies synchronization mode, player count and tick settings in `RoomSpec`.

```dart
import 'package:game_net/game_net.dart';
import 'package:game_net_flutter/game_net_flutter.dart';

NetSession<S> createSession<S>(
  NetSimulation<S> simulation,
  SnapshotCodec<S> codec,
) => GameNet.createSession<S>(
  gameId: 'arena',
  simulationVersion: 1,
  simulation: simulation,
  codec: codec,
);

Future<String> openFrameRoom<S>(NetSession<S> session) => session.createRoom(
  RoomSpec(gameId: 'arena', mode: SyncMode.frame, simulationVersion: 1),
);
```

| Deployment | Signaling endpoint |
| --- | --- |
| HTTPS page | Use `/signal/` on the page origin, preserving its port. Proxy `/signal/rooms` to `/rooms` on the service. |
| HTTP page | Use port 8787 on the page host. Set `GAMENET_SIGNAL=/signal/` for a same-origin proxy. |
| Shared public service | Build all games with the same `--dart-define=GAMENET_SIGNAL=https://net.example.test/signal/`, replacing the example URL. Third-party hosting must allow access to that endpoint. |
| Native app | Set `GAMENET_SIGNAL` to an absolute HTTP or HTTPS URL. |

Rebuild after changing these settings. HTTPS pages require HTTPS signaling. Omit credentials, query and fragment from the endpoint. Game page query parameters cannot select a server. ICE uses local candidates by default. Set `--dart-define=GAMENET_STUN=stun:net.example.test:3478` to add one STUN server for direct connectivity.

Signaling requests time out after 15 seconds, handshakes after 12 seconds and peers after 8 seconds. Hosts renew every 15 seconds and reserve a disconnected slot for 60 seconds. Games sharing the service need distinct game IDs. Clients check game ID, protocol and simulation versions on join. Each service instance shares its default 256 rooms across games.

To migrate, replace `NetSession(...)` with `GameNet.createSession(...)` and remove per-game URL resolution, `signaling`, `peers` and duplicated timeouts. Move custom ports and paths to the build settings first. The lower-level constructor remains available. Replacing the package alone preserves old call sites. Use `await session.close()` to release the client.

## Room lobby

Use separate sessions from `GameNet.createSession()` for the host and each guest. The lobby uses the signaling service before WebRTC negotiation. Render the list and start button in the game.

```dart
// Host. Omit visibility for a private room shared by ID.
final id = await host.createRoom(RoomSpec(
  gameId: 'arena', mode: SyncMode.frame, simulationVersion: 1,
  visibility: RoomVisibility.public, roomName: 'Weekend match',
));

// Guest. Refresh as needed and pass the selected row's ID to joinRoom.
final rooms = await guest.listRooms();
final available = rooms.where((row) => !row.isFull);
if (available.isNotEmpty) await guest.joinRoom(available.first.roomId);
// For a private room, call guest.joinRoom(id) directly instead.

// Host, once the roster is ready.
await host.startGame();
```

- `RoomVisibility.private` keeps a room unlisted. Anyone with its ID can request entry, so share it only with invited players. Optional names allow up to 48 UTF-16 code units. Render `row.spec.roomName ?? row.roomId` as plain text.
- `listRooms()` returns public waiting rooms matching the game, protocol and simulation versions. Use `row.playerCount`, `row.spec.maxPlayers` and `row.isFull`. Counts include the host, pending negotiations and reserved reconnect slots. Listings are snapshots. A full or started room returns 409 and an expired room returns 404. Use a fresh session after a failed join.
- Only the host can call `startGame()`. It blocks new handshakes immediately. The server locks and unlists the room, then the host announces the start. Existing players can recover their slots with valid credentials. After a timeout, admission stays locked locally. Retry the call to confirm the result. Create a new room to reopen admission.
- `session.gameStarted` reports the confirmed start, including after reconnection. Network ticks run from room creation. The game controls waiting and gameplay logic. In frame sync, replicate the agreed start tick to avoid basing simulation on local notification arrival times.

## Start signaling

Run these commands from a game workspace root with GameNet and the required adapters declared.

```sh
flutter pub get
cd packages/GameNet
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080
```

Arguments are the port, bind address and optional cross-origin web Origin, in that order. Omit the last argument for same-origin pages and APIs. The CLI accepts one exact cross-origin page Origin. For games on multiple sites, proxy `/signal/` on each site or allow the intended origins at a shared gateway. For LAN tests, bind to a reachable interface and use that address on clients. Deploy signaling and the web page under one HTTPS origin. The server keeps rooms and signaling queues in memory with a default lease of 60 seconds. The server always provides WebSocket relay. Remove any relay flags from older startup commands.

Creating, joining and rejoining a room require no relay capability exchange. Upgrade the clients and signaling service together. Each connection starts with WebRTC. The host switches to WebSocket if the direct connection fails or is still pending after two seconds. This deadline is fixed. Reconnecting starts a new direct attempt.

Use a trusted relay because it can read game messages. Reverse proxies must allow WebSocket upgrades at `wire` under the signaling path. Use WSS with HTTPS.

## Host integration

1. Implement `NetSimulation<S>` and `SnapshotCodec<S>`. Pass both to `GameNet.createSession<S>()`. Saved states must be independently restorable and use JSON encoding. Frame sync requires deterministic simulation and consistent digests across platforms.
2. The host obtains a room ID with `createRoom(RoomSpec(...))` and others join with `joinRoom(id)`. Track connectivity via `statusChanges`. Disconnected guests attempt to reclaim their slots. Call `close()` to leave explicitly.
3. In Flame's `update(dt)` or Flutter Scene's `onTick` submit each input snapshot once. Quantize axes with `quantizeAxis()`, store button states and transition counts in `NetInput` and call `submitInput()`. The session aggregates transitions at network ticks. Call `pauseInput()` on focus loss or backgrounding and `resume()` on return.
4. Read local state and two remote snapshots via `samplePresentation()`. In state sync, interpolate remote entities using `alpha` and render local entities from `local`. Frame sync uses one predicted state for all entities. Consume confirmed stable event IDs through `committedEvents` in frame sync. State-sync guests can receive events through app-defined snapshot fields.
5. `stats` exposes ICE types, input sequences, digests and recovery diagnostics. Compare `confirmations` records at matching ticks across clients. Each session uses its own HTTP client. Create a new session after leaving a room.

The host controls admission with `allowNewGuest: () => lobbyOpen`. Rejection returns `NetSession.admissionClosed`. Reconnecting reserved players still need valid credentials and connection generations. On the host, `connectedMask` reports online slots and `reservedMask` also includes disconnected reserved slots. The lowest bit represents the host. Both masks are zero on guests.

By default, use local ICE candidates with up to three direct connections in a four-player room. Host departure ends the match. Established channels survive brief signaling outages within the lease. Joining and reconnecting require valid registration. State sync uses full JSON snapshots. Each game message has a 64 KiB UTF-8 limit.

## Input timing and reconnection

Both modes adjust input lead from handshake and heartbeat round trips. `inputLead` sets the minimum from 1 to `predictionWindow - 1`. Guests increase lead when the host reaches a target frame without confirming the input. Lead gradually decreases after network conditions and acknowledgments recover.

Frame sync enables adaptive prediction by default. Each guest starts at `inputLead + 2` capped by the room's `predictionWindow`. Defaults are 5 frames initially and 12 maximum. Adjust immediately after the handshake using round-trip time. Expand quickly as latency or jitter rises. After three consecutive samples requiring smaller windows with advancing acknowledgments, shrink by at most one frame per sample. Preserve queued inputs and prediction history. State sync always uses the configured room window.

With confirmed frame 100, lead 3 and window 5, send targets 103, 104 and 105 consecutively. Keep unsent presses until the window reopens. The host discards late input and returns a slot to neutral after `predictionWindow` frames without effective new input to prevent continuous movement.

- Frame-sync checkpoint recovery within a match preserves the window and queued future inputs. Append new inputs to the queue. Pausing or disconnecting clears local prediction and restores confirmed state. Reestimate the window after reconnection.
- State sync predicts and replays at original target frames. Intervening frames retain valid axes and held buttons. Press and release counts apply only at the target.
- Reconnection timing starts when a guest detects disconnection. Waiting, signaling retries, connection and handshake share `reconnectGrace`. Success preserves slot and sequence numbers, clears the old prediction queue and reschedules from the new checkpoint. On expiry the session enters `ended` and late responses cannot restore it.

Guests can read the current window and lead in frames via `stats.activePredictionWindow` and `stats.activeInputLead`. Compare local simulation `stats.tick` with room progress `stats.confirmedTick` and input acknowledgment `stats.confirmedSequence`. On relay, `stats.peers` reports both `localIce` and `remoteIce` as `websocket`.

Start with [NetSession](lib/src/session.dart). [Signaling](lib/src/signaling/session_signaling.dart) handles registration, renewal and long polling. [Connections](lib/src/session_link.dart) handle negotiation, messaging and timeouts. [Guest synchronization](lib/src/guest_sync.dart) handles input scheduling, prediction and checkpoints. Integrate through the [public API](../../../../Books/packages/GameNet.md).

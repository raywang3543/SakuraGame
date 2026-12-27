# GameNet multiplayer plugin

GameNet provides rooms, fixed ticks, frame and state synchronization and reconnection for Flame and Flutter Scene games. The pure Dart core `game_net` manages matches and synchronization. A bundled Dart CLI process provides HTTP signaling. The `game_net_flutter` subpackage uses `flutter_webrtc` to establish a reliable, ordered DataChannel. [Package guide](../../Templates/project/packages/GameNet/README.md)

## Features

### Rooms and transport

- Create public rooms with `RoomVisibility.public` or share private rooms by ID. The [lobby example](../../Templates/project/packages/GameNet/README.md#room-lobby) covers discovery, joining and locking admission at match start. The game supplies the lobby UI.
- The host runs the authoritative simulation in slot 0. Rooms support 2–4 players. Each guest opens one WebRTC DataChannel to the host by default. The HTTP service registers rooms in memory, manages leases and forwards WebRTC negotiation messages. Data channels carry inputs, confirmed frames and snapshots.
- Specify game ID, simulation and protocol versions, synchronization mode, player count and tick settings at creation. Guests obtain credentials by room ID and receive a slot and initial state after the channel handshake. Each JSON game message is limited to 64 KiB in UTF-8.
- By default the host renews every 15 seconds and the server grants a 60-second lease. Established channels can survive temporary signaling outages. Joining and reconnecting require valid room registration. The host reserves a disconnected guest's slot for 60 seconds by default and substitutes neutral input. Within that period the guest can resume with a new connection generation and receive a checkpoint. Explicit departure releases the slot. Host departure ends the match.
- The Flutter adapter gathers ICE candidates from local interfaces by default. Set `GAMENET_STUN` to add a STUN server for direct connectivity. Inspect actual channels via `stats.peers` during debugging. Verify cross-device connectivity separately on the target network.

### Synchronization modes

| Mode | Host | Guest | Application responsibilities |
| --- | --- | --- | --- |
| `SyncMode.frame` frame sync | Advance in slot order. Send actual inputs, digest and processed input sequence numbers each frame. | Roll back and replay when predictions differ from confirmations. Request a checkpoint for mismatched digests or missing confirmed frames. Retain queued inputs after the checkpoint. | Implement deterministic simulation and fully restorable state. Consume confirmed presentation events by stable event ID. |
| `SyncMode.state` state sync | Advance the authoritative simulation. Periodically send full snapshots and processed input sequence numbers. | Restore authoritative state on each snapshot. Replay only unconfirmed inputs targeting later frames. Predict and replay step by step to the original target without repeating presses or releases on intervening frames. Sample remote state from two snapshots. | Interpolate remote entities between snapshots. Encode replicated events in game snapshots as needed. |

The network clock runs independently of rendering. Read input from GameInput or another source, convert it to `NetInput` and submit it to the session. Use `quantizeAxis()` for scalar axes. The session retains the latest continuous state and accumulates button transitions until the next network tick. Flame and Flutter Scene can submit input and read presentation state in their update callbacks. [Input and simulation](../../Templates/project/packages/GameNet/lib/src/simulation.dart) · [Frame sync](../../Templates/project/packages/GameNet/lib/src/frame_sync.dart) · [State sync](../../Templates/project/packages/GameNet/lib/src/state_sync.dart)

### Guest input window

Both modes maintain pending inputs ordered by target frame. `inputLead` sets a minimum in `1..predictionWindow - 1`. Guests round handshake and heartbeat round-trip times up to whole frames and add one frame for transmission. Actual lead ranges from `inputLead` to `predictionWindow`.

1. Choose the greater of the latest confirmed frame plus current lead and the last queued target plus one. A target exactly at `confirmedTick + activePredictionWindow` is allowed. Retain unsent button transitions while waiting for the window to open or lead to decrease.
2. Remove confirmed inputs and those whose targets have passed. If the host reaches a target while its acknowledged sequence is still lower than the input sequence, increase lead by one frame, at most once per sent batch. Once round-trip time falls and new inputs are acknowledged, reduce lead by at most one frame per sample.
3. The host discards stale inputs. For missing frames, carry forward axis values and held states and zero the press and release counts. After `predictionWindow` frames without effective new input since the last valid input, switch to neutral. Sustained latency beyond the window can still lose inputs.

### Adaptive prediction window for frame sync

Each frame-sync guest adjusts independently without changing room settings or message formats. `TickSettings.predictionWindow` caps future inputs accepted by the host at 12 frames by default. Guest `stats.activePredictionWindow` limits new targets, local prediction depth and replay steps per rollback. State sync always uses the configured room window.

| When | Guest adjustment |
| --- | --- |
| Connect or reconnect | Clear previous latency samples. Start at `min(inputLead + 2, predictionWindow)`, normally 5 frames. Update using the first round-trip measurement at handshake completion. |
| Handshake or heartbeat response | Convert round-trip time (RTT) to frames. Weight the absolute change between consecutive RTT samples at 25% and the previous jitter estimate at 75%. Initial jitter is 0. |
| Calculate target width | Add `max(2, ceil(RTT frames / 2 + 2 × jitter frames))` to the current lead, capped at the room limit. Expand immediately as demand grows. |
| Input expires without acknowledgment | Expand along with the lead. Try to add at least one frame and leave two frames beyond the new lead. Adjust only once per in-flight batch within the room limit. |
| Network recovers | Start shrinking only after three consecutive samples with lower target widths and advancing acknowledgments each time. Shrink by at most one frame per sample. Wait for further confirmation if shrinking would exclude sent targets or existing predictions. |

For example, with confirmed frame 100, lead 3 and window 5, the first target is 103 and the furthest allowed is 105. Inspect prediction depth with `stats.tick - stats.confirmedTick`. The window sets a ceiling. Guests need not predict to its end.

### Pausing, checkpoints and reconnection

- On `pauseInput()`, guests discard unsent and unconfirmed inputs, clear predictions, restore the last confirmed state and tell the host to clear the slot's input. Resubmit current controls on resume.
- Restoring a frame-sync checkpoint on the same connection preserves window estimates and future inputs. If the host has frames 3–6 buffered and restores frame 2, the earliest new target is 7.
- After disconnection the host sets neutral input and reserves the slot for its `reconnectGrace`. Guests start timing on detection. Waiting, signaling retries, connection and handshake share a deadline. `handshakeTimeout` limits a single connection and handshake attempt. Retries never extend the overall deadline. On expiry the session enters `ended` and ignores late responses.
- After validating identity, generation and slot on a new connection, both sides clear future inputs from the old one. The guest rebuilds predictions from the host checkpoint, preserving the slot and increasing sequence numbers.

`stats.tick` is the current local simulation frame, `confirmedTick` the latest authoritative frame and `confirmedSequence` the input sequence processed by the host. Both modes expose pending counts through `pendingInputs`. In state sync, `replayedInputs` counts only inputs replayed for the latest snapshot, excluding intervening frames.

[NetSession](../../Templates/project/packages/GameNet/lib/src/session.dart) coordinates room creation, handshakes, simulation and departure. Its modules divide the work as follows.

| Module | Responsibilities |
| --- | --- |
| [SessionSignaling](../../Templates/project/packages/GameNet/lib/src/signaling/session_signaling.dart) | Registration, renewal, long polling, reconnection and departure. Ignore stale poll results after identity changes. |
| [SessionLink](../../Templates/project/packages/GameNet/lib/src/session_link.dart) | Manage negotiation queues, channels, heartbeats, timeouts and closure separately for each connection generation. |
| [GuestSync](../../Templates/project/packages/GameNet/lib/src/guest_sync.dart) | Calculate targets and handle acknowledgments, prediction, snapshots and checkpoint restoration. |

## Public API

Import `package:game_net/game_net.dart` for the core and `package:game_net_flutter/game_net_flutter.dart` for the WebRTC adapter. [Core exports](../../Templates/project/packages/GameNet/lib/game_net.dart) · [Adapter source](../../Templates/project/packages/GameNet/flutter_adapter/lib/game_net_flutter.dart)

### Room configuration and sessions

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `SyncMode`, `RoomSpec` | `RoomSpec({required gameId, required mode, protocolVersion = 1, required simulationVersion, TickSettings? ticks, maxPlayers = 4, visibility = RoomVisibility.private, String? roomName})` | Specify synchronization and compatibility for 2–4 players. Use `RoomVisibility.public` to opt into discovery. A private room is unlisted and anyone with the ID can request entry. |
| `RoomListing` | `roomId`, `spec`, `playerCount`, `isFull` | Public waiting room snapshot. Counts include the host, pending negotiations and disconnected reserved slots. Render the optional name as plain text. |
| `NetSession<S>` | `Future<List<RoomListing>> listRooms()` | Refresh public rooms for this game and matching protocol and simulation versions. An idle session can browse repeatedly before joining. |
| `NetSession<S>` | `Future<void> startGame()`, `bool gameStarted` | The active host locks new admission permanently and announces the confirmed start to guests, including on reconnect. Retry after timeout. Network ticks continue throughout the lobby. Keep deterministic match timing in synchronized game state. |
| `RoomSpec` | Fields matching constructor parameters, `tickRate`, `toJson()`, `RoomSpec.fromJson(json)`, `matches(other)` | Read, serialize and compare the full room contract. |
| `TickSettings` | `TickSettings({rate = 30, snapshotInterval = 3, inputLead = 3, predictionWindow = 12, history = 120, maxCatchUp = 5, interpolationDelay = 6})`, corresponding fields, `toJson()`, `TickSettings.fromJson(json)` | Set ticks per second. Remaining values in ticks or steps specify snapshot interval, input lead, prediction window, history length, catch-up limit per update and remote interpolation delay. |
| `GameNet` | `GameNet.createSession<S>({required gameId, required simulationVersion, protocolVersion = 1, required simulation, required codec, allowNewGuest})` | Flutter entry point. Creates a fresh signaling client and WebRTC factory per session using the shared configuration. |
| `GameNetConfig` | `signalingUri()`, `iceServers()`, `signalingTimeout`, `directConnectTimeout`, `reconnectGrace`, `handshakeTimeout`, `heartbeatInterval`, `peerTimeout` | [Shared client settings](../../Templates/project/packages/GameNet/lib/src/network_config.dart). The low-level constructors use the same timing defaults. |
| `NetSession<S>` | `NetSession({required gameId, required simulationVersion, protocolVersion = 1, required signaling, required peers, required simulation, required codec, allowNewGuest, reconnectGrace, handshakeTimeout, heartbeatInterval, peerTimeout})` | Create a match session with `SignalingClient`, `NetPeerFactory`, `NetSimulation<S>` and `SnapshotCodec<S>`. The last four durations default to 60, 12, 15 and 8 seconds respectively. |
| `NetSession<S>` | `bool Function()? allowNewGuest`, `NetSession.admissionClosed` | Called by the host during a new guest handshake. Allow by default. Returning `false` rejects with this constant. Reserved-slot reconnections still require valid recovery credentials and generation. |
| `NetSession<S>` | `int connectedMask`, `int reservedMask` | Host bitmasks report online and occupied slots, including reserved slots in the latter. Bit i represents slot i. The low bit represents the host. Both return 0 for guests. |
| `GameNetConfig` | `directConnectTimeout` | Fixed at 2 seconds. The overall session `handshakeTimeout` must exceed this deadline to allow time for fallback. |
| `NetSession<S>` | `Future<String> createRoom(RoomSpec spec)`, `Future<void> joinRoom(String roomId)`, `Future<void> close()` | Create or join from idle. `joinRoom()` waits for handshake and initial state. Use a new session for the next match after leaving. |
| `NetSession<S>` | `submitInput(NetInput input)`, `pauseInput()`, `resume()`, `reconnect()` | Accept local input only when active and input is unsuspended. Pausing clears input and connected guests send neutral messages. Resume to accept fresh input. Guests can explicitly reestablish an existing connection. |
| `NetSession<S>` | `status`, `statusChanges`, `roomId`, `roomSpec`, `slot`, `isHost`, `error`, `signalingError`, `confirmedTick` | Read progress, identity, room settings and diagnostics. The state stream broadcasts subsequent changes. |
| `NetSession<S>` | `NetPresentation<S>? samplePresentation()` | Get local state, adjacent remote snapshots and interpolation factor. May return `null` before initial sync. Frame sync can present the entire predicted state directly. |
| `NetSession<S>` | `committedEvents`, `confirmations`, `stats` | Subscribe to committed stable event IDs and confirmations or read live stats. State-sync guests can consume replicated events through app snapshots. |
| `NetStatus` | `idle`, `creating`, `joining`, `connecting`, `active`, `reconnecting`, `ended`, `failed`, `closed` | Track the session lifecycle. |
| `NetConfirmation`, `PeerDiagnostics` | Named records `(tick, sequence, digest, checkpoint)` and `(memberId, generation, open, localIce, remoteIce)` | The first contains confirmed tick, sequence, digest and checkpoint flag. The second describes peer generation, open state and candidate types. |
| `NetStats` | `tick`, `confirmedTick`, `confirmedSequence`, `digest`, `peers`, `pendingInputs`, `replayedInputs`, `rollbackCount`, `lastRollbackTick`, `lastDesyncTick`, `lastCheckpointTick`, `snapshotAge`, `droppedClockTicks`, `lastInput`, `lastEventId` | Diagnose simulation progress, reconciliation, replay, desync recovery, snapshot freshness and connections. Construct a stats snapshot using the same named parameters. |
| `NetStats` | `activePredictionWindow`, `activeInputLead` | Current guest window and lead in frames. Both are 0 for hosts and guests awaiting initial state. Both constructor arguments are optional. |

### Input, simulation and presentation

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `NetInput`, `NetButton` | `NetInput({Map<String, int> axes = const {}, Map<String, NetButton> buttons = const {}})`, `axes`, `buttons` with button records `(held, presses, releases)` | Store read-only input with at most 16 axes and 16 buttons. Keys allow English letters, digits, underscores and hyphens. |
| Input utilities | `netAxisLimit` (127), `netEdgeLimit` (255), `quantizeAxis(double value)` | Clamp and quantize finite axes to −127 through 127. Nonfinite values produce 0. Counts range from 0 to 255. |
| `NetInput` | `neutral`, `sustained()`, `toJson()`, `NetInput.fromJson(json)`, value equality | Create neutral input, strip press and release transitions or encode and decode. |
| `InputAccumulator` | `InputAccumulator()`, `add(NetInput input)`, `take()`, `clear()` | Combine latest axes and held states and accumulate capped transitions. Consumption preserves continuous state. |
| `NetInputFrame` | `NetInputFrame(int tick, int sequence, NetInput input)`, `tick`, `sequence`, `input`, `toJson()`, `NetInputFrame.fromJson(json)` | Ordered input for a specific tick. Ticks and sequences start at 1. |
| `NetSimulation<S>` | `void step(int tick, List<NetInput> inputs)`, `S save()`, `void restore(S state)` | Implement slot-ordered simulation, save and restore. Saved data must be immutable or independent copies. |
| `NetEventSource` | `Iterable<String> get stepEventIds` | Optional simulation extension returning stable event IDs from the latest step. |
| `SnapshotCodec<S>`, `canonicalDigest(Object? value)` | `encode(state)`, `decode(payload)`, `digest(state)` | Provide snapshot decoding and digests. The helper sorts object keys and computes FNV-1a over UTF-8 JSON. Keep integers within JavaScript's exact range for web interoperability. |
| `NetPresentation<S>` | `NetPresentation({required local, required older, required newer, required olderTick, required newerTick, required alpha})`, `NetPresentation.single(S state, int tick)` and corresponding fields | Supply local presentation and a remote interpolation interval. `older` and `newer` are snapshots. `alpha` ranges from 0 to 1. Hosts and frame-sync guests use `single` with the same state and zero interpolation. |

### Transport and signaling clients

| Type | Signature or member | Purpose |
| --- | --- | --- |
| `NetTransport` | `Stream<String> messages`, `send(String message)`, `close()` | Represent an open ordered message channel. The message stream closes on connection loss. |
| `NetPeer`, `NetPeerFactory` | `opened`, `receiveSignal(signal)`, `selectedCandidates()`, `close()`, `create({required initiator, required onSignal})` | Create peer connections, process negotiation messages, await channel readiness and inspect candidate types. |
| `WebRtcPeerFactory` | `const WebRtcPeerFactory({iceServers = const []})`, `iceServers`, `create(...)` | Factory implementation from the Flutter subpackage. |
| `PeerSignal`, `SignalKind` | `PeerSignal(kind, payload)`, `kind`, `payload`, `toJson()`, `PeerSignal.fromJson(json)` | Represent `offer`, `answer` and `ice` negotiation messages. |
| `SignalingClient` | `SignalingClient(Uri base, {http.Client? client, Duration timeout = const Duration(seconds: 15)})`, `timeout`, `close()` | Maintain one HTTP client per match and dispose of it on close. |
| `SignalingClient` | `createRoom(spec, {requestId})`, `joinRoom(roomId, {resume, requestId})`, `renewRoom(host)`, `leaveRoom(member, {guestId, generation})`, `closeRoom(host)` | Register, join, resume with prior membership, renew or leave. Use `requestId` to deduplicate retries of creation and join requests. |
| `SignalingClient` | `listRooms(gameId)`, `startGame(host, guestIds: ...)` | List all public waiting rooms for one game across versions. At start, pass the IDs of admitted and reserved guests. Prefer the session methods for automatic filtering and roster management. |
| `SignalingClient` | `sendSignal(from, peerId, generation, signal)`, `readSignals(member, cursor)` | Send negotiation messages to a peer or read events from a cursor. |
| `SignalingClient` | `selectTransport(host, guestId, generation, viaRelay: ...)`, `relayUri` | The host selects the route for each guest connection. WebSocket URLs retain the signaling path prefix. |
| `RoomMembership` | `roomId`, `memberId`, `hostId`, `credential`, `generation`, `spec`, `isHost`, constructor, `fromJson()`, `toJson()` | Carry identity, credentials, connection generation and room configuration. |
| `SignalEvent` | `SignalEvent(cursor, peerId, generation, signal, {left = false, viaRelay})`, corresponding fields, `fromJson()`, `toJson()` | On route events `viaRelay` is Boolean. On other events it is `null`. |
| `SignalingException`, `newCredential([int bytes = 24])` | `SignalingException(status, message)`, `status`, `message`, `transient` | Report signaling errors. Network issues, HTTP 429 and server errors are transient. The helper generates URL-safe random request IDs. |

### HTTP signaling service

After resolving dependencies, go to the `GameNet` package directory and run `dart run bin/signaling_server.dart [port] [bind-address] [allowed-web-origin]`. The default address is `127.0.0.1:8787`. The third argument accepts a web Origin for direct cross-origin access. Authenticated HTTP endpoints require Bearer credentials and the `X-GameNet-Generation` header. Create and join JSON bodies must include a `requestId` of at least 22 characters. [Server API source](../../Templates/project/packages/GameNet/bin/signaling_server.dart)

| Endpoint | Purpose |
| --- | --- |
| `POST /rooms` | Accept `spec`, register a room and return host membership. Optional spec fields are `visibility` (`private` by default or `public`) and `roomName` (1–48 UTF-16 code units). |
| `GET /rooms?gameId=arena` | Return `rooms` as public waiting room entries with `roomId`, `spec` and `playerCount`. Full rooms are included. |
| `POST /rooms/{id}/join` | Reserve a seat. An unestablished negotiation expires after 25 seconds by default. New joins return 409 when full or started. Supply previous credentials and generation to reconnect. |
| `POST /rooms/{id}/start` | Host only. Send `{"guestIds":[]}` with the admitted guest IDs, including reserved guests. Atomically unlist, revoke other pending memberships and reject new entrants. Repeated calls preserve the first decision. |
| `POST /rooms/{id}/signals` | Use `peerId` and `generation` to forward `signal`. |
| `GET /rooms/{id}/signals?after=<cursor>` | Long-poll signaling events addressed to the current member. |
| `POST /rooms/{id}/transport` | The host submits `peerId`, `generation` and `viaRelay`. Repeating the same selection within a generation is allowed. |
| `GET /wire` | Upgrade to WebSocket and authenticate in the first message. Pairing requires a relay selection for this connection generation. |
| `POST /rooms/{id}/heartbeat` | Renew the host's room lease. |
| `DELETE /rooms/{id}/members/{memberId}` | Leave voluntarily or let the host remove a guest. Optionally specify the target `generation` query parameter. |
| `DELETE /rooms/{id}` | Let the host delete the room and pending signals. |

When a guest leaves over both HTTP and the game channel, the server briefly keeps departure records per room (up to 16 for 5 seconds). Duplicate requests succeed when member ID, credentials and generation all match. Departure, room deletion and reconnection wake authenticated old long polls with empty lists. Subsequent requests still require authentication.

### WebSocket relay fallback

The signaling server always provides WebSocket relay. Remove relay flags from existing startup commands and omit the former relay argument to `serveSignaling()`. Start the service in the workspace's GameNet package directory when needed. The last address is the actual web page Origin.

```sh
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080
```

- Clients and servers assume WebSocket fallback is available. Room creation, joining and reconnection exchange no relay capability flag. Upgrade both sides together, as older servers may reject transport selection without the former flag.
- The host tries direct connectivity first and selects relay on failure or if the connection remains unready after two seconds. Choose once per guest per generation. After a drop, reconnect normally and select again. With relay, the `stats.peers` fields `localIce` and `remoteIce` both read `websocket`. The host retains simulation and decision authority.
- Browser Origin must match the configuration or be same-origin if unspecified. The first text message contains `roomId`, `guestId`, `generation`, `credential` and `senderGeneration` with a 1 KiB limit. The URL contains no credentials. Pair by room, guest and generation with one connection per side and a 9-second timeout. After `paired`, exchange UTF-8 text up to `maxPacketBytes` (64 KiB) per message. Each server instance accepts at most 192 relay connections.
- The relay can read game data. Use a trusted service and deploy with HTTPS/WSS. Reverse proxies must forward long polls and WebSocket upgrades. For a client using `https://example.test/signal/`, forward `/signal/wire` to `/wire` on the server and configure the public page Origin.

## Application integration

Use `GameNet.createSession<S>()` from the Flutter adapter. Keep game IDs unique across games. Clients check the game ID, protocol and simulation versions before starting the peer handshake. All games on one signaling instance share its default 256-room capacity.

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

### Deployment settings

- On HTTPS pages the default is `/signal/` on the current origin. Proxy that prefix to the service root. HTTP pages use the same host on port 8787. To put an HTTP proxy on the page origin, use `--dart-define=GAMENET_SIGNAL=/signal/`.
- For third-party hosting or a shared public endpoint, set `--dart-define=GAMENET_SIGNAL=https://net.example.test/signal/` in the common build configuration and substitute the actual URL. Native clients require an absolute URL. Omit credentials, query and fragment. HTTPS pages require HTTPS signaling. Rebuild every client after changing build settings.
- The bundled CLI accepts one exact cross-origin page Origin. For pages on several origins use same-origin proxies or configure the public gateway to allow the intended origins. The endpoint must be reachable from every game.
- By default the adapter uses local ICE candidates. Optionally set `--dart-define=GAMENET_STUN=stun:net.example.test:3478` to one STUN endpoint. STUN helps discover addresses for direct connections.
- WebSocket fallback is built into every network session. When upgrading, remove old relay overrides from build commands and session, create-room and join-room calls. If both transports fail, offer retry or exit.

### Migrating existing games

Move custom signaling paths and ports to `GAMENET_SIGNAL` and any STUN address to `GAMENET_STUN`. Replace the `NetSession` constructor call with `GameNet.createSession`. Remove URL selection, `signaling`, `peers` and duplicate timing arguments. Compare any intentional custom timings with the shared defaults first. The low-level constructors still accept explicit transport dependencies. Updating the package alone preserves those calls.

Keep game-specific admission rules and `RoomSpec` settings in the game. The host calls `createRoom()` and shares the room ID. Guests call `joinRoom()`. Sample actions once per published input frame, convert to `NetInput` and update scene nodes from `samplePresentation()`. Call `pauseInput()` on focus loss and `resume()` on return. Await `close()` when leaving to dispose of the session's HTTP client. Use `confirmations` to compare digests at matching ticks.

## Directory structure

```text
Templates/project/packages/GameNet/
├── README.md
├── README.zh-CN.md
├── analysis_options.yaml
├── bin/
│   ├── relay_server.dart
│   └── signaling_server.dart
├── flutter_adapter/
│   ├── analysis_options.yaml
│   ├── lib/
│   │   └── game_net_flutter.dart
│   └── pubspec.yaml
├── lib/
│   ├── game_net.dart
│   └── src/
│       ├── frame_sync.dart
│       ├── guest_sync.dart
│       ├── host_room.dart
│       ├── network_config.dart
│       ├── protocol.dart
│       ├── relay_peer.dart
│       ├── session.dart
│       ├── session_link.dart
│       ├── signaling/
│       │   ├── client.dart
│       │   ├── messages.dart
│       │   ├── room_registry.dart
│       │   └── session_signaling.dart
│       ├── simulation.dart
│       ├── state_sync.dart
│       ├── tick_clock.dart
│       └── transport.dart
└── pubspec.yaml
```

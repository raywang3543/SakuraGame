# GameNet

[简体中文](README.zh-CN.md)

`game_net` provides fixed ticks, frame and state synchronization, room sessions and an HTTP signaling client in pure Dart. The Flutter adapter `game_net_flutter` uses reliable, ordered WebRTC DataChannels. Integrate either Flame or Flutter Scene using the same session.

## Start signaling

Run these commands from a game workspace root with GameNet and the required adapters declared.

```sh
flutter pub get
cd packages/GameNet
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080
```

Arguments are the port, bind address and optional cross-origin web Origin, in that order. Omit the last argument for same-origin pages and APIs. For LAN tests, bind to a reachable interface and use that address on clients. Deploy signaling and the web page under one HTTPS origin. The server keeps rooms and signaling queues in memory with a default lease of 60 seconds. Game data uses only WebRTC DataChannels by default.

For LAN relay, append `--enable-relay` to the command and configure both host and guest `NetSession` constructors with `relayAfter: const Duration(seconds: 2)`. The host selects WebSocket relay after direct connection failure or timeout. If either side opts out, only direct connections are used. The timeout must be positive and below `handshakeTimeout`. Use a trusted relay because it can read game messages. Reverse proxies must allow WebSocket upgrades at `wire` under the signaling path. Use WSS with HTTPS.

## Host integration

1. Implement `NetSimulation<S>` and `SnapshotCodec<S>`. Combine the simulation, `SignalingClient` and `WebRtcPeerFactory` in a `NetSession<S>`. Saved states must be independently restorable and use JSON encoding. Frame sync requires deterministic simulation and consistent digests across platforms.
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

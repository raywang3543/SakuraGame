# GameNet 多人联机插件

GameNet 为 Flame 和 Flutter Scene 游戏提供房间、固定 tick、帧同步、状态同步和断线恢复。纯 Dart 核心包 `game_net` 管理对局和同步，内置 Dart 命令行进程提供 HTTP 信令，子包 `game_net_flutter` 通过 `flutter_webrtc` 建立可靠有序的 DataChannel。[包内说明](../../Templates/project/packages/GameNet/README.md)

## 详细功能

### 房间与传输

- 房主是权威模拟节点并占用槽位 0。房间支持 2–4 人，每名来宾默认与房主建立一条 WebRTC DataChannel。HTTP 服务在内存中登记房间、管理租约并转发 WebRTC 协商消息，游戏输入、确认帧和快照经数据通道传输。
- 建房时指定游戏 ID、模拟版本、协议版本、同步模式、人数和 tick 设置。来宾通过房间 ID 获取成员凭据，待数据通道握手成功后取得游戏槽位与初始状态。游戏消息为 JSON，单条上限 64 KiB（UTF-8）。
- 房主默认每 15 秒续约，服务端房间租约默认 60 秒。信令暂时不可达时，已经建立的 DataChannel 可继续工作，新加入和重连需要有效房间登记。来宾断线后，房主默认保留槽位 60 秒并为该槽位使用中立输入，来宾在时限内可通过新连接代次恢复并接收检查点。显式退房释放来宾槽位，房主退出则结束对局。
- Flutter 适配器默认使用本机接口采集的 ICE 候选，可传入 `iceServers`。调试时用 `stats.peers` 观察实际通道。多设备互通需在目标网络单独验证。

### 两种同步模式

| 模式 | 房主处理 | 来宾处理 | 应用职责 |
| --- | --- | --- | --- |
| `SyncMode.frame` 帧同步 | 按槽位顺序确认每个 tick 的输入。缺少新输入时使用最近的持续状态，初始或断线槽位使用中立值。补齐时将按下、释放计数设为零。 | 在预测窗口内运行相同模拟。预测输入与房主确认不同时回滚并重演，摘要不匹配或确认帧缺失时请求检查点。 | 提供确定性模拟及完整的可恢复状态，使用稳定事件 ID 消费已确认的表现事件。 |
| `SyncMode.state` 状态同步 | 推进权威模拟，按间隔发送全量快照和已处理输入序号。 | 预测自己的输入。应用较新快照后只重演序号尚未确认且 tick 晚于快照的本地输入。已过期输入即使未被确认也会释放，避免预测窗口耗尽。远端状态从两个场景快照采样。 | 为两个快照中的远端实体做插值，需要复制的事件可编码到游戏快照。 |

网络时钟独立于渲染。应用从 GameInput 等来源读取输入，转换成 `NetInput` 后交给会话。标量轴可以用 `quantizeAxis()` 量化。会话保存最新持续状态并累计按钮边沿，到下一个网络 tick 消费。Flame 或 Flutter Scene 可以在各自的更新回调中提交输入并读取呈现状态。[输入与模拟源码](../../Templates/project/packages/GameNet/lib/src/simulation.dart) · [帧同步源码](../../Templates/project/packages/GameNet/lib/src/frame_sync.dart) · [状态同步源码](../../Templates/project/packages/GameNet/lib/src/state_sync.dart)

## 公开 API

核心入口为 `package:game_net/game_net.dart`，WebRTC 适配入口为 `package:game_net_flutter/game_net_flutter.dart`。[核心导出](../../Templates/project/packages/GameNet/lib/game_net.dart) · [适配器源码](../../Templates/project/packages/GameNet/flutter_adapter/lib/game_net_flutter.dart)

### 房间配置与会话

| 类型 | 签名或成员 | 用途 |
| --- | --- | --- |
| `SyncMode`、`RoomSpec` | `RoomSpec({required gameId, required mode, protocolVersion = 1, required simulationVersion, TickSettings? ticks, maxPlayers = 4})` | 指定同步模式与兼容性。人数范围 2–4，`ticks` 省略时使用默认值。 |
| `RoomSpec` | 构造参数对应的同名字段、`tickRate`、`toJson()`、`RoomSpec.fromJson(json)`、`matches(other)` | 读取房间配置、序列化并比较完整的房间契约。 |
| `TickSettings` | `TickSettings({rate = 30, snapshotInterval = 3, inputLead = 3, predictionWindow = 12, history = 120, maxCatchUp = 5, interpolationDelay = 6})`、同名字段、`toJson()`、`TickSettings.fromJson(json)` | 设定每秒 tick 数。其余参数以 tick 或步数计，分别表示快照间隔、输入提前量、预测范围、历史长度、单次追赶上限及远端插值延迟。 |
| `NetSession<S>` | `NetSession({required gameId, required simulationVersion, protocolVersion = 1, required signaling, required peers, required simulation, required codec, allowNewGuest, relayAfter, reconnectGrace, handshakeTimeout, heartbeatInterval, peerTimeout})` | 创建一局会话，注入 `SignalingClient`、`NetPeerFactory`、`NetSimulation<S>` 和 `SnapshotCodec<S>`，最后四项时长默认分别为 60、12、15、8 秒。 |
| `NetSession<S>` | `bool Function()? allowNewGuest`、`NetSession.admissionClosed` | 房主在新来宾握手时调用，默认允许加入。回调返回 `false` 时以该常量拒绝。已保留席位的重连仍需校验恢复凭据和连接代次。 |
| `NetSession<S>` | `int connectedMask`、`int reservedMask` | 房主读取在线席位和占用席位，后者包含断线保留的席位。第 i 位对应槽位 i，最低位是房主。来宾读取均为 0。 |
| `NetSession<S>` | `Duration? relayAfter` | 默认 `null`，只尝试直连。启用时必须大于零且小于 `handshakeTimeout`。 |
| `NetSession<S>` | `Future<String> createRoom(RoomSpec spec)`、`Future<void> joinRoom(String roomId)`、`Future<void> close()` | 从空闲会话建房或入房。`joinRoom()` 等待握手和初始状态。退出后换用新会话开下一局。 |
| `NetSession<S>` | `submitInput(NetInput input)`、`pauseInput()`、`resume()`、`reconnect()` | 仅活跃且未挂起输入时接收本地输入。暂停会清除输入并让已连接来宾发送中立消息，恢复后接收新输入。来宾可显式重新建立已有连接。 |
| `NetSession<S>` | `status`、`statusChanges`、`roomId`、`roomSpec`、`slot`、`isHost`、`error`、`signalingError`、`confirmedTick` | 查询连接进度、身份、房间设置及诊断。状态流广播后续变化。 |
| `NetSession<S>` | `NetPresentation<S>? samplePresentation()` | 取得本地状态、远端相邻快照及插值系数，初始同步前可返回 `null`。帧同步可直接呈现整场预测状态。 |
| `NetSession<S>` | `committedEvents`、`confirmations`、`stats` | 订阅已提交的稳定事件 ID 和确认点，或读取即时统计。状态同步的来宾可通过应用快照消费复制的事件。 |
| `NetStatus` | `idle`、`creating`、`joining`、`connecting`、`active`、`reconnecting`、`ended`、`failed`、`closed` | 表示会话生命周期。 |
| `NetConfirmation`、`PeerDiagnostics` | `(tick, sequence, digest, checkpoint)` 和 `(memberId, generation, open, localIce, remoteIce)` 两个命名记录 | 前者记录确认 tick、输入序号、状态摘要及是否为检查点。后者记录对端连接代次、开放状态与候选类型。 |
| `NetStats` | `tick`、`confirmedTick`、`confirmedSequence`、`digest`、`peers`、`pendingInputs`、`replayedInputs`、`rollbackCount`、`lastRollbackTick`、`lastDesyncTick`、`lastCheckpointTick`、`snapshotAge`、`droppedClockTicks`、`lastInput`、`lastEventId` | 诊断模拟进度、状态对账、重演、失步恢复、快照时效与连接。可用这些同名参数构造统计快照。 |

### 输入、模拟与呈现

| 类型 | 签名或成员 | 用途 |
| --- | --- | --- |
| `NetInput`、`NetButton` | `NetInput({Map<String, int> axes = const {}, Map<String, NetButton> buttons = const {}})`、`axes`、`buttons`，按钮记录为 `(held, presses, releases)`。 | 记录只读输入，轴与按钮分别最多 16 个。键使用英文字母、数字、下划线或连字符。 |
| 输入工具 | `netAxisLimit`（127）、`netEdgeLimit`（255）、`quantizeAxis(double value)` | 将有限轴值限幅量化到 −127 至 127，非有限值输出 0。计数在 0–255。 |
| `NetInput` | `neutral`、`sustained()`、`toJson()`、`NetInput.fromJson(json)`、值相等比较 | 创建中立输入、去除按下和释放边沿，或编解码。 |
| `InputAccumulator` | `InputAccumulator()`、`add(NetInput input)`、`take()`、`clear()` | 聚合最近的轴和按住状态，累积并封顶边沿。取出后保留持续状态。 |
| `NetInputFrame` | `NetInputFrame(int tick, int sequence, NetInput input)`、`tick`、`sequence`、`input`、`toJson()`、`NetInputFrame.fromJson(json)` | 表示具体 tick 的有序输入，tick 与序号从 1 起。 |
| `NetSimulation<S>` | `void step(int tick, List<NetInput> inputs)`、`S save()`、`void restore(S state)` | 游戏提供按槽位推进、保存及恢复模拟的实现。保存值必须不可变或是独立副本。 |
| `NetEventSource` | `Iterable<String> get stepEventIds` | 可选的模拟扩展，返回最近一次 step 产生的稳定事件 ID。 |
| `SnapshotCodec<S>`、`canonicalDigest(Object? value)` | `encode(state)`、`decode(payload)`、`digest(state)` | 游戏提供快照解码与摘要。工具函数对对象键排序后使用 UTF-8 JSON 计算 FNV-1a 摘要，跨 Web 使用时确保整数在 JavaScript 的精确范围内。 |
| `NetPresentation<S>` | `NetPresentation({required local, required older, required newer, required olderTick, required newerTick, required alpha})` 及对应字段 | 提供本地呈现结果和远端插值区间。`older`、`newer` 为快照，`alpha` 为 0–1 的插值比例。 |

### 传输和信令客户端

| 类型 | 签名或成员 | 用途 |
| --- | --- | --- |
| `NetTransport` | `Stream<String> messages`、`send(String message)`、`close()` | 抽象已打开的有序消息通道。连接丢失时消息流关闭。 |
| `NetPeer`、`NetPeerFactory` | `opened`、`receiveSignal(signal)`、`selectedCandidates()`、`close()`、`create({required initiator, required onSignal})` | 建立对端连接、处理协商消息、等待通道可用和读取候选类型。 |
| `WebRtcPeerFactory` | `const WebRtcPeerFactory({iceServers = const []})`、`iceServers`、`create(...)` | Flutter 子包提供的工厂实现。 |
| `PeerSignal`、`SignalKind` | `PeerSignal(kind, payload)`、`kind`、`payload`、`toJson()`、`PeerSignal.fromJson(json)` | 表示 `offer`、`answer`、`ice` 协商消息。 |
| `SignalingClient` | `SignalingClient(Uri base, {http.Client? client, Duration timeout = const Duration(seconds: 15)})`、`timeout`、`close()` | 为每局会话持有一个 HTTP 客户端，并在关闭时释放。 |
| `SignalingClient` | `createRoom(spec, {requestId, relay = false})`、`joinRoom(roomId, {resume, requestId, relay = false})`、`renewRoom(host)`、`leaveRoom(member, {guestId, generation})`、`closeRoom(host)` | 登记或加入房间、按上一份成员信息恢复、续租和退出。创建、加入的 `requestId` 可用于同一请求重试去重。 |
| `SignalingClient` | `sendSignal(from, peerId, generation, signal)`、`readSignals(member, cursor)` | 向指定对端发送协商消息，或从游标处读取事件。 |
| `SignalingClient` | `selectTransport(host, guestId, generation, viaRelay: ...)`、`relayUri` | 房主为已协商中继能力的连接确定本次路径。WebSocket 地址沿用信令地址的路径前缀。 |
| `RoomMembership` | `roomId`、`memberId`、`hostId`、`credential`、`generation`、`spec`、`isHost`、`relayEnabled`、构造器及 `fromJson()`、`toJson()` | 携带成员身份、凭据、连接代次和房间配置。 |
| `SignalEvent` | `SignalEvent(cursor, peerId, generation, signal, {left = false, relayEnabled = false, viaRelay})`、同名字段、`fromJson()`、`toJson()` | 入房事件的 `relayEnabled` 表示是否可选中继。路径选择事件的 `viaRelay` 为布尔值，其余事件为 `null`。 |
| `SignalingException`、`newCredential([int bytes = 24])` | `SignalingException(status, message)`、`status`、`message`、`transient` | 报告信令错误。网络问题、429 和服务端错误标为暂时错误。工具函数生成可用作请求 ID 的 URL 安全随机字符串。 |

### HTTP 信令服务

从已解析依赖的 `GameNet` 包目录运行 `dart run bin/signaling_server.dart [port] [bind-address] [allowed-web-origin] [--enable-relay]`。默认监听 `127.0.0.1:8787`，第三个参数接受需要直接跨源访问的网页 Origin。需要成员身份的 HTTP 接口使用 Bearer 凭据及 `X-GameNet-Generation` 请求头。建房及入房的 JSON 请求体需携带 `requestId`，长度至少 22 个字符。[服务端接口源码](../../Templates/project/packages/GameNet/bin/signaling_server.dart)

| 接口 | 用途 |
| --- | --- |
| `POST /rooms` | 接收 `spec`，登记房间并返回房主成员信息。 |
| `POST /rooms/{id}/join` | 申请加入。传入原成员凭据与代次可申请重连。 |
| `POST /rooms/{id}/signals` | 按 `peerId` 和 `generation` 转发 `signal`。 |
| `GET /rooms/{id}/signals?after=<cursor>` | 长轮询读取目标为当前成员的信令事件。 |
| `POST /rooms/{id}/transport` | 启用中继时，房主提交 `peerId`、`generation` 和 `viaRelay`。同一代允许重复同一选择。 |
| `GET /wire` | 启用中继时，升级为 WebSocket 并用首条消息认证。 |
| `POST /rooms/{id}/heartbeat` | 房主续订租约。 |
| `DELETE /rooms/{id}/members/{memberId}` | 主动退房或由房主移除来宾，可带目标 `generation` 查询参数。 |
| `DELETE /rooms/{id}` | 房主删除房间和待转发信令。 |

来宾同时经游戏通道和 HTTP 退房时，服务端会在房间内短暂保留退出记录（最多 16 条，5 秒）。成员 ID、凭据和代次均匹配时，重复退房返回成功。退房、销房或重连会唤醒已认证的旧长轮询并返回空列表。后续请求仍需通过身份验证。

### 可选的 WebSocket 中继

默认关闭。需要中继时，从已接入 workspace 的 GameNet 包目录启动服务。最后一个地址是实际网页的 Origin。

```sh
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080 --enable-relay
```

- 服务端须开启 `--enable-relay` 或 `serveSignaling(enableRelay: true)`。房主与来宾均需在下方 `NetSession` 构造中加入 `relayAfter: const Duration(seconds: 2),`，会话会在建房、加入和重连请求中声明 `relay: true`。任一方未开启时仅走直连。
- 房主优先尝试直连。若直连失败，或达到房主配置的时限仍未就绪，则选择中继。每名来宾的每个连接代次只确定一次路径。已连接后掉线按正常重连流程恢复并重新选路。中继时 `stats.peers` 的 `localIce` 和 `remoteIce` 均为 `websocket`。模拟与裁决仍由房主负责。
- 浏览器 Origin 须匹配配置，省略配置时检查同源。首条文本消息包含 `roomId`、`guestId`、`generation`、`credential`、`senderGeneration`，上限 1 KiB。WebSocket 地址不包含凭据。服务按房间、来宾和连接代次配对，双方各限一次，等待上限 9 秒。收到 `paired` 后可交换 UTF-8 文本消息，单条上限 `maxPacketBytes`（64 KiB）。每个服务实例最多接受 192 条中继连接。
- 中继服务可读到转发的游戏数据。仅在可信环境启用，部署时使用 HTTPS/WSS。反向代理须转发长轮询和 WebSocket 升级。例如客户端使用 `https://example.test/signal/` 时，将 `/signal/wire` 转发至服务端 `/wire`，并配置对外网页 Origin。

## 应用接入

应用实现游戏模拟及快照编码器，给 `NetSession<S>` 注入信令地址和 `WebRtcPeerFactory`。房主调用 `createRoom()` 并共享房间 ID，来宾调用 `joinRoom()`。每次宿主发布输入帧后，应用取一次动作快照并转换为 `NetInput`，再从 `samplePresentation()` 更新场景节点。失焦时调用 `pauseInput()`，恢复后调用 `resume()`，退房时等待 `close()`。可用 `confirmations` 按相同 tick 比较各端的摘要。

```dart
import 'package:game_net/game_net.dart';
import 'package:game_net_flutter/game_net_flutter.dart';

NetSession<S> createSession<S>(
  Uri signalingUrl,
  NetSimulation<S> simulation,
  SnapshotCodec<S> codec,
) => NetSession<S>(
  gameId: 'arena',
  simulationVersion: 1,
  signaling: SignalingClient(signalingUrl),
  peers: const WebRtcPeerFactory(),
  simulation: simulation,
  codec: codec,
);

Future<String> openFrameRoom<S>(NetSession<S> session) => session.createRoom(
  RoomSpec(gameId: 'arena', mode: SyncMode.frame, simulationVersion: 1),
);
```

## 目录结构图

```text
Templates/project/packages/GameNet/
├── README.md
├── analysis_options.yaml
├── bin/
│   ├── relay_server.dart
│   └── signaling_server.dart
├── flutter_adapter/
│   ├── analysis_options.yaml
│   ├── lib/
│   │   └── game_net_flutter.dart
│   ├── pubspec.yaml
│   └── test/
│       ├── factory_test.dart
│       └── webrtc_browser_test.dart
├── lib/
│   ├── game_net.dart
│   └── src/
│       ├── frame_sync.dart
│       ├── host_room.dart
│       ├── protocol.dart
│       ├── relay_peer.dart
│       ├── session.dart
│       ├── signaling/
│       │   ├── client.dart
│       │   ├── messages.dart
│       │   └── room_registry.dart
│       ├── simulation.dart
│       ├── state_sync.dart
│       ├── tick_clock.dart
│       └── transport.dart
├── pubspec.yaml
└── test/
    ├── relay_test.dart
    └── session_regression_test.dart
```

# GameNet

[English](README.md)

`game_net` 提供纯 Dart 的固定 tick、帧同步与状态同步、房间会话和 HTTP 信令客户端。Flutter 适配包 `game_net_flutter` 使用可靠、有序的 WebRTC DataChannel。应用可用同一个会话接入 Flame 或 Flutter Scene。

## 统一网络配置

Flutter 游戏用 `GameNet.createSession()` 创建会话。插件按 [GameNetConfig](lib/src/network_config.dart) 配置连接，每局独立创建信令客户端。游戏保留自己的 `gameId`、版本、模拟、快照编解码器和入房规则。创建房间时照常指定同步模式、人数和 tick 参数。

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

| 部署方式 | 默认信令地址或配置 |
| --- | --- |
| HTTPS 网页 | 当前站点根目录下的 `/signal/`，保留站点端口。反向代理需把 `/signal/rooms` 转给信令服务的 `/rooms`。 |
| HTTP 网页 | 当前主机的 `8787` 端口。使用同站点反向代理时可指定 `GAMENET_SIGNAL=/signal/`。 |
| 多款游戏共用公网服务 | 构建时统一传入 `--dart-define=GAMENET_SIGNAL=https://net.example.test/signal/`，将示例地址换成实际地址。第三方托管页面需允许访问该地址。 |
| 原生客户端 | 必须通过 `GAMENET_SIGNAL` 指定完整的 HTTP 或 HTTPS 地址。 |

构建参数在编译时生效，变更后需重新构建。HTTPS 页面只接受 HTTPS 信令地址。地址不能包含账号、密码、查询参数或片段。客户端不会从游戏页面的查询参数读取服务器地址。默认只使用本地 ICE 候选，可通过 `--dart-define=GAMENET_STUN=stun:net.example.test:3478` 指定一个 STUN 服务来辅助直连。

信令请求超时 15 秒，握手超时 12 秒，房主每 15 秒续租一次，对端超时 8 秒，断线保留席位 60 秒。游戏不用重复填写这些值。不同游戏可共用同一信令地址，各自保留唯一的 `gameId`。加入时客户端会核对游戏、协议版本和模拟版本。一个服务实例默认共用 256 个房间名额。

旧项目迁移时，将 `NetSession(...)` 换为 `GameNet.createSession(...)`，移除游戏内的地址解析、`signaling`、`peers` 和重复的超时设置。非默认端口或路径需先迁入构建配置。旧的底层构造函数仍可用。只替换插件文件不会自动迁移旧调用。离房时调用 `await session.close()` 即可。

## 启动信令

在已声明 GameNet 和所需适配包的游戏 workspace 根目录执行以下命令。

```sh
flutter pub get
cd packages/GameNet
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080
```

参数依次为端口、监听地址和可选的跨源网页 Origin。网页和 API 同源时可省略第三个参数。内置信令服务的第三个参数只能指定一个跨源网页来源。多款游戏分布在不同站点时，可分别代理同源的 `/signal/`，或由统一入口处理允许的网页来源。局域网测试需要监听可达的网卡地址，并让客户端使用该地址。正式部署将信令和网页置于同源 HTTPS 入口。服务在内存维护房间及信令队列，默认租约 60 秒。服务端默认关闭中继。

本插件的客户端默认先尝试 WebRTC 直连。如果信令服务启动时追加了 `--enable-relay`，且双方都允许中继，房主在直连失败或 2 秒内未建立通道时改用 WebSocket 转发。重连时重新尝试直连。服务端未开启中继或任一端禁用时，只尝试直连。

构建时用 `--dart-define=ENABLE_RELAY=false` 可关闭默认回退。调用方也可以显式传入 `relayAfter: null` 禁用回退，或传入大于零且小于 `handshakeTimeout` 的超时时间。中继服务能读取游戏消息，请使用可信服务。反向代理须允许信令路径下的 `wire` 升级到 WebSocket，HTTPS 入口对应 WSS。

## 接入宿主

1. 应用实现 `NetSimulation<S>` 和 `SnapshotCodec<S>`，并将两者传给 `GameNet.createSession<S>()`。保存的状态须可独立恢复，编码使用 JSON。帧同步需要确定性模拟和跨平台一致的摘要。
2. 房主用 `createRoom(RoomSpec(...))` 获取房间 ID，其他玩家用 `joinRoom(id)` 入房。用 `statusChanges` 更新连接状态。来宾断线时会尝试恢复原槽位，显式退房调用 `close()`。
3. 在 Flame 的 `update(dt)` 或 Flutter Scene 的 `onTick` 中，每份输入快照只提交一次。用 `quantizeAxis()` 量化轴值，将按键状态和边沿计数写进 `NetInput`，调用 `submitInput()`。会话在网络 tick 聚合边沿。失焦或退后台调用 `pauseInput()`，恢复后调用 `resume()`。
4. 从 `samplePresentation()` 读取本地状态和两个远端快照。状态房间用 `alpha` 对远端实体插值。本地实体用 `local`。帧同步房间所有实体使用同一预测状态。帧同步可通过 `committedEvents` 消费已确认的稳定事件 ID。状态同步的来宾可从应用定义的快照字段同步事件。
5. `stats` 提供 ICE 类型、输入序号、摘要和恢复诊断，`confirmations` 提供可在多个客户端按同一个 tick 对账的记录。每个客户端会话使用独立的 HTTP 客户端。退出房间后用新会话开始另一局。

房主可用 `allowNewGuest: () => lobbyOpen` 决定是否接纳新成员。拒绝时返回 `NetSession.admissionClosed`，已有席位的重连仍校验恢复凭据与连接代次。房主读取 `connectedMask` 得到在线席位，`reservedMask` 还包含断线保留的席位。最低位代表房主。来宾读取两者均为零。

默认使用本地 ICE 候选，四人房间最多三条直连。房主退出结束该局。房主在有效租约内可以短时失去信令，已连接的数据通道继续工作。新加入和重连需要有效的房间登记。状态同步使用全量 JSON 快照，单个游戏消息的 UTF-8 上限为 64 KiB。

## 输入时序与重连

两种同步模式都根据握手和心跳的往返时间调整输入提前量。`inputLead` 是提前量下限，可设为 1 到 `predictionWindow - 1`。若房主已推进到目标帧却没有确认对应输入，来宾会增加提前量。网络好转且确认恢复后，提前量逐步回落。

帧同步默认启用动态预测窗口。每名来宾独立计算窗口，初始值为 `inputLead + 2`，上限为房间配置的 `predictionWindow`，默认从 5 帧起步、最大 12 帧。握手后会立即根据往返时间调整。延迟或抖动增大时快速扩窗，连续三次采样所需窗口较小且输入确认持续推进后，每次采样最多缩小一帧。已排队的输入和预测历史会保留。状态同步始终使用房间配置的窗口大小。

例如，确认帧为 100、当前提前量为 3、实际窗口为 5 时，可连续发送目标帧 103、104、105。窗口满时保留尚未发送的按键，等待窗口重新开放。房主丢弃迟到的输入，经过 `predictionWindow` 帧仍无新输入生效时将该槽位切回中立，避免角色持续移动。

- 帧同步在局内恢复检查点时保留窗口和已排队的未来输入，新输入接在队尾。暂停或断线会清除本地预测并回到确认状态。重连成功后按新连接重新估算窗口。
- 状态同步按原目标帧预测和重演。间隔帧只延续有效的轴值和按住状态，按下、释放计数仅在目标帧生效。
- 重连从来宾检测到断线时开始计时，等待、信令重试、连接和握手共用 `reconnectGrace`。成功后保留槽位和输入序号，清空旧连接的预测队列，按新检查点重新排帧。到期后会话进入 `ended`，迟到的响应无法恢复该会话。

来宾可用 `stats.activePredictionWindow` 和 `stats.activeInputLead` 查看实际窗口和输入提前量，单位均为帧。用 `stats.tick` 查看本地模拟进度，用 `stats.confirmedTick` 和 `stats.confirmedSequence` 区分房间进度和输入确认进度。通过中继时，`stats.peers` 中的 `localIce` 和 `remoteIce` 均为 `websocket`。

会话入口见 [NetSession](lib/src/session.dart)。[信令](lib/src/signaling/session_signaling.dart)负责登记、续租和长轮询，[连接](lib/src/session_link.dart)管理协商、收发与超时，[来宾同步](lib/src/guest_sync.dart)管理输入调度、预测和检查点。游戏通过 [公开接口](../../../../Books/packages/GameNet.md) 接入。

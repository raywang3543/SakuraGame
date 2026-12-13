# GameNet

`game_net` 提供纯 Dart 的固定 tick、帧同步与状态同步、房间会话和 HTTP 信令客户端。Flutter 适配包 `game_net_flutter` 使用可靠、有序的 WebRTC DataChannel。应用可用同一个会话接入 Flame 或 Flutter Scene。

## 启动信令

在已声明 GameNet 和所需适配包的游戏 workspace 根目录执行以下命令。

```sh
flutter pub get
cd packages/GameNet
dart run bin/signaling_server.dart 8787 127.0.0.1 http://127.0.0.1:8080
```

参数依次为端口、监听地址和可选的跨源网页 Origin。网页和 API 同源时可省略第三个参数。局域网测试需要监听可达的网卡地址，并让客户端使用该地址。正式部署将信令和网页置于同源 HTTPS 入口。服务在内存维护房间及信令队列，默认租约 60 秒。默认仅使用 WebRTC DataChannel 传递游戏数据。

需要局域网中继时，给上面的命令追加 `--enable-relay`，并在房主和来宾的 `NetSession` 构造参数中都设置 `relayAfter: const Duration(seconds: 2)`。房主在直连失败或超时后选择 WebSocket 转发。若有一方未启用，仍只用直连。超时值须大于零且小于 `handshakeTimeout`。中继服务能读取游戏消息，请使用可信服务。反向代理须允许信令路径下的 `wire` 升级到 WebSocket，HTTPS 入口对应 WSS。

## 接入宿主

1. 应用实现 `NetSimulation<S>` 和 `SnapshotCodec<S>`，并创建一个持有模拟、`SignalingClient` 和 `WebRtcPeerFactory` 的 `NetSession<S>`。保存的状态须可独立恢复，编码使用 JSON。帧同步需要确定性模拟和跨平台一致的摘要。
2. 房主用 `createRoom(RoomSpec(...))` 获取房间 ID，其他玩家用 `joinRoom(id)` 入房。用 `statusChanges` 更新连接状态。来宾断线时会尝试恢复原槽位，显式退房调用 `close()`。
3. Flame 在 `super.update(dt)` 后读取已发布的输入帧。Flutter Scene 使用应用层的 `InputSceneHost.onInputFrame`。应用的 `NetInputBridge` 负责按发布帧去重和量化，会话在网络 tick 聚合边沿。失焦或退后台调用 `pauseInput()`，恢复后调用 `resume()`。
4. 从 `samplePresentation()` 读取本地状态和两个远端快照。状态房间用 `alpha` 对远端实体插值。本地实体用 `local`。帧同步房间所有实体使用同一预测状态。帧同步可通过 `committedEvents` 消费已确认的稳定事件 ID。状态同步的来宾可从应用定义的快照字段同步事件。
5. `stats` 提供 ICE 类型、输入序号、摘要和恢复诊断，`confirmations` 提供可在多个客户端按同一个 tick 对账的记录。每个客户端会话使用独立的 HTTP 客户端。退出房间后用新会话开始另一局。

房主可用 `allowNewGuest: () => lobbyOpen` 决定是否接纳新成员。拒绝时返回 `NetSession.admissionClosed`，已有席位的重连仍校验恢复凭据与连接代次。房主读取 `connectedMask` 得到在线席位，`reservedMask` 还包含断线保留的席位。最低位代表房主。来宾读取两者均为零。

默认使用本地 ICE 候选，四人房间最多三条直连。房主退出结束该局。房主在有效租约内可以短时失去信令，已连接的数据通道继续工作。新加入和重连需要有效的房间登记。状态同步使用全量 JSON 快照，单个游戏消息的 UTF-8 上限为 64 KiB。

## 验证

在 `GameNet` 执行 `dart test`。在 `flutter_adapter` 执行 `flutter test`，另用 `flutter test --platform chrome test/webrtc_browser_test.dart` 验证真实 WebRTC。Chrome 测试主机须允许形成可用的本地 ICE 候选对。若无头环境中无法配对，可在专用测试浏览器同时使用 `--use-fake-device-for-media-stream`、`--use-fake-ui-for-media-stream`，为此测试传入 `--dart-define=GAMENET_FAKE_MEDIA_FIXTURE=true`。该测试会请求模拟音频轨，游戏本身无需为联机申请麦克风权限。

用 `stats.peers` 核对传输方式。通过中继时，`localIce` 和 `remoteIce` 均为 `websocket`。仓库内的接口说明见 `Books/packages/GameNet.md`。

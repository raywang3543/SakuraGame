# Bilibili Toy 发布适配

[English](README.md)

[release-game](../../../Skills/release-game/SKILL.md) 只在打包 Toy 时读取本目录。这里保存 SakuraGame 的适配代码，官方 SDK 由[网页桥接](assets/toy-safe-area.js)在运行时异步加载。平台接口参见 [Toy SDK 安全区说明](https://www.bilibili.com/toy/publish/sdk#safe-area)。

## 接入游戏前景

1. 在独立发布副本中参考 [example/main.dart](example/main.dart) 修改游戏。示例按放入 Flutter 应用的 `lib/main.dart` 编写，仅供演示。独立运行示例时需在应用的 `dependencies` 中声明 `material_ui: ^1.13.0`。接入游戏时保留实际游戏入口，在使用前景组件的文件中按相对路径导入 [toy/safe_area.dart](lib/toy/safe_area.dart)。
2. 将全屏背景、3D 相机、全屏遮罩和世界特效放在外层。用 `ToySafeArea(builder: (context, insets) => ...)` 包住菜单、指南、弹窗、HUD、虚拟按钮与摇杆。组件已扣除四边空间，内部用 `LayoutBuilder` 的实际约束布局，避免重复添加边距。需要逻辑画布时对可用宽高等比缩放。
3. Flutter 控件使用局部触点。直接读取 DOM 坐标时先减左上偏移，再除以界面缩放，绘制与命中共用同一变换。全屏相机投影、准星和世界标记按完整视口计算，再转为局部坐标。横竖屏切换和边距变化时重算。

[打包脚本](toy_web.py) 将 [lib/toy/](lib/toy/) 复制到临时 Flutter 应用的同名目录。若要在构建前单独分析或调试，可先将该目录复制到独立发布副本，调试 Web 时使用 `--dart-define=BILIBILI_TOY=true`，实际桥接验证使用脚本生成的 Web 包。不要把这些公共文件写入游戏补丁。

## 必接的玩家输入检测

每个 Toy 包都必须接入 [checkInputSafety](https://www.bilibili.com/toy/publish/sdk#api-checkinputsafety)。打包时自动复制 [ToyText](lib/toy/text.dart) 并检查网页桥接。官方 SDK 加载后，桥接用 `toy.isSupport('checkInputSafety')` 探测支持情况。无需额外初始化。没有自由文本的游戏到此为止，无需增加输入框或发送测试文本。能力探测无法代替真实提交的检测，也无法控制平台水印。

有自由文本时，逐一检查昵称、留言、聊天、粘贴和自定义输入界面。在每个提交入口调用 `ToyText.checkInputSafety`，只允许通过检测的那份文本进入存档、公开展示或后续请求。检测期间禁止重复提交，内容改变后重新检测。参考[示例中的 _TextDemo](example/main.dart)。

```dart
import 'toy/text.dart';

Future<String> submitNote(String value, Future<void> Function(String) save) async {
  final text = value.trim();
  if (text.isEmpty) return '请输入留言';
  try {
    final result = await ToyText.checkInputSafety(text: text, scene: 'note.send');
    if (result == ToyInputSafety.rejected) return '请修改留言';
    if (!result.passed) return '暂时无法检测，请稍后重试';
  } on ArgumentError {
    return '请输入更短的留言';
  } on ToyTextException catch (e) {
    return e.type == 'not_logged_in' ? '请先登录' : '暂时无法检测，请稍后重试';
  }
  await save(text);
  return '已保存';
}
```

- `text` 为 1 至 16384 个 UTF-8 字节。可选的 `scene` 为 1 至 64 个字符，仅允许字母、数字和 `_.:-`，例如 `chat.send`。同次提交的多个字段可合并检测，禁止逐键检测、轮询和自动重试。
- 只有 `status == 'ok'` 且 `passed == true` 才通过。拒绝时提示修改，不可用、响应异常、未登录、限流（`307044`）或 SDK 缺失时保留草稿并阻止提交。其他玩法继续可用。`ToyText.supportsInputSafety()` 可用于查询支持情况。

## 按需接入 AI 对话

[llmChat](https://www.bilibili.com/toy/publish/sdk#api-llmchat) 由作者在发布后台「AI 接口」配置密钥、开启作品权限并设置额度。费用由作者承担。不要将密钥放入游戏。需要玩家登录，作者预览不可用。`ToyText.supportsChat()` 只检查接口支持情况，无法验证配额和授权。

- 在玩家明确发起对话并且新输入检测通过后调用 `ToyText.llmChat(messages: [(role: ToyChatRole.user, content: text)], maxTokens: 128)`。该方法接收完整的消息列表，不会自动重复调用输入检测。支持 `system`、`user`、`assistant` 三种角色，1 至 50 条非空消息，至少一条用户消息，合计最多 20000 个 UTF-16 码元。可选 `maxTokens` 范围为 1 至 2048，`temperature` 为 0 至 2。
- 非流式返回 `ToyChatReply`，字段包括 `content`、`finishReason`、`usage.inputTokens` 和 `usage.outputTokens`。平台审核传入消息，模型输出由游戏负责约束和检查。
- 参数错误抛出 `ArgumentError`。平台错误通过 `ToyTextException` 保留 `type`、`code`、`message` 和 `llmCode`。处理 `no_credential`、`not_login`、`rate_limited`、`up_quota_exceeded`、`content_rejected` 等情况。不要自动重发计费请求或记录玩家原文。

## 查询关注与视频互动

按需在独立 Toy 发布副本中导入 [toy/interaction.dart](lib/toy/interaction.dart)。两个接口共用现有 SDK，只在调用时查询，不会自动关注、点赞、投币或收藏。需要登录，不弹出用户数据确认框。支持 B 站 App 和电脑网页端，外部手机浏览器返回 `unsupported`。

- [`ToyInteraction.getAuthorRelation()`](https://www.bilibili.com/toy/publish/sdk#api-getauthorrelation) 返回当前玩家与**当前 Toy 作者**的关系 `ToyAuthorRelation`。仅 `status == 'ok'` 时提供 `data`，包含关注 `isFollowing`、本人 `isAuthor`、老粉 `isOldFan`、粉丝勋章 `hasFanMedal` 和包月充电 `isCharging`。可选字段为 `followTime`、`fanMedalName`、`fanMedalLevel`、`isFanMedalActive`。判断具体充电档位请用 [ToyCharge](#接入充电)。
- [`ToyInteraction.getVideoUserActions`](https://www.bilibili.com/toy/publish/sdk#api-getvideouseractions) 查询作者本人或参与联合投稿的视频。传 `aids: [aid]` 或 `videos: [ToyVideoRef.bvid(bvid), ToyVideoRef.aid(aid)]`，两种写法二选一，每批 1 至 50 项。aid 必须为 JS 安全范围内的正整数，BV 号区分大小写。参数错误会在请求前抛出 `ArgumentError`。
- 返回的 `ToyVideoUserActions` 包含整体 `status` 与只读 `items`。整体为 `ok` 或 `partial` 时，按 `aid` 或 `bvid` 匹配目标，避免 SDK 合并重复视频后下标错位。`ref` 可回显传入的视频标识。仅单项状态为 `ok` 时，点赞 `liked`、投币数 `coinCount` 和收藏 `favorited` 才有值。失败项保留 `author_mismatch`、`video_not_found`、`video_invisible` 等状态，互动字段为 `null`。其他整体状态返回空列表。

`false` 表示条件未满足，`null` 表示无法确认。区分未登录 `unauthorized`、拒绝授权 `denied`、不支持 `unsupported` 和服务不可用。平台异常 `ToyInteractionException` 保留 `type`、`code`、`message`，包括限流码 `307044`。非 Toy 构建或桥接缺失时抛出 `unavailable`，查询成功但响应格式异常时抛出 `invalid_response`。

### 跳转主页和视频并在返回时解锁

只需打开页面时，调用 `ToyInteraction.openSpace(mid: mid)` 或 `ToyInteraction.openVideo(bvid: bvid)`。两者通过 [toy.navigate](https://www.bilibili.com/toy/publish/sdk#api-navigate) 跳转，分别接收纯数字 UID 字符串和区分大小写的 BV 号。不要传完整网址。参数无效时抛出 `ArgumentError`。在玩家点击回调中直接调用，前面不要加 `await`。SDK 未就绪时请提示玩家稍后再点。跳转成功只表示请求已受理，关注、点赞仍由玩家操作。

需要返回后自动复查时，使用 [ToyInteractionUnlock](lib/toy/interaction_unlock.dart)。默认只要求关注当前 Toy 作者。下面的示例还要求点赞作者投稿或参与联合投稿的指定视频。只要求点赞时，同时设置 `requireFollow: false` 和 `likeBvid`。

```dart
import 'toy/interaction.dart';

ToyInteractionUnlock createBonus({
  required String bvid,
  required bool saved,
  required void Function() grantOnce,
  required void Function() redraw,
}) => ToyInteractionUnlock(
  likeBvid: bvid,
  initiallyUnlocked: saved,
  onUnlock: grantOnce,
  onChanged: redraw,
);
```

1. 在 `initState` 中创建一次 `bonus`。把“去关注”绑定到 `() => bonus.openSpace(mid: mid)`，传当前 Toy 作者 UID。把“去点赞”绑定到 `bonus.openVideo`，它使用与查询相同的 BV 号。用 `onChanged` 刷新 `busy`、`following`、`liked` 和 `error`。
2. 跳转后，页面从隐藏恢复可见或从浏览器缓存恢复时，控制器复查一次全部所需条件。仅当本次查询都成功且条件均为 `true` 时才触发 `onUnlock`。保留“重新检测”按钮，绑定 `bonus.check`，供客户端未发出返回事件、页面重建或状态尚未同步时使用。不轮询、不自动重试。
3. 每个实例最多触发一次解锁。游戏按玩家和奖励 ID 去重保存，重建时用 `initiallyUnlocked` 恢复。销毁界面、更换玩家或规则时调用 `bonus.dispose()`，停止监听并忽略迟到的响应。按 [Toy 官方 FAQ](https://www.bilibili.com/opus/1241171666570051585) 保留无需互动即可体验的基础内容，查询失败时保留进度。前端判断只用于附加体验。

[Flutter 示例](example/main.dart) 默认只检测关注，奖励仅保存在内存中。构建示例时用 `--dart-define=TOY_DEMO_MID=<作者UID>` 启用主页按钮，用 `--dart-define=TOY_DEMO_BVID=<作者视频BV号>` 增加视频按钮和点赞条件。

## 接入排行榜

在独立发布副本的 `lib/main.dart` 中导入 `toy/leaderboard.dart`。排行榜与安全区共用一个 SDK，打包脚本会复制 [Dart 接口](lib/toy/leaderboard.dart) 并嵌入桥接。游戏自行决定计分规则和界面，接入后不会自动上报。可运行[示例](example/main.dart)查看前十名和个人排名。

| ToyLeaderboard 方法 | 返回值与用途 |
| --- | --- |
| `submitScore(score: finalScore)` | 返回平台合并本局成绩后的总榜最高分。需登录，首次上报由平台确认用户数据。 |
| `getRankList(limit: 10)` | 返回 `List<ToyRankItem>`，每项含 `rank`、`score`、`nickname` 和 `avatar`。游客可读。 |
| `getRankInfo(limit: 10)` | 返回 `list` 和当期去重参与人数 `total`。游客可读。旧宿主页不支持时自动改读普通榜单，`total` 为 `null`。 |
| `getMyRank()` | 返回 `ranked`、`rank`、`score`。需登录，用 `ranked` 判断是否上榜，零分和负分都有效。 |
| `clearScore(boards: [1, 3])` | **清除本人在选定榜位所有周期的成绩**。需登录，调用时必须明确传入非空榜位列表。 |

- `board` 默认为 1，可选 1 至 5。三个查询接口均可指定 `period`，默认 `ToyRankPeriod.all`，另有 `month`、`week`、`day`。榜单的 `limit` 可选 1 至 100，省略时由平台决定。
- 在一局结算时提交一次绝对分数，整数范围为 -16777216 至 16777215。高分优先，同分时先达成者靠前。只在打开榜单或手动刷新时读取，复用结果，避免轮询、自动重试和在 `build()` 内调用。
- 参数越界会抛出 `ArgumentError`（包括 `RangeError`）。平台失败时捕获 `ToyRankException`，可读取 `type`、`code` 和 `message`。错误码 `307044` 表示限流，应提示稍后再试。非 Toy 构建、桥接缺失或 SDK 加载失败时，`type` 为 `unavailable`，游戏可保留本地结算结果。

```dart
import 'toy/leaderboard.dart';

// 从结算事件调用，避免网络异常影响本局结算。
Future<int?> uploadResult(int finalScore) async {
  try {
    return await ToyLeaderboard.submitScore(board: 1, score: finalScore);
  } on ToyRankException {
    return null;
  }
}

// 打开周榜时调用，个人名次单独获取，游客也能看榜。
Future<List<ToyRankItem>> weeklyTopTen() => ToyLeaderboard.getRankList(
  board: 1,
  period: ToyRankPeriod.week,
  limit: 10,
);
```

[官方排行榜文档](https://www.bilibili.com/toy/publish/sdk#api-submitscore) · [调用频率建议](https://github.com/bilibili/toy/blob/main/skills/toy/references/content-checklist.md)

## 接入充电

仅在用户明确要求时，在 Toy 独立发布副本中导入 [`toy/charge.dart`](lib/toy/charge.dart)。打包脚本与安全区、排行榜共用一次 SDK 加载，不自动查询、订阅或打开收银台。参考 [Flutter 示例](example/main.dart) 的 `_ChargeDemo`。示例中的 600 分仅用于演示，实际档位由用户指定。

| ToyCharge 方法 | 用途 |
| --- | --- |
| [`getChargeUnlock(minPrice: price)`](https://www.bilibili.com/toy/publish/sdk#api-getchargeunlock) | 查询当前玩家对该 Toy 作者的包月充电档位，返回 `ToyChargeUnlock`。 |
| [`onChargeUnlockChange(listener)`](https://www.bilibili.com/toy/publish/sdk#api-onchargeunlockchange) | 首次查询后订阅，回调参数与查询结果同型。保存并在离开时调用返回的取消函数。返回 `null` 时提供手动刷新。 |
| [`openChargePanel(minPrice: price)`](https://www.bilibili.com/toy/publish/sdk#api-openchargepanel) | 在玩家点击事件中直接打开平台收银台。完成只表示已拉起，不提供付款凭证。 |

- `minPrice` 为整数分，范围 1 至 1,000,000，越界抛出 `RangeError`。例如 12 元传 1200。显示金额、查询门槛和收银台预选档位应保持一致。
- 仅 `status == 'ok'` 时 `unlocked` 才有布尔值。仅 `true` 表示达标，`false` 表示未达标。其他情况为 `null`，不可发放权益或提示玩家再次付费。区分 `unauthorized`（未登录）、`denied`（拒绝授权）、`unsupported`（含预览环境）和服务异常。
- 收银台按钮防连点，点击后直接调用，不先等待查询。SDK 在页面重新可见时按**最近查询的档位**复查，仅状态变化时回调。多档位不要共用同一回调发放权益。切换前取消订阅，串行查询并为当前档位重新订阅。局部更新 UI，不轮询或整页刷新。
- 调用失败捕获 `ToyChargeException`，保留 `type`、`code` 和 `message`。非 Toy 构建或桥接缺失时为 `unavailable`，限流码为 `307044`。保留基础玩法，按需提示稍后重试。前端状态只用于展示和游戏内判断，不能作为可信交易记录。

## 运行与构建检查

- 桥接启动时读取 `getContainerState()`，通过 `onContainerChange` 更新，页面触发 `pagehide` 时取消订阅，`pageshow` 后重连。四边均为 CSS 像素，零值有效，无需再减胶囊高度或除以 DPR。SDK 不可用时回退到 Flutter 的 `MediaQuery.padding`。
- 打包时检测重复引入 SDK 和编译产物缺失桥接引用，处理子目录资源路径、入口大小、Flutter Scene 着色器扩展名及其索引。
- 在仓库根目录运行以下回归测试。

```sh
python3 -B -m unittest discover -s Templates/SDK/bilibiliToy/tests
dart --enable-asserts Templates/SDK/bilibiliToy/tests/text_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/interaction_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/leaderboard_test.dart
dart --enable-asserts Templates/SDK/bilibiliToy/tests/charge_test.dart
node --test Templates/SDK/bilibiliToy/tests/*.test.mjs
```

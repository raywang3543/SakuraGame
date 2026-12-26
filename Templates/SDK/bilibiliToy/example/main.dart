// 示例入口仅供独立测试。实际游戏保留自己的入口和结算逻辑。
import 'package:material_ui/material_ui.dart';

import 'toy/charge.dart';
import 'toy/interaction.dart';
import 'toy/leaderboard.dart';
import 'toy/safe_area.dart';
import 'toy/text.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 游戏场景和相机始终占满视口。
            const ColoredBox(color: Color(0xff15273a)),
            ToySafeArea(
              builder: (context, insets) => ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text('安全区 $insets'),
                  const _TextDemo(),
                  const _InteractionDemo(),
                  const _RankDemo(),
                  // 仅作示例。实际接入使用用户指定的包月档位，单位为分。
                  const _ChargeDemo(minPrice: 600),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

// 仅示例提供输入框。无自由文本的游戏无需添加输入框或提交占位文本。
class _TextDemo extends StatefulWidget {
  const _TextDemo();

  @override
  State<_TextDemo> createState() => _TextDemoState();
}

class _TextDemoState extends State<_TextDemo> {
  final input = TextEditingController();
  bool busy = false;
  String result = '';

  Future<void> submit({required bool chat}) async {
    final text = input.text.trim();
    if (busy || text.isEmpty) return;
    setState(() {
      busy = true;
      result = '正在检测…';
    });
    try {
      final check = await ToyText.checkInputSafety(text: text, scene: 'demo');
      if (!mounted) return;
      if (!check.passed) {
        result = check == ToyInputSafety.rejected ? '请修改内容' : '检测暂不可用，请稍后重试';
        return;
      }
      if (!chat) {
        result = '检测通过';
        return;
      }
      final reply = await ToyText.llmChat(
        messages: [
          (role: ToyChatRole.system, content: '请只提供简短、友善且适合全年龄的拼图提示。'),
          (role: ToyChatRole.user, content: text),
        ],
        maxTokens: 128,
      );
      result = reply.content;
    } on ArgumentError {
      result = '请缩短输入内容';
    } on ToyTextException catch (error) {
      result = switch (error.llmCode ?? error.type) {
        'not_login' || 'not_logged_in' => '请登录后重试',
        'no_credential' => '作者尚未开通 AI',
        'up_quota_exceeded' => '今日 AI 次数已用完',
        'content_rejected' => '请修改内容',
        'unsupported' => '当前环境不支持此功能',
        _ => '暂不可用，请稍后重试',
      };
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      TextField(
        controller: input,
        enabled: !busy,
        decoration: const InputDecoration(labelText: '拼图问题'),
      ),
      Wrap(
        children: [
          TextButton(
            onPressed: busy ? null : () => submit(chat: false),
            child: const Text('仅检测文本'),
          ),
          TextButton(
            onPressed: busy ? null : () => submit(chat: true),
            child: const Text('检测后提问 AI（消耗作者额度）'),
          ),
        ],
      ),
      Text(result),
    ],
  );
}

// 仅用于演示。未指定作者视频时只查询关注状态。
class _InteractionDemo extends StatefulWidget {
  const _InteractionDemo();

  @override
  State<_InteractionDemo> createState() => _InteractionDemoState();
}

class _InteractionDemoState extends State<_InteractionDemo> {
  static const mid = String.fromEnvironment('TOY_DEMO_MID');
  static const bvid = String.fromEnvironment('TOY_DEMO_BVID');
  late final ToyInteractionUnlock bonus;
  bool extraCharacter = false;

  @override
  void initState() {
    super.initState();
    bonus = ToyInteractionUnlock(
      likeBvid: bvid.isEmpty ? null : bvid,
      initiallyUnlocked: extraCharacter,
      onUnlock: () {
        // 实际游戏按玩家和奖励 ID 保存，重复写入也只解锁一次。
        extraCharacter = true;
      },
      onChanged: () => setState(() {}),
    );
  }

  @override
  void dispose() {
    bonus.dispose();
    super.dispose();
  }

  String failure(ToyInteractionException error) {
    if (error.code == 307044) return '请求频繁，请稍后再试';
    return switch (error.type) {
      'unauthorized' || 'not_logged_in' => '请登录后再检测',
      'unsupported' => '请在 B 站 App 或电脑端检测',
      'invalid_param' => '请核对作者 UID 或视频 BV 号',
      'author_mismatch' ||
      'video_not_found' ||
      'video_invisible' => '请核对作者视频和可见性',
      _ => '暂时无法确认，请稍后重新检测',
    };
  }

  @override
  Widget build(BuildContext context) {
    if (extraCharacter) return const Text('额外角色已解锁');
    return Column(
      children: [
        Text(bvid.isEmpty ? '关注作者解锁额外角色' : '关注作者并点赞指定视频，解锁额外角色'),
        Wrap(
          children: [
            TextButton(
              onPressed: mid.isEmpty || bonus.busy || bonus.following == true
                  ? null
                  : () => bonus.openSpace(mid: mid),
              child: Text(switch (bonus.following) {
                true => '已关注',
                false => mid.isEmpty ? '未关注' : '去关注',
                null => mid.isEmpty ? '关注状态待检测' : '前往作者主页',
              }),
            ),
            if (bvid.isNotEmpty)
              TextButton(
                onPressed: bonus.busy || bonus.liked == true
                    ? null
                    : bonus.openVideo,
                child: Text(switch (bonus.liked) {
                  true => '已点赞',
                  false => '去点赞',
                  null => '前往指定视频',
                }),
              ),
            TextButton(
              onPressed: bonus.busy ? null : bonus.check,
              child: const Text('重新检测'),
            ),
          ],
        ),
        if (bonus.busy) const Text('请稍候…'),
        if (bonus.error case final error?) Text(failure(error)),
      ],
    );
  }
}

class _ChargeDemo extends StatefulWidget {
  const _ChargeDemo({required this.minPrice});

  final int minPrice;

  @override
  State<_ChargeDemo> createState() => _ChargeDemoState();
}

class _ChargeDemoState extends State<_ChargeDemo> {
  VoidCallback? stop;
  ToyChargeUnlock? result;
  String? error;
  bool busy = false;

  Future<void> check() async {
    if (busy) return;
    stop?.call();
    stop = null;
    setState(() {
      busy = true;
      result = null;
      error = null;
    });
    try {
      result = await ToyCharge.getChargeUnlock(minPrice: widget.minPrice);
      if (!mounted) return;
      stop = ToyCharge.onChargeUnlockChange((next) {
        if (!mounted) return;
        setState(() {
          result = next;
          error = null;
        });
      });
    } on ToyChargeException catch (e) {
      error = e.code == 307044 ? '请求频繁，请稍后再试' : '暂时无法查询充电状态';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> open() async {
    if (busy || result?.unlocked != false) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      // 直接在点击事件中拉起。返回时由监听或手动刷新确认档位。
      await ToyCharge.openChargePanel(minPrice: widget.minPrice);
    } on ToyChargeException catch (e) {
      error = e.code == 307044 ? '请求频繁，请稍后再试' : '未能打开收银台，请稍后再试';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    stop?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final price = (widget.minPrice / 100).toStringAsFixed(2);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(),
        Text('作者包月充电 · $price 元档'),
        if (result case final state?)
          Text(switch (state.unlocked) {
            true => '已达到该档位，感谢支持！',
            false => '尚未达到该档位',
            null => switch (state.status) {
              'unauthorized' => '请先登录 B 站',
              'denied' => '未授权读取充电状态',
              'unsupported' => '当前环境不支持充电查询',
              _ => '暂时无法确认档位，请稍后再试',
            },
          }),
        if (error != null) Text(error!),
        Wrap(
          spacing: 12,
          children: [
            OutlinedButton(
              onPressed: busy ? null : check,
              child: Text(result == null ? '查询充电状态' : '刷新充电状态'),
            ),
            if (result?.unlocked == false)
              FilledButton(
                onPressed: busy ? null : open,
                child: const Text('去充电'),
              ),
          ],
        ),
      ],
    );
  }
}

// 只在点击时读取。游客可看榜单，查个人名次失败时仍保留榜单。
class _RankDemo extends StatefulWidget {
  const _RankDemo();

  @override
  State<_RankDemo> createState() => _RankDemoState();
}

class _RankDemoState extends State<_RankDemo> {
  ToyRankInfo? info;
  String? mine;
  String? error;
  bool loading = false;

  Future<void> read({required bool personal}) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      if (personal) {
        final result = await ToyLeaderboard.getMyRank();
        mine = result.ranked
            ? '第 ${result.rank} 名 · ${result.score} 分'
            : '尚未上榜';
      } else {
        info = await ToyLeaderboard.getRankInfo(limit: 10);
      }
    } on ToyRankException catch (e) {
      error = e.code == 307044 ? '请求频繁，请稍后再试' : '读取失败（${e.type}）';
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          children: [
            FilledButton(
              onPressed: loading ? null : () => read(personal: false),
              child: const Text('总榜前十'),
            ),
            OutlinedButton(
              onPressed: loading ? null : () => read(personal: true),
              child: const Text('我的排名'),
            ),
          ],
        ),
        if (loading) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (mine != null) Text(mine!),
        if (info case final board?) ...[
          if (board.total != null) Text('参与人数 ${board.total}'),
          if (board.list.isEmpty) const Text('暂无成绩'),
          for (final item in board.list)
            Text('${item.rank}. ${item.nickname} · ${item.score} 分'),
        ],
      ],
    );
  }
}

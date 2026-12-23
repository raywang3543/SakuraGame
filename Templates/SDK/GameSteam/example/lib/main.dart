import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:game_steam/game_steam.dart';
import 'package:material_ui/material_ui.dart';

const appId = int.fromEnvironment('STEAM_APP_ID', defaultValue: 480);
const accent = Color(0xff60edc5);
const dim = Color(0xff9fb1c3);

void main() => runApp(
  MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      brightness: Brightness.dark,
      colorSchemeSeed: accent,
      scaffoldBackgroundColor: const Color(0xff0c131d),
    ),
    home: const Diagnostics(),
  ),
);

class Diagnostics extends StatefulWidget {
  const Diagnostics({super.key});
  @override
  State<Diagnostics> createState() => _DiagnosticsState();
}

class _DiagnosticsState extends State<Diagnostics> {
  final steam = GameSteam.instance;
  final keyInput = TextEditingController(
    text: appId == 480 ? 'ACH_WIN_ONE_GAME' : '',
  );
  SteamStatus? status;
  bool busy = false;
  String? result;
  String report = '';
  String time = '—';

  @override
  void initState() {
    super.initState();
    check();
  }

  @override
  void dispose() {
    steam.stopCallbacks();
    keyInput.dispose();
    super.dispose();
  }

  Future<void> check({bool achievement = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      result = null;
    });
    try {
      final current = await steam.connect(appId);
      final key = keyInput.text.trim();
      String? message;
      if (achievement && current.connected && current.stats) {
        message = switch (steam.isUnlocked(key)) {
          true => '已解锁',
          false => '未解锁',
          null => '读取失败，请核对成就 API 名称或稍后重试',
        };
      }
      final now = DateTime.now();
      report = jsonEncode({
        'at': now.toUtc().toIso8601String(),
        'os': Platform.operatingSystem,
        ...current.toJson(),
        if (message != null) 'achievement': {key: message},
      });
      debugPrint('GAME_STEAM $report');
      if (mounted) {
        setState(() {
          status = current;
          result = message;
          time = now.toIso8601String().substring(11, 19);
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          result = e.toString();
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
        });
      }
    }
  }

  Widget line(String label, String value, bool ok) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(
      children: [
        Icon(
          ok ? Icons.check_circle_outline : Icons.remove_circle_outline,
          size: 18,
          color: ok ? accent : dim,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(label)),
        Text(value, style: TextStyle(color: ok ? accent : dim)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final s = status;
    final actual = s?.identity?.appId;
    final connected = s?.connected == true;
    final online = s?.online == true;
    final stats = s?.stats == true;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.sports_esports_outlined,
                      color: accent,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    const Text(
                      'GameSteam',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${Platform.isMacOS ? "macOS" : "Windows"}   /   AppID $appId',
                      style: const TextStyle(color: dim),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: const Color(0xff152232),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        busy
                            ? '正在检测…'
                            : online
                            ? 'Steam 已连接'
                            : connected
                            ? '客户端已连接，账号离线'
                            : '未能连接 Steam',
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Divider(height: 28, color: Color(0xff324354)),
                      line(
                        '实际 AppID',
                        actual?.toString() ?? '未读取',
                        actual == appId,
                      ),
                      line(
                        'Steam 用户',
                        connected ? (online ? '在线' : '离线') : '未验证',
                        online,
                      ),
                      line('成就与统计接口', stats ? '可用' : '未就绪', stats),
                      if (s?.error != null)
                        SelectableText('${s!.error}\n请检查客户端登录、动态库和应用授权。'),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: keyInput,
                        onChanged: (_) => setState(() => result = null),
                        decoration: const InputDecoration(
                          labelText: '成就 API 名称',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: busy || !stats || keyInput.text.trim().isEmpty
                          ? null
                          : () => check(achievement: true),
                      child: const Text('查询成就'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  result ?? '只读检查，不会解锁或重置成就。',
                  style: const TextStyle(color: dim),
                ),
                const SizedBox(height: 22),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: busy ? null : () => check(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('重新检测'),
                    ),
                    TextButton.icon(
                      onPressed: busy || report.isEmpty
                          ? null
                          : () async {
                              final messenger = ScaffoldMessenger.of(context);
                              await Clipboard.setData(
                                ClipboardData(text: report),
                              );
                              if (mounted) {
                                messenger.showSnackBar(
                                  const SnackBar(
                                    content: Text('已复制报告，不含账号 ID'),
                                  ),
                                );
                              }
                            },
                      icon: const Icon(Icons.copy_outlined, size: 17),
                      label: const Text('复制报告'),
                    ),
                    Text('上次检测  $time', style: const TextStyle(color: dim)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

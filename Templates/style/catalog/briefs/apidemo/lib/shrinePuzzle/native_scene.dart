import 'dart:io';

import 'package:flutter/widgets.dart';

class PuzzleSurface extends StatelessWidget {
  const PuzzleSurface({super.key});

  Future<void> _launch() async {
    final app = File(Platform.resolvedExecutable).parent;
    final path = Platform.isMacOS
        ? '${app.parent.path}/Frameworks/App.framework/Resources/flutter_assets'
        : '${app.path}/data/flutter_assets';
    final html = '$path/lib/shrinePuzzle/play.html';
    if (!File(html).existsSync()) return;
    if (Platform.isMacOS) {
      await Process.run('/usr/bin/open', [html]);
    } else if (Platform.isWindows) {
      await Process.run('explorer.exe', [html]);
    } else if (Platform.isLinux) {
      await Process.run('xdg-open', [html]);
    }
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff123c42),
    child: Center(
      child: GestureDetector(
        onTap: _launch,
        child: const Padding(
          padding: EdgeInsets.all(22),
          child: Text(
            '春日神社 · 立体拼图\n在桌面浏览器中打开 Web 版 ↗',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xffffe8b9), fontSize: 18, height: 2),
          ),
        ),
      ),
    ),
  );
}

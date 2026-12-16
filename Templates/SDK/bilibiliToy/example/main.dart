// 示例入口仅供独立测试。实际游戏只需在发布副本中接入前景层。
import 'package:flutter/material.dart';

import 'toy/safe_area.dart';

void main() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // 游戏场景和相机始终占满视口。
            const ColoredBox(color: Color(0xff15273a)),
            ToySafeArea(
              builder: (context, insets) => Align(
                alignment: Alignment.topLeft,
                child: Text(
                  '安全区 $insets',
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

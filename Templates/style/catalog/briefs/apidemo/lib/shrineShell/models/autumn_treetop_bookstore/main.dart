import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '秋日树顶书店 · 曲面拼图',
    home: PuzzleGame(
      model: AutumnTreetopBookstore(),
      icon: Icons.menu_book_rounded,
      framing: (yaw: -0.86, pitch: 0.52, expandedSpan: 24.7),
    ),
  ),
);

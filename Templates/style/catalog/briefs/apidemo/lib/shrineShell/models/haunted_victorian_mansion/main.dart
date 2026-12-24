import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '幽灵维多利亚庄园 · 曲面拼图',
    home: PuzzleGame(
      model: HauntedVictorianMansion(),
      icon: Icons.castle_rounded,
      framing: (yaw: -0.24, pitch: 0.25, expandedSpan: 21.4),
    ),
  ),
);

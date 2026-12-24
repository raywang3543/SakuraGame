import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '烘焙坊橱窗 · 曲面拼图',
    home: PuzzleGame(
      model: BakeryWindowTreats(),
      icon: Icons.bakery_dining_rounded,
      framing: (yaw: -0.32, pitch: 0.28, expandedSpan: 19.1),
    ),
  ),
);

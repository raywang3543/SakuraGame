import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '最后一节车厢 · 曲面拼图',
    home: PuzzleGame(
      model: TheLastCarriage(),
      icon: Icons.train_rounded,
      framing: (yaw: -0.33, pitch: 0.46, expandedSpan: 20.9),
    ),
  ),
);

import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '树脂港湾 · 曲面拼图',
    home: PuzzleGame(
      model: ResinHarbor(),
      icon: Icons.sailing_rounded,
      framing: (yaw: -0.49, pitch: 0.59, expandedSpan: 20.8),
    ),
  ),
);

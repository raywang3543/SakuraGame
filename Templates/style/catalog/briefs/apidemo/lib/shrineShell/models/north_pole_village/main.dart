import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '北极圣诞村 · 曲面拼图',
    home: PuzzleGame(
      model: NorthPoleVillage(),
      icon: Icons.ac_unit_rounded,
      framing: (yaw: -0.06, pitch: 0.45, expandedSpan: 21.5),
    ),
  ),
);

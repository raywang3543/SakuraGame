import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '行星发动机 · 曲面拼图',
    home: PuzzleGame(
      model: PlanetaryEngineDiorama(),
      icon: Icons.settings_rounded,
      framing: (yaw: -0.72, pitch: 0.56, expandedSpan: 22.2),
    ),
  ),
);

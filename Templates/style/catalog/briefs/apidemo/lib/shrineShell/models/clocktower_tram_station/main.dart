import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '复古钟楼电车站 · 曲面拼图',
    home: PuzzleGame(
      model: ClocktowerTramStation(),
      icon: Icons.tram_rounded,
      framing: (yaw: -.91, pitch: .45, expandedSpan: 22.6),
    ),
  ),
);

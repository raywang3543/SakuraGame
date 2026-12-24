import 'package:material_ui/material_ui.dart';

import '../../game.dart';
import 'model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '晚祷时的修道院 · 曲面拼图',
    home: PuzzleGame(
      model: AbbeyAtVespers(),
      icon: Icons.church_rounded,
      framing: (yaw: 0.72, pitch: 0.38, expandedSpan: 22.5),
    ),
  ),
);

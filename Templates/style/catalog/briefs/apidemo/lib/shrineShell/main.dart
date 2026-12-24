import 'package:material_ui/material_ui.dart';

import 'game.dart';
import 'models/hakurei_shrine/model.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '春日神社 · 曲面拼图',
    home: ShrineShell(),
  ),
);

class ShrineShell extends StatelessWidget {
  const ShrineShell({super.key});
  @override
  Widget build(BuildContext context) => PuzzleGame(model: HakureiShrine());
}

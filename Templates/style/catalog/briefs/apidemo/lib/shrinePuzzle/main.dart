import 'package:material_ui/material_ui.dart';

import 'native_scene.dart' if (dart.library.js_interop) 'web_scene.dart';

void main() => runApp(
  const MaterialApp(
    debugShowCheckedModeBanner: false,
    title: '春日神社',
    home: ShrinePuzzle(),
  ),
);

class ShrinePuzzle extends StatelessWidget {
  const ShrinePuzzle({super.key});

  @override
  Widget build(BuildContext context) => const PuzzleSurface();
}

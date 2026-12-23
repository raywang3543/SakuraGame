import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

class PuzzleSurface extends StatelessWidget {
  const PuzzleSurface({super.key});

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
    tagName: 'iframe',
    onElementCreated: (element) {
      final frame = element as web.HTMLIFrameElement;
      frame
        ..title = '春日神社 · 立体拼图'
        ..allow = 'autoplay'
        ..src = 'assets/lib/shrinePuzzle/play.html';
      frame.style
        ..border = '0'
        ..height = '100%'
        ..width = '100%';
    },
  );
}

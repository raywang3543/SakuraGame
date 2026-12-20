import 'dart:ui' as ui;
import 'dart:js_interop';
import 'package:flutter/widgets.dart' show WidgetsFlutterBinding;

@JS('document.title')
external set status(String value);

void require(bool ok, String reason) {
  if (!ok) throw StateError(reason);
}

ui.Picture record(void Function(ui.Canvas) draw) {
  final recorder = ui.PictureRecorder();
  draw(ui.Canvas(recorder));
  return recorder.endRecording();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    const w = 67, h = 13;
    final p = record((c) {
      c.drawColor(const ui.Color(0x8000ff00), ui.BlendMode.src);
      c.drawRect(const ui.Rect.fromLTWH(0, 0, w * 1.0, 3), ui.Paint()..color = const ui.Color(0xffff0000));
      c.drawRect(const ui.Rect.fromLTWH(66, 12, 1, 1), ui.Paint()..color = const ui.Color(0xff0000ff));
    });
    final src = p.toImageSync(w, h);
    p.dispose();
    final q = record((c) => c.drawImage(src,ui.Offset.zero,ui.Paint()));
    final im = await q.toImage(w, h);
    q.dispose();
    src.dispose();
    final clone = im.clone();
    im.dispose();
    for (final format in ui.ImageByteFormat.values) {
      final bytes = (await clone.toByteData(format: format))!;
      if (format == ui.ImageByteFormat.png) {
        require(bytes.getUint32(0)==0x89504e47, 'PNG signature');
        require(bytes.getUint32(16)==w && bytes.getUint32(20)==h, 'PNG dimensions');
      } else {
        require(bytes.lengthInBytes == 4*w*h, '$format length');
        final first = bytes.getUint32(0);
        final last = bytes.getUint32(4*(w*h-1));
        final mid = bytes.getUint32(4*w*5);
        require(first == 0xff0000ff && last == 0x0000ffff, '$format $first $last');
        require(mid == (format == ui.ImageByteFormat.rawStraightRgba ? 0x00ff0080 : 0x00800080), '$format mid=$mid');
      }
    }
    clone.dispose();
    status = 'PASS';
  } catch (e, s) {
    status = 'ERROR $e';
    print('$e $s');
  }
}

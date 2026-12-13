import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const assets = 'lib/giantTreehouse/assets';

  test(
    'Treehouse mesh ranges and triangle indices fit the bundled data',
    () async {
      final layout = jsonDecode(
        await rootBundle.loadString('$assets/layout.json'),
      );
      final binary = await rootBundle.load('$assets/shapes.bin');
      final List shapes = layout['shapes'];
      expect(layout['crown'], inExclusiveRange(-1, shapes.length));
      int offset = 0;
      for (final shape in shapes) {
        final int vertices = shape[2], count = shape[3];
        expect(shape[1], offset);
        expect(count % 3, 0);
        offset += vertices * 32;
        final indices = Uint32List.view(
          binary.buffer,
          binary.offsetInBytes + offset,
          count,
        );
        expect(
          indices.every((i) => i < vertices),
          isTrue,
          reason: 'Bad triangle in mesh at ${shape[1]}',
        );
        offset += count * 4;
      }
      expect(offset, binary.lengthInBytes);
    },
  );

  test(
    'Treehouse parts reference valid transforms, finishes and motion anchors',
    () async {
      final layout = jsonDecode(
        await rootBundle.loadString('$assets/layout.json'),
      );
      final Map palette = layout['palette'];
      final List shapes = layout['shapes'];
      for (final group in layout['groups']) {
        final List? motion = group['motion'];
        if (motion != null) {
          expect(motion.first, isIn(['vine', 'flame', 'lamp']));
          expect(motion, hasLength(motion.first == 'vine' ? 6 : 5));
          expect(motion.skip(1), everyElement(isA<num>()));
        }
        for (final List part in group['parts']) {
          expect(part, hasLength(15));
          expect(part.first, inExclusiveRange(-1, shapes.length));
          expect(palette, contains(part[1]));
          expect(part.skip(3), everyElement(isA<num>()));
        }
      }
    },
  );
}

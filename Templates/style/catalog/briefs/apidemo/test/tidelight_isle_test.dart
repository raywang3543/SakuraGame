import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:apidemo/tidelightIsle/motion.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vector_math/vector_math.dart' show Vector3;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const assets = 'lib/tidelightIsle/assets';

  test(
    'Island geometry, parent nodes and block instances are addressable',
    () async {
      final layout = jsonDecode(
        await rootBundle.loadString('$assets/layout.json'),
      );
      final data = await rootBundle.load('$assets/isle.bin.gz');
      final bytes = Uint8List.fromList(
        gzip.decode(Uint8List.sublistView(data)),
      );
      int offset = 0;
      void checkMesh(List spec) {
        final int vertices = spec[1], count = spec[2];
        expect(spec[0], offset);
        offset += vertices * 40;
        expect(count % 3, 0);
        expect(
          Uint32List.view(
            bytes.buffer,
            offset,
            count,
          ).every((v) => v < vertices),
          isTrue,
        );
        offset += 4 * count;
      }

      checkMesh(layout['cube']);
      final names = <String>{};
      for (final node in layout['nodes']) {
        if (node['parent'] != null) expect(names, contains(node['parent']));
        expect(names.add(node['key']), isTrue);
        if (node['mesh'] != null) checkMesh(node['mesh']);
        final List? blocks = node['instances'];
        if (blocks != null) {
          expect(blocks[0], offset);
          offset += (blocks[1] as int) * 80;
        }
      }
      expect(offset, bytes.length);
      expect(
        names,
        containsAll([
          'isle',
          'neck',
          'boat',
          'clouds',
          'whale',
          'tail',
          for (int i = 0; i < 7; i++) ...['gull$i', 'left$i', 'right$i'],
        ]),
      );
      const fields = {'leaf': 16, 'glint': 11, 'drop': 15, 'flow': 12};
      for (final List row in layout['motions']) {
        expect(row.length, fields[row.first]);
      }
      expect(layout['trail'], everyElement(hasLength(8)));
    },
  );

  test('Whale faces its orbit tangent and the tail stays behind it', () {
    for (int i = -8; i <= 150; i++) {
      final t = i.toDouble();
      final (p, q) = whalePose(t);
      final tangent = whalePose(t + .001).$1 - whalePose(t - .001).$1;
      final tailOffset = q.asRotationMatrix().transformed(Vector3(-5.8, 0, 0));
      expect(p.length.isFinite, isTrue);
      expect(tailOffset.normalized().dot(tangent.normalized()), lessThan(-.9));
    }
  });
}

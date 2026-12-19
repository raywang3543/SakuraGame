import 'package:apidemo/catalog.dart';
import 'package:apidemo/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('gallery cards fit wrapped text across column changes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    final description = '远山和星星倒映在水面上，点击右上角切换昼夜。' * 5;
    final entries = [
      Brief('water', '星落湖面', description, '../water.webp', null),
      const Brief('tugSpirit', '琥珀精灵', '点击精灵。', '../tugSpirit.webp', null),
    ];
    await tester.pumpWidget(
      MaterialApp(home: Gallery(load: () async => entries)),
    );
    for (final width in [1160.0, 390.0, 760.0]) {
      tester.view.physicalSize = Size(width, 1000);
      await tester.pumpAndSettle();
      final text = find.text(description);
      final card = find
          .ancestor(of: text, matching: find.byType(Material))
          .first;
      expect(
        tester.getBottomLeft(text).dy,
        lessThan(tester.getBottomLeft(card).dy),
      );
      expect(tester.takeException(), isNull);
    }
  });
}

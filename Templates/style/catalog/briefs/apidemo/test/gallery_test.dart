import 'dart:io';

import 'package:apidemo/catalog.dart';
import 'package:apidemo/main.dart';
import 'package:apidemo/scene_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Every packaged brief matches the source and opens a registered scene',
    () async {
      final briefs = await Brief.load(rootBundle);
      expect(briefs.map((b) => b.id), unorderedEquals(scenes.keys));
      expect(
        await rootBundle.loadString('assets/briefs/briefs.json'),
        File('../briefs.json').readAsStringSync(),
      );
      for (final b in briefs) {
        expect(b.scene, isNotNull, reason: b.id);
        expect(b.description, isNotEmpty);
        expect(File('lib/${b.id}/main.dart').existsSync(), isTrue);
        final image = await rootBundle.load(b.preview);
        expect(
          image.buffer.asUint8List(image.offsetInBytes, image.lengthInBytes),
          File('../${b.preview.split('/').last}').readAsBytesSync(),
          reason: b.id,
        );
      }
    },
  );

  testWidgets(
    'Gallery adapts, filters by name or id, and recovers from no results',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      // Load real assets outside the simulated clock used by pumpAndSettle.
      final briefs = await tester.runAsync(() => Brief.load(rootBundle));
      await tester.pumpWidget(
        MaterialApp(home: Gallery(load: () async => briefs!)),
      );
      await tester.pumpAndSettle();
      expect(find.text('效果演示'), findsOneWidget);
      expect(
        find.image(const AssetImage('assets/app_icon.png')),
        findsOneWidget,
      );
      expect(find.text('${scenes.length} 个场景'), findsOneWidget);
      expect(find.text('星落湖面'), findsOneWidget);
      expect(find.byType(Image), findsAtLeast(2));
      expect(tester.takeException(), isNull);
      for (final term in ['青城山', 'QingchengRain']) {
        await tester.enterText(find.byType(TextField), term);
        await tester.pumpAndSettle();
        expect(find.text('雨后青城山'), findsOneWidget);
        expect(find.text('星落湖面'), findsNothing);
      }
      await tester.enterText(find.byType(TextField), 'unknownDemo99');
      await tester.pumpAndSettle();
      expect(find.text('没有找到匹配的演示'), findsOneWidget);
      await tester.tap(find.byTooltip('清空搜索'));
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      await tester.pumpAndSettle();
      expect(find.text('琥珀精灵'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Scene mounts only after the last entrance frame', (
    tester,
  ) async {
    var builds = 0;
    final entry = Brief(
      'sample',
      '场景名称',
      '',
      '',
      Builder(
        builder: (_) {
          builds++;
          return const Text('正在演示');
        },
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    const half = Duration(milliseconds: 400);
    Future<void> enterHalfway() async {
      final route = PageRouteBuilder<void>(
        transitionDuration: half * 2,
        pageBuilder: (_, _, _) => ScenePage(entry),
      );
      navigator.push(route);
      await tester.pump();
      await tester.pump(half);
      expect(route.animation!.status, AnimationStatus.forward);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(builds, 0);
    }

    await enterHalfway();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(builds, 0);

    await enterHalfway();
    await tester.pump(half + const Duration(milliseconds: 16));
    final page = tester.element(find.byType(ScenePage));
    expect(ModalRoute.of(page)!.animation!.isCompleted, isTrue);
    expect(builds, 0);
    await tester.pump();
    expect(builds, 1);
    expect(find.text('正在演示'), findsOneWidget);
  });

  testWidgets(
    'Back and Escape both pop a scene, with dialog taking precedence',
    (tester) async {
      final entry = Brief(
        'sample',
        '场景名称',
        '操作说明',
        'assets/briefs/water.webp',
        Focus(
          autofocus: true,
          onKeyEvent: (_, _) => KeyEventResult.handled,
          child: const Text('正在演示'),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: Gallery(load: () async => [entry])),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'sample');
      await tester.pumpAndSettle();
      for (final escape in [false, true]) {
        await tester.tap(find.text('场景名称'));
        await tester.pumpAndSettle();
        expect(find.text('正在演示'), findsOneWidget);
        await tester.tap(find.byTooltip('演示介绍'));
        await tester.pumpAndSettle();
        expect(find.text('操作说明'), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(find.text('操作说明'), findsNothing);
        expect(find.text('正在演示'), findsOneWidget);
        if (escape) {
          await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        } else {
          await tester.tap(find.text('演示库'));
        }
        await tester.pumpAndSettle();
        expect(find.text('sample'), findsOneWidget);
        expect(find.text('场景名称'), findsOneWidget);
        expect(find.text('正在演示'), findsNothing);
      }
    },
  );
}

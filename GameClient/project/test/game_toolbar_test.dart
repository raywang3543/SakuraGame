import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project/game_service_theme.dart';
import 'package:project/game_toolbar.dart';

void main() {
  final bar = find
      .descendant(of: find.byType(GameToolbar), matching: find.byType(Material))
      .first;

  Future<List<String>> showToolbar(WidgetTester tester) async {
    final taps = <String>[];
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    tester.view.padding = const FakeViewPadding(top: 32, bottom: 16);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: GameServiceTheme.data,
        home: Scaffold(
          resizeToAvoidBottomInset: false,
          body: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps.add('网页'),
              ),
              GameToolbar(
                onBack: null,
                onForward: () => taps.add('前进'),
                onRefresh: () => taps.add('刷新'),
                onSettings: () => taps.add('设置'),
              ),
            ],
          ),
        ),
      ),
    );
    return taps;
  }

  Future<TestGesture> hold(WidgetTester tester, String label) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byTooltip(label)),
    );
    await tester.pump(kLongPressTimeout);
    return gesture;
  }

  testWidgets(
    'short taps reach the buttons and the page, quick swipes do not move the bar',
    (tester) async {
      final taps = await showToolbar(tester);
      final original = tester.getRect(bar);
      expect(original.bottomRight, const Offset(388, 772));
      for (final label in ['后退', '前进', '刷新', '设置']) {
        await tester.tap(find.byTooltip(label));
      }
      await tester.tapAt(const Offset(80, 80));
      await tester.drag(find.byTooltip('刷新'), const Offset(-80, -60));
      await tester.pumpAndSettle();
      expect(taps, ['前进', '刷新', '设置', '网页']);
      expect(tester.getRect(bar), original);
    },
  );

  testWidgets(
    'long press moves the whole bar without activating a button',
    (tester) async {
      final taps = await showToolbar(tester);
      final original = tester.getRect(bar);
      await tester.longPress(find.byTooltip('刷新'));
      await tester.pumpAndSettle();
      expect(taps, isEmpty);
      expect(tester.getRect(bar), original);

      final gesture = await hold(tester, '设置');
      await tester.pumpAndSettle();
      expect(find.text('设置'), findsNothing);
      expect(tester.getRect(bar), original);

      const delta = Offset(-84, -180);
      await gesture.moveBy(delta);
      await tester.pump();
      expect(tester.getRect(bar), original.shift(delta));
      await gesture.moveBy(delta);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getRect(bar), original.shift(delta * 2));
      expect(taps, isEmpty);

      await tester.tapAt(original.center);
      await tester.tap(find.byTooltip('设置'));
      expect(taps, ['网页', '设置']);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  testWidgets('mouse hover still shows button hints', (tester) async {
    await showToolbar(tester);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer();
    await mouse.moveTo(tester.getCenter(find.byTooltip('设置')));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
    await mouse.removePointer();
    await tester.pumpAndSettle();
  }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

  testWidgets(
    'disabled buttons support dragging and resizing respects safe edges',
    (tester) async {
      final taps = await showToolbar(tester);
      final gesture = await hold(tester, '后退');
      await gesture.moveBy(const Offset(-500, -900));
      await tester.pump();
      expect(tester.getTopLeft(bar), const Offset(12, 44));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<Material>(bar).elevation, 4);

      tester.view.physicalSize = const Size(800, 400);
      tester.view.padding = const FakeViewPadding(left: 28, right: 28);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(bar), const Offset(40, 12));
      final nextGesture = await hold(tester, '刷新');
      await nextGesture.moveBy(const Offset(900, 500));
      await nextGesture.up();
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(bar), const Offset(760, 388));
      expect(taps, isEmpty);
    },
  );
}

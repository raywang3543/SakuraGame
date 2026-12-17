import 'dart:ui' as ui;

import 'package:apidemo/catalog.dart';
import 'package:apidemo/lighting2D/main.dart';
import 'package:apidemo/main.dart' show Gallery;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lighting2D entry has a bundled preview and the live demo', () async {
    final list = await Brief.load(rootBundle);
    final brief = list.singleWhere((item) => item.id == 'lighting2D');
    expect(brief.scene, isA<LightingDemo>());
    expect(brief.title, contains('2D 光照'));
    expect(
      (await rootBundle.load(brief.preview)).lengthInBytes,
      greaterThan(0),
    );
  });

  testWidgets(
    'open, drag, toggle lights, return and remount in a narrow viewport',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);
      final brief = Brief(
        'lighting2D',
        '萤火遗庭 · 2D 光照',
        '演示',
        'assets/briefs/lighting2D.webp',
        scenes['lighting2D']!.$2,
      );
      await tester.pumpWidget(
        MaterialApp(home: Gallery(load: () async => [brief])),
      );
      await tester.pumpAndSettle();

      Future<CourtGame> open() async {
        await tester.tap(find.text(brief.title));
        for (
          var frame = 0;
          frame < 12 && find.byType(EngineHost).evaluate().isEmpty;
          frame++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(find.byType(EngineHost), findsOneWidget);
        final game =
            tester.widget<EngineHost>(find.byType(EngineHost)).createGame()
                as CourtGame;
        return game;
      }

      final game = await open();
      await tester.dragFrom(const Offset(80, 320), const Offset(160, 100));
      await tester.pump();
      expect(game.auto, isFalse);
      await tester.tap(find.text('灯高 120'));
      await tester.pump();
      expect(game.lightHeight, 300);
      await tester.tap(find.text('法线光照'));
      await tester.pump();
      expect(game.lights.normalLightingEnabled, isFalse);
      expect(game.auto, isFalse);
      await tester.tap(find.text('灯高 300'));
      await tester.pump();
      expect(game.lightHeight, 300);
      await tester.tap(find.text('法线光照'));
      await tester.pump();
      expect(game.lights.normalLightingEnabled, isTrue);
      await tester.tap(find.text('灯高 300'));
      await tester.pump();
      expect(game.lightHeight, 45);
      for (final label in ['扇形', '投影', '夜色', '轮廓', '巡游']) {
        await tester.tap(find.text(label));
        await tester.pump();
      }
      expect(game.cone, isTrue);
      expect(game.shadows, isFalse);
      expect(game.night, isFalse);
      expect(game.lights.debug, isTrue);
      expect(game.auto, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(LightingDemo), findsNothing);
      final fresh = await open();
      expect(fresh, isNot(same(game)));
      expect(fresh.lights.debug, isFalse);
      expect(fresh.lightHeight, 120);
      expect(fresh.lights.normalLightingEnabled, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('scene binds all six pillars and switches emitter shape', () async {
    final game = CourtGame();
    game.onGameResize(Vector2(1200, 700));
    // Mount the game outside a widget so the real shader and both images
    // finish loading before we count draw calls.
    // ignore: invalid_use_of_internal_member
    await game.load();
    // ignore: invalid_use_of_internal_member
    game.mount();
    addTearDown(game.onDispose);
    await game.ready();
    game.auto = false;
    game.update(0);
    void render() {
      final recorder = ui.PictureRecorder();
      game.renderTree(ui.Canvas(recorder));
      recorder.endRecording().dispose();
    }

    render();
    expect(game.lights.normalPasses, 1);
    game.lights.normalLightingEnabled = false;
    render();
    expect(game.lights.normalPasses, 0);
    game.lights.normalLightingEnabled = true;
    game.cycleHeight();
    render();
    expect(game.lights.normalPasses, 1);
    expect(game.lights.shadowComputations, 0);
    expect(game.lights.occluders, hasLength(6));
    final source = game.lights.lightSources.singleWhere(
      (s) => s.config.castShadows,
    );
    game.toggleCone();
    expect(source.config.type, isA<ArcLightingType>());
    game.toggleShadows();
    expect(source.config.castShadows, isFalse);
    expect(source.config.height, 300);
    game.toggleNight();
    game.update(.7);
    render();
    expect(game.lights.normalPasses, 0);
  });
}

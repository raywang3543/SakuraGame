import 'dart:convert';
import 'dart:typed_data';

import 'package:apidemo/fourSeasons/cycle.dart';
import 'package:apidemo/fourSeasons/timeline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Season buttons land on the four characteristic tree states', () {
    final seasons = stops.map(Season.new).toList();
    expect(seasons.map((s) => s.active), [0, 1, 2, 3]);
    expect(seasons[0].bloom, greaterThan(.99));
    expect(seasons[1].shimmer, 1);
    expect(seasons[1].leaves, 1);
    expect(seasons[2].leaves, inExclusiveRange(0, 1));
    expect(seasons[3].leaves, 0);
    expect(seasons[3].snow, greaterThan(.99));
    expect(seasons[3].ice, 1);
  });

  test('The year wraps while snow and ice are melting', () {
    final a = Season(year - .00001), b = Season(.00001);
    expect(a.snow, closeTo(b.snow, .0001));
    expect(a.ice, closeTo(b.ice, .0001));
    expect(a.leaves, closeTo(b.leaves, .0001));
    expect(a.active, b.active);
    expect(Season(.5).ice, lessThan(a.ice));
  });

  test(
    'Geometry buffers, leaf anchors and weather samples are complete',
    () async {
      const assets = 'lib/fourSeasons/assets';
      final layout = jsonDecode(
        await rootBundle.loadString('$assets/garden.json'),
      );
      final data = await rootBundle.load('$assets/forms.bin');
      final Map meshes = layout['meshes'];
      for (final List spec in meshes.values) {
        final int count = spec[1], offset = spec[0] + count * 56;
        final indices = Uint32List.view(
          data.buffer,
          data.offsetInBytes + offset,
          spec[2],
        );
        expect(indices.every((index) => index < count), isTrue);
      }
      final List clusters = layout['clusters'];
      expect(clusters, hasLength(meshes['canopy'][3]));
      for (final name in ['flowers', 'sprigs']) {
        final List mounted = layout[name];
        expect(mounted, hasLength(meshes[name][3]));
        expect(
          mounted.every(
            (item) => item.first >= 0 && item.first < clusters.length,
          ),
          isTrue,
        );
      }
      for (final MapEntry group in (layout['weather'] as Map).entries) {
        expect(group.value, hasLength(meshes[group.key][3]));
        for (final List row in group.value) {
          expect(row[0] + row[1] * 4, lessThanOrEqualTo(data.lengthInBytes));
          expect(row[1], greaterThanOrEqualTo(((row[3] * 48).ceil() + 1) * 3));
        }
      }
    },
  );

  testWidgets(
    'Changing the season preserves the paused state on a narrow screen',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final active = ValueNotifier(0);
      addTearDown(active.dispose);
      int toggles = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Timeline(
              active: active,
              paused: true,
              onPlay: () => toggles++,
              onSelect: (i) => active.value = i,
            ),
          ),
        ),
      );
      for (int i = 0; i < 4; i++) {
        await tester.tap(find.text('春夏秋冬'[i]));
        await tester.pumpAndSettle();
        expect(active.value, i);
        expect(toggles, 0);
      }
      await tester.tap(find.byIcon(Icons.play_arrow_rounded));
      await tester.pumpAndSettle();
      expect(toggles, 1);
    },
  );
}

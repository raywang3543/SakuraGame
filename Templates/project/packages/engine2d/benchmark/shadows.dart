import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/lighting.dart';

void main() {
  final origin = Vector2.zero();
  for (final n in [4, 16, 32, 64]) {
    final walls = List.generate(n, (i) {
      final a = 2 * math.pi * i / n;
      return LightingOccluder.rect(
        Rect.fromCenter(
          center: Offset(120 * math.cos(a), 120 * math.sin(a)),
          width: 6,
          height: 6,
        ),
      );
    });
    int sink = 0;
    int run() {
      final w = Stopwatch()..start();
      for (var j = 0; j < 30; j++) {
        origin.x = j * .01;
        sink += computeVisibilityPolygon(
          center: origin,
          radius: 180,
          occluders: walls,
          rays: 64,
        ).length;
      }
      w.stop();
      return w.elapsedMicroseconds;
    }

    for (int i = 0; i < 5; i++) {
      run();
    }
    final samples = List.generate(15, (_) => run())..sort();
    debugPrintSynchronously(
      'walls=$n median_us_per_light=${(samples[7] / 30).round()} points=${sink ~/ 600}',
    );
  }
  debugPrintSynchronously('BENCH_DONE');
}

import 'dart:math';

import 'package:apidemo/infiniteReef/field.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the lowest sand still covers every screen corner', () {
    for (final aspect in [.45, 1.0, 1.78, 2.4, 4.0, 8.0]) {
      final f = tan(verticalFov(aspect) / 2);
      for (final slope in [-f, f]) {
        final k = (eyeHeight + .47) / (sin(pitch) - slope * cos(pitch));
        final z = k * (cos(pitch) + slope * sin(pitch));
        expect(z, inInclusiveRange(0, 16));
        expect(k * f * aspect, lessThan(16));
      }
    }
  });

  test('leaving and revisiting a world cell preserves its entire cluster', () {
    final first = cluster(-11, 7);
    expect(first, isNotEmpty);
    for (int i = 0; i < 800; i++) {
      cluster(i, -i);
    }
    expect(cluster(-11, 7), first);
    expect(cluster(-11, 8), isNot(first));
  });

  test('cruise travels beyond the patch and manual motion is reversible', () {
    final drift = Drift();
    for (int i = 0; i < 6000; i++) {
      drift.advance(1 / 60, 0, 0);
    }
    expect(drift.z, closeTo(88, 1e-8));
    expect(drift.x, closeTo(channel(92), 1e-8));
    final x = drift.x, z = drift.z;
    for (final dir in [-1.0, 1.0]) {
      for (int i = 0; i < 3000; i++) {
        drift.advance(1 / 60, dir, dir);
      }
    }
    expect(drift.cruising, isFalse);
    drift.advance(1 / 60, 0, 0);
    expect(drift.x, closeTo(x, 1e-8));
    expect(drift.z, closeTo(z, 1e-8));
  });
}

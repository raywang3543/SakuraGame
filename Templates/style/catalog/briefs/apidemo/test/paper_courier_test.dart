import 'dart:math';

import 'package:apidemo/paperCourier/motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('fold and release take 100 and 160 ms with clamped endpoints', () {
    final motion = FoldMotion();
    motion.advance(.05, folded: true);
    expect(motion.value, closeTo(.5, 1e-9));
    motion.advance(.05, folded: true);
    expect(motion.value, 1);
    motion.advance(10, folded: true);
    motion.advance(.08, folded: false);
    expect(motion.value, closeTo(.5, 1e-9));
    motion.advance(.08, folded: false);
    expect(motion.value, 0);
  });
  test('a reversal does not snap to either end', () {
    final motion = FoldMotion()..advance(.04, folded: true);
    final pose = motion.value;
    motion.advance(0, folded: false);
    expect(motion.value, pose);
    motion.advance(.01, folded: false);
    expect(motion.value, allOf(greaterThan(0), lessThan(pose)));
  });
  test('inspection preserves front and back, then shows a true edge', () {
    for (final yaw in [0.0, pi / 3, pi, 2 * pi]) {
      expect(paperYaw(yaw, 0), yaw);
      expect(paperYaw(yaw, 1) - yaw, closeTo(pi / 2, 1e-9));
    }
  });
  test(
    'camera-assisted pose keeps the facing side and folds in world space',
    () {
      for (int i = -32; i <= 32; i++) {
        final yaw = i * pi / 16 + .03;
        final rest = paperYaw(yaw, 0, cameraYaw: .27);
        expect(cos(rest - .27).sign, cos(yaw - .27).sign);
        expect(cos(rest - .27).abs(), greaterThanOrEqualTo(cos(.31)));
        expect(cos(paperYaw(yaw, 1, cameraYaw: .27) - yaw), closeTo(0, 1e-8));
      }
    },
  );
}

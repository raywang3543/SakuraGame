import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

void main() {
  test(
    'SceneHost preserves the default and permits opting out of a frame cap',
    () {
      expect(SceneHost(createScene: Scene.new).maxFrameRate, 60);
      expect(
        SceneHost(createScene: Scene.new, maxFrameRate: 90).maxFrameRate,
        90,
      );
      expect(
        SceneHost(createScene: Scene.new, maxFrameRate: null).maxFrameRate,
        isNull,
      );
      for (final rate in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => SceneHost(createScene: Scene.new, maxFrameRate: rate),
          throwsAssertionError,
        );
      }
    },
  );
}

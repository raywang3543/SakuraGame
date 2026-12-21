import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_3d/engine_3d.dart';

void main() {
  test('default host targets 60 for resolution without capping rendering', () {
    final quality = RenderQualitySettings(tier: RenderQualityTier.high);
    const host = SceneHost(createScene: Scene.new);
    expect(host.maxFrameRate, isNull);
    expect(host.webPresentation, ScenePresentation.flutterCanvas);
    host.applyResolutionSettings(quality);
    expect(quality.adaptive, isTrue);
    expect(quality.targetFrameRate, 60);
    expect(quality.minRenderScale, 0.70);
    expect(quality.maxRenderScale, 1);
    expect(quality.adaptiveTiers, isFalse);
    expect(quality.adaptiveGlobalIllumination, isFalse);
    expect(quality.tier, RenderQualityTier.high);
  });

  test('explicit render caps also set the adaptive resolution target', () {
    for (final rate in [30.0, 60.0, 120.0]) {
      final host = SceneHost(createScene: Scene.new, maxFrameRate: rate);
      final quality = RenderQualitySettings();
      host.applyResolutionSettings(quality);
      expect(host.maxFrameRate, rate);
      expect(quality.targetFrameRate, rate);
    }
  });

  test('host settings can change on an existing scene', () {
    final quality = RenderQualitySettings();
    const SceneHost(
      createScene: Scene.new,
      maxFrameRate: 30,
      minRenderScale: 0.85,
    ).applyResolutionSettings(quality);
    expect(quality.targetFrameRate, 30);
    expect(quality.minRenderScale, 0.85);
    const SceneHost(
      createScene: Scene.new,
      adaptiveResolution: false,
    ).applyResolutionSettings(quality);
    expect(quality.adaptive, isFalse);
    const SceneHost(
      createScene: Scene.new,
      maxFrameRate: null,
    ).applyResolutionSettings(quality);
    expect(quality.adaptive, isTrue);
    expect(quality.targetFrameRate, 60);
  });

  test('rejects invalid resolution floors', () {
    for (final value in [0.0, -0.1, 1.1, double.nan, double.infinity]) {
      expect(
        () => SceneHost(createScene: Scene.new, minRenderScale: value),
        throwsAssertionError,
      );
    }
  });
}

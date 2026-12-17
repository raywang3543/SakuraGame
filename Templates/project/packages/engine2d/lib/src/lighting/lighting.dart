// Adapted from Bonfire 4.2.2. Copyright (c) 2018 Rafaelbarbosatec. See LICENSE.
part of '../../lighting.dart';

/// Mixin used to configure lighting in your component.
///
/// Access all lighting functionality through the [lighting] API.
mixin WithLighting on PositionComponent {
  late final LightingApi lighting = LightingApi(this);

  @override
  void onMount() {
    super.onMount();
    _LightingMembers.of(this).lights.add(this);
  }

  @override
  void onRemove() {
    _LightingMembers.of(this).lights.remove(this);
    super.onRemove();
  }

  @override
  void update(double dt) {
    lighting.update(dt);
    if (lighting.enabled) lighting.config?.update(dt);
    super.update(dt);
  }
}

// A World owns the registry. Lights may mount before or after the renderer.
// An Expando keeps that lifetime independent of the host and route stack.
class _LightingMembers {
  static final _byWorld = Expando<_LightingMembers>();
  static _LightingMembers of(Component child) {
    final world = child.findParent<World>();
    if (world == null) throw StateError('Lighting requires a World ancestor');
    return _byWorld[world] ??= _LightingMembers();
  }

  final lights = <WithLighting>{};
  final blockers = <WithLightingOcclusion>{};

  static bool visible(Component child) {
    for (Component? c = child; c != null; c = c.parent) {
      if (c is HasVisibility && !c.isVisible) return false;
    }
    return true;
  }
}

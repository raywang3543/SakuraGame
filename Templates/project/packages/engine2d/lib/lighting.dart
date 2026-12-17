/// Optional world-space lighting for Flame. Add one [LightingComponent] as a
/// direct child of each lit World. The camera's HUD stays above it.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

part 'src/lighting/light_source.dart';
part 'src/lighting/lighting.dart';
part 'src/lighting/lighting_api.dart';
part 'src/lighting/lighting_component.dart';
part 'src/lighting/lighting_config.dart';
part 'src/lighting/lighting_occluder.dart';
part 'src/lighting/lighting_preset.dart';
part 'src/lighting/lighting_quality.dart';
part 'src/lighting/lighting_type.dart';
part 'src/lighting/pulse_value.dart';
part 'src/lighting/shadow_cache.dart';
part 'src/lighting/normal_surface.dart';

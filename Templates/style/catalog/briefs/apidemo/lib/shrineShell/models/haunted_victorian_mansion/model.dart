import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'manor.dart';
part 'yard.dart';

/// Procedural puzzle interpretation of works/haunted-victorian-mansion/index.html.
class HauntedVictorianMansion extends Diorama {
  const HauntedVictorianMansion();
  @override
  String get name => '幽灵维多利亚庄园';
  @override
  double get scale => 1.04;
  @override
  double get midY => 3.7;
  @override
  double get heightWeight => 1;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.24, pitch: 0.25, span: 17.9),
    (label: '背面', yaw: -0.24 + pi, pitch: .38, span: 20.6),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 16.2),
  ];
  @override
  void build(Workshop b) {
    _yard(b);
    _manor(b);
  }
}

const _siding = 0x55626b,
    _stone = 0x646568,
    _trim = 0x839095,
    _roof = 0x344155,
    _ink = 0x20202c,
    _light = 0xffc263,
    _copper = 0xc09752;

import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'village.dart';
part 'winter.dart';
part 'sleigh.dart';

/// Procedural puzzle interpretation of works/north-pole-village/index.html.
class NorthPoleVillage extends Diorama {
  const NorthPoleVillage();
  @override
  String get name => '北极圣诞村';
  @override
  double get scale => 0.88;
  @override
  double get midY => 3;
  @override
  double get heightWeight => 1.2;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.06, pitch: 0.45, span: 18),
    (label: '背面', yaw: -0.06 + pi, pitch: .43, span: 18),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 16.3),
  ];
  @override
  void build(Workshop b) {
    _village(b);
    _winter(b);
    _sleigh(b);
  }
}

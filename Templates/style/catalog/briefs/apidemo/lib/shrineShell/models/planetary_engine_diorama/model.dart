import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'chassis.dart';
part 'reactor.dart';

/// Procedural puzzle interpretation of works/planetary-engine-diorama/index.html.
class PlanetaryEngineDiorama extends Diorama {
  const PlanetaryEngineDiorama();
  @override
  String get name => '行星发动机';
  @override
  double get scale => 1.72;
  @override
  double get midY => -0.16;
  @override
  double get heightWeight => 1.36;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.72, pitch: 0.56, span: 18.7),
    (label: '背面', yaw: -0.72 + pi, pitch: .43, span: 18.7),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 17),
  ];
  @override
  void build(Workshop b) {
    _chassis(b);
    _reactor(b);
  }
}

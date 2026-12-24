import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'street.dart';
part 'shop.dart';
part 'canopy.dart';

/// Procedural puzzle interpretation of works/autumn-treetop-bookstore/index.html.
class AutumnTreetopBookstore extends Diorama {
  const AutumnTreetopBookstore();
  @override
  String get name => '秋日树顶书店';
  @override
  double get scale => 0.84;
  @override
  double get midY => 5.1;
  @override
  double get heightWeight => 0.95;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.86, pitch: 0.52, span: 21.2),
    (label: '背面', yaw: -0.86 + pi, pitch: .43, span: 21.2),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 19.5),
  ];
  @override
  void build(Workshop b) {
    _street(b);
    _shop(b);
    _canopy(b);
  }
}

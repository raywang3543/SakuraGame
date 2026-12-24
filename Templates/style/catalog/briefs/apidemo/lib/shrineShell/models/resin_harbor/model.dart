import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'coast.dart';
part 'cottages.dart';
part 'pier.dart';

/// Procedural puzzle interpretation of works/resin-harbor/index-sol.html.
class ResinHarbor extends Diorama {
  const ResinHarbor();
  @override
  String get name => '树脂港湾';
  @override
  double get scale => 1.18;
  @override
  double get midY => 2.39;
  @override
  double get heightWeight => 1.46;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.49, pitch: 0.59, span: 17.3),
    (label: '背面', yaw: -0.49 + pi, pitch: .43, span: 17.3),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 15.600000000000001),
  ];
  @override
  void build(Workshop b) {
    _coast(b);
    _cottages(b);
    _pier(b);
  }
}

const _sea = 1.69, _wood = 0x623e27;

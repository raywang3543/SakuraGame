import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'abbey.dart';
part 'cloister.dart';
part 'grounds.dart';

/// Procedural puzzle interpretation of works/abbey-at-vespers/index.html.
class AbbeyAtVespers extends Diorama {
  const AbbeyAtVespers();
  @override
  String get name => '晚祷时的修道院';
  @override
  double get scale => 0.685;
  @override
  double get midY => 4;
  @override
  double get heightWeight => 1.15;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: 0.72, pitch: 0.38, span: 19),
    (label: '背面', yaw: 0.72 + pi, pitch: .43, span: 19),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 17.3),
  ];
  @override
  void build(Workshop b) {
    _grounds(b);
    _abbey(b);
    _cloister(b);
  }
}

const _stone = 0xc39869,
    _trim = 0xedd19d,
    _shade = 0x624839,
    _light = 0xffce73,
    _slate = 0x344052,
    _lead = 0x656874;

import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'town.dart';
part 'railway.dart';
part 'woodland.dart';

/// Procedural puzzle interpretation of works/the-last-carriage/index-sol.html.
class TheLastCarriage extends Diorama {
  const TheLastCarriage();
  @override
  String get name => '最后一节车厢';
  @override
  double get scale => 0.82;
  @override
  double get midY => 1.85;
  @override
  double get heightWeight => 1.08;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.33, pitch: 0.46, span: 17.4),
    (label: '背面', yaw: -0.33 + pi, pitch: .43, span: 17.4),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 15.7),
  ];
  @override
  void build(Workshop b) {
    _woodland(b);
    _town(b);
    _railway(b);
  }
}

const _ink = 0x241f2a,
    _roof = 0x403046,
    _glow = 0xffce82,
    _timber = 0x4a2a2b,
    _brass = 0xe3a351;

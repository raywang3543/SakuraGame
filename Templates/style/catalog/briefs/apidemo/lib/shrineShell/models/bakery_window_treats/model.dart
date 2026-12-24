import 'dart:math';

import '../../puzzle/diorama.dart';

part 'partition.dart';
part 'cabinet.dart';
part 'pastries.dart';

/// Procedural puzzle interpretation of works/bakery-window-treats/index-sol-high.html.
class BakeryWindowTreats extends Diorama {
  const BakeryWindowTreats();
  @override
  String get name => '烘焙坊橱窗';
  @override
  double get scale => 2.25;
  @override
  double get midY => 2.46;
  @override
  double get heightWeight => 1;
  @override
  List<Site> get sites => _sites;
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', yaw: -0.32, pitch: 0.28, span: 15.6),
    (label: '背面', yaw: -0.32 + pi, pitch: .43, span: 15.6),
    (label: '俯视', yaw: 0.0, pitch: quarter, span: 13.9),
  ];
  @override
  void build(Workshop b) {
    _cabinet(b);
    _pastries(b);
  }
}

const _moss = 0x739487,
    _deep = 0x415e55,
    _sage = 0x9fbb9f,
    _pale = 0xd6e1bc,
    _cream = 0xffefcf,
    _brass = 0xc78c4e,
    _rose = 0xe75e7c,
    _wine = 0x782c3d;

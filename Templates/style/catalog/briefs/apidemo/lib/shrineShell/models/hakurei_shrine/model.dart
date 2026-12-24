import 'dart:math' as math;

import '../../puzzle/geometry.dart';

part 'hall.dart';
part 'garden.dart';
part 'trees.dart';
part 'partition.dart';

const _red = 0xc63e26,
    _dark = 0x532b27,
    _cedar = 0xa55a33,
    _gold = 0xeeb353,
    _tile = 0x374462,
    _ridge = 0x28334a,
    _stone = 0xbab4a6,
    _ivory = 0xffe9c3,
    _ink = 0x342836,
    _paper = 0xffd98e;

class HakureiShrine implements PuzzleModel {
  @override
  String get name => '春日神社';
  @override
  List<ViewAngle> get cameras => const [
    (label: '正面', span: 18.0, yaw: -.22, pitch: .39),
    (label: '背面', span: 20.93, yaw: 2.6, pitch: .53),
    (label: '俯视', span: 20.93, yaw: 0, pitch: math.pi / 2),
  ];
  @override
  Field get field => _surfaceField;
  @override
  List<Face> generate() {
    final b = _Shrine();
    b.yard();
    b.hall();
    b.torii();
    b.furniture();
    b.grove();
    return b.faces;
  }
}

class _Shrine extends Builder3D {
  final rng = math.Random(8891);
  double noise(double r) => (rng.nextDouble() * 2 - 1) * r;
  void post(
    double x,
    double z,
    double from,
    double to,
    double radius,
    int color,
  ) {
    rod(V(x, from, z), V(x, to, z), radius, color, sides: 10);
  }

  void lantern(double x, double y, double z, double r) {
    post(x, z, y - r * 1.4, y + r * 1.45, r * .48, _dark);
    post(x, z, y - r, y + r, r, 0xffb547);
    for (final i in [-1.0, -.6, 0.0, .6, 1.0]) {
      post(
        x,
        z,
        y + r * i - .018,
        y + r * i + .018,
        r * 1.04,
        i.abs() == 1 ? _dark : 0xc46823,
      );
    }
    post(x, z, y - 1.7 * r, y - r * 1.3, r * .12, _red);
  }

  void shoji(
    double x,
    double y,
    double z,
    double w,
    double h, {
    bool side = false,
  }) {
    void panel(
      double u,
      double v,
      double a,
      double b,
      double depth,
      int color,
    ) {
      box(
        x + (side ? 0 : u),
        y + v,
        z + (side ? u : 0),
        side ? depth : a,
        b,
        side ? a : depth,
        color,
      );
    }

    panel(0, 0, w, h, .055, _ivory);
    for (var i = -3; i <= 3; i++) {
      panel(i * w / 6, 0, i.abs() == 3 ? .075 : .025, h, .084, _dark);
      panel(0, i * h / 6, w, i.abs() == 3 ? .07 : .024, .088, _dark);
    }
  }
}

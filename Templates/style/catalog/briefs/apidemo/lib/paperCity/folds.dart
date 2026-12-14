import 'dart:math' as math;

import 'package:flutter_scene/scene.dart' show Node;
import 'package:vector_math/vector_math.dart' show Matrix4, Vector3;

const initialPull = .38;
const railStart = 6.71, railY = .294, railZ = 2.28, travel = 2.09;
const _halfTurn = math.pi / 2;

double ease(double p, [double start = 0, double end = 1]) {
  final t = ((p - start) / (end - start)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

Matrix4 _at(double x, double y, double z) => Matrix4.translationValues(x, y, z);

/// Every sheet is rigid except for the triangular infill at the roof ends.
/// All joints are evaluated from the pull distance, even when reversing.
class FoldBook {
  FoldBook(this._cut) {
    root.add(_cut('binding'));
    final left = _attach(root, 'left'), right = _attach(root, 'right');
    final tab = _attach(root, 'tab');
    _joints.add((p) {
      final slide = .057 * ease(p, 0, .45);
      final bow = .006 * (1 - ease(p, 0, .44));
      left.localTransform = _at(-slide, 0, 0)..rotateZ(-bow);
      right.localTransform = _at(slide, 0, 0)..rotateZ(bow);
      tab.position = Vector3(railStart + travel * p, railY, railZ);
    });
    _house(left, coral: true);
    _house(left, coral: false);
    _cafe(right);
    _tower(right);
    _tree(left, 'sage', -5.44, -1.61, 1.30, .012);
    _tree(left, 'pine', -1.39, -2.73, 1.17, .020);
    _tree(right, 'sage', 4.64, -2.41, 1.12, .022);
    _tree(right, 'pine', 5.27, -1.50, .92, .010);
    _tree(right, 'sage', 4.48, 1.47, .96, .034);
    _tree(left, 'olive', -5.53, 1.18, .83, .020);
    _street(left, right);
    setPull(initialPull);
  }

  final Node Function(String name) _cut;
  final root = Node(name: 'Paper City');
  final _joints = <void Function(double)>[];

  void setPull(double p) {
    final pull = p.clamp(0.0, 1.0);
    for (final joint in _joints) {
      joint(pull);
    }
  }

  Node _attach(Node parent, String name) {
    final sheet = _cut(name);
    parent.add(sheet);
    return sheet;
  }

  // Mount on the curved page, then turn about the local horizontal score.
  Node _hinge(
    Node page,
    double x,
    double z,
    double start,
    double end, {
    String? part,
    double yaw = 0,
    double lift = .046,
    double scale = 1,
    double stretch = 1,
  }) {
    final node = part == null ? Node(name: 'Hinge') : _cut(part);
    page.add(node);
    _joints.add((p) {
      final down = 1 - ease(p, start, end);
      node.localTransform = _at(x, .452 + lift * down, z)
        ..rotateY(yaw)
        ..rotateX(down * (_halfTurn - .018))
        ..scaleByDouble(scale * stretch, scale, scale, 1);
    });
    return node;
  }

  void _house(Node page, {required bool coral}) {
    final hinge = coral
        ? _hinge(page, -4.14, -.38, .015, .49, lift: .094)
        : _hinge(page, -2.64, -.60, .046, .535, lift: .094);
    final w = coral ? 1.49 : 1.39, h = coral ? 2.42 : 2.18;
    final walls = _Walls(
      this,
      hinge,
      coral ? 'coral' : 'ochre',
      w,
      coral ? 1.23 : 1.12,
    );
    final roof = _Roof(this, walls, h, coral ? .63 : .48);
    final chimney = Node(name: 'Chimney');
    hinge.add(chimney);
    final sleeve = _Walls(this, chimney, 'chimney', .24, .19);
    _joints.add((p) {
      final open = coral ? ease(p, .075, .67) : ease(p, .1, .7);
      final depth = walls.expand(open);
      final peak = roof.raise(depth);
      chimney.position = Vector3(-w * .28, h + peak - .145, -depth * .56);
      sleeve.expand(open);
    });
    if (coral) {
      for (final side in [-1, 1]) {
        final shutter = _attach(walls.front, 'shutter');
        final pane = w * .225;
        final pivot = w * .2275 + side * pane / 2;
        _joints.add((p) {
          shutter.localTransform = _at(pivot, h * .57, .042)
            ..rotateY(side * ease(p, .53, .83) * math.pi * .83)
            ..translateByDouble(-side * pane / 4, 0, 0, 1);
        });
      }
    }
  }

  void _cafe(Node page) {
    final hinge = _hinge(page, .03, .63, .04, .53, lift: .118);
    final walls = _Walls(this, hinge, 'cafe', 2.7, 1.58);
    final roof = _Roof(this, walls, 1.85, .6);
    final awning = _attach(walls.front, 'awning');
    final lip = _attach(awning, 'scallops');
    final dormers = [
      for (final x in [-.7, .7]) (x, _attach(roof.front, 'dormer')),
    ];
    _joints.add((p) {
      roof.raise(walls.expand(ease(p, .1, .73)));
      final open = ease(p, .21, .82);
      awning.localTransform = _at(0, 1.438, .079)..rotateX(-open * 1.34);
      lip.localTransform = _at(0, -.68, .001)..rotateX(open * 1.25);
      for (final (x, dormer) in dormers) {
        dormer.localTransform = _at(x, .36, .026)..rotateX(roof.angle * .89);
      }
    });
  }

  void _tower(Node page) {
    final hinge = _hinge(page, 3.1, -1.17, .025, .53, lift: .085);
    final base = _Walls(this, hinge, 'tower', 1.31, 1.23);
    final belfry = Node(name: 'Belfry');
    hinge.add(belfry);
    final clock = _Walls(this, belfry, 'clock', 1.38, 1.27);
    final crown = _Roof(this, clock, 1.23, .98);
    final flag = _attach(belfry, 'flag');
    _joints.add((p) {
      final open = ease(p, .08, .7);
      base.expand(open);
      belfry.position = Vector3(0, 2.35, .023 * open);
      final depth = clock.expand(open);
      final peak = crown.raise(depth);
      flag.localTransform = _at(0, 1.23 + peak, .02 - depth / 2)
        ..rotateY(.12 * math.sin(math.pi * ease(p, .74, .98)));
    });
  }

  void _tree(
    Node page,
    String palette,
    double x,
    double z,
    double size,
    double delay,
  ) {
    final trunk = _hinge(
      page,
      x,
      z,
      .045 + delay,
      .54 + delay,
      part: 'trunk',
      yaw: x < 0 ? .63 : -.32,
      lift: .065,
      scale: size,
    );
    final leaves = [
      for (int i = 0; i < 8; i++) _attach(trunk, '$palette${i % 4}'),
    ];
    _joints.add((p) {
      final spread = ease(p, .235 + delay, .95 + delay);
      for (final (i, leaf) in leaves.indexed) {
        final angle = (i % 4 * math.pi / 4 - .32) * (.014 + .986 * spread);
        leaf.localTransform = _at(0, .43, (i % 4 - 1.5) * .013 * (1 - spread))
          ..rotateY(i < 4 ? angle : math.pi + angle);
      }
    });
  }

  void _street(Node left, Node right) {
    _hinge(left, -2.19, .77, .08, .55, part: 'lamp');
    _hinge(right, 2.06, 1.23, .08, .55, part: 'lamp');
    _hinge(left, -5.41, 1.64, .30, .86, part: 'hedge', yaw: -.25);
    _hinge(
      right,
      4.51,
      1.91,
      .30,
      .86,
      part: 'hedge',
      yaw: -.22,
      stretch: 1.03 / .85,
    );
    _hinge(
      right,
      3.89,
      -1.05,
      .30,
      .86,
      part: 'hedge',
      yaw: .31,
      stretch: .59 / .85,
    );
    for (final (page, x, z, yaw) in [
      (left, -2.67, 2.92, -.1),
      (right, 4.69, .22, -.25),
    ]) {
      final bench = _hinge(page, x, z, .12, .63, part: 'bench', yaw: yaw);
      final seat = _attach(bench, 'benchSeat'),
          legs = _attach(bench, 'benchLegs');
      _joints.add((p) {
        final a = _halfTurn * ease(p, .12, .63);
        seat.localTransform = _at(0, .20, -.045)..rotateX(a - _halfTurn);
        legs.position = Vector3(
          0,
          .10 + .178 * math.cos(a),
          -.068 + .178 * math.sin(a),
        );
      });
    }
    final menu = _hinge(right, -1.28, 1.27, .19, .72, part: 'menu', yaw: -.13);
    final support = _attach(menu, 'support');
    final table = _hinge(right, 1.93, 1.77, .20, .73, part: 'table');
    final cup = _attach(table, 'cup');
    _joints.add((p) {
      support.localTransform = _at(0, .57, -.027)
        ..rotateX(.29 * ease(p, .19, .72));
      cup.localTransform = _at(0, .35, 0)
        ..rotateX(_halfTurn * (ease(p, .20, .73) - 1));
    });
    for (final side in [-1, 1]) {
      final chair = _attach(table, 'chair');
      final legs = _attach(chair, 'chairLegs'),
          seat = _attach(chair, 'chairSeat');
      _joints.add((p) {
        final up = ease(p, .20, .73), angle = up * _halfTurn;
        chair.localTransform = _at(side * .37, 0, .01)
          ..rotateY(side * .27 * up);
        legs.position = Vector3(
          0,
          .085 + .134 * math.cos(angle),
          -.063 + .134 * math.sin(angle),
        );
        seat.localTransform = _at(0, .183, 0)..rotateX(angle - _halfTurn);
      });
    }
  }
}

class _Walls {
  _Walls(FoldBook book, this.parent, this.name, this.width, this.depth) {
    front = book._attach(parent, '$name.front');
    rear = book._attach(parent, '$name.rear');
    for (final side in [-1, 1]) {
      final outer = book._attach(parent, '$name.outer');
      flanks.add((side, outer, book._attach(outer, '$name.inner')));
    }
  }

  final String name;
  final double width, depth;
  final Node parent;
  late final Node front, rear;
  final flanks = <(int, Node, Node)>[];

  // The two halves of each accordion wall have opposite angles. Their
  // lateral offsets cancel, so the rear always stays parallel to the front.
  double expand(double t) {
    final a = .031 + (_halfTurn - .031) * t;
    final span = depth * math.sin(a);
    rear.localTransform = _at(0, 0, -span - .009)..rotateY(math.pi);
    for (final (side, outer, inner) in flanks) {
      final left = side < 0;
      outer.localTransform = _at(side * width / 2, 0, -.006)
        ..rotateY(left ? a : math.pi - a);
      inner.localTransform = _at(depth / 2, 0, 0)
        ..rotateY(side * (2 * a - math.pi));
    }
    return span;
  }
}

class _Roof {
  _Roof(FoldBook book, _Walls walls, this.height, this.rise)
    : depth = walls.depth,
      front = book._attach(walls.parent, '${walls.name}.roof'),
      rear = book._attach(walls.parent, '${walls.name}.roof'),
      ends = book._attach(walls.parent, '${walls.name}.gables');

  final Node front, rear, ends;
  final double depth, height, rise;
  late final length = math.sqrt(depth * depth / 4 + rise * rise);
  late double angle;

  // The roof boards meet at the ridge for every bellows depth.
  double raise(double span) {
    angle = math.asin(span / (2 * length));
    final peak = length * math.cos(angle);
    front.localTransform = _at(0, height, .026)..rotateX(-angle);
    rear.localTransform = _at(0, height, .026 - span)
      ..rotateY(math.pi)
      ..rotateX(-angle);
    ends.localTransform = _at(0, height, .026)
      ..scaleByDouble(1, peak / rise, span / depth, 1);
    return peak;
  }
}

import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Quaternion, Matrix4;

import 'model.dart';
import 'fjord.dart' show mix;

const _stations = [-4.65, -2.48, -.31, 1.86, 4.03];
const _oak = 0x946335, _ash = 0xc59a62, _brass = 0xb99152, _tar = 0x372720;
Vector3 _hull(double z, double level, double side) {
  final t = min(1.0, z.abs() / 8.2);
  final beam = .057 + 1.72 * pow(1 - pow(t, 2.75), .69);
  final shape = .5 * sin(level * pi * .59) + .52 * pow(level, .47);
  return Vector3(
    side * beam * shape,
    mix(-.86 + .32 * pow(t, 2.6), 1.22 + 1.7 * pow(t, 3.6), level),
    z - z.sign * 1.63 * pow(t, 4) * (1 - level),
  );
}

void _planks(Model m) {
  const colors = [
    0xa17a50,
    0x9a724c,
    0x96704d,
    0xa78259,
    0x916f50,
    0xa9855c,
    0xa78159,
    0x946d48,
  ];
  m.use(Finish.planks);
  for (final side in sides) {
    for (int i = 0; i < 68; i++) {
      final a = 16.4 * i / 68 - 8.2, b = 16.4 * (i + 1) / 68 - 8.2;
      for (int k = 0; k < 8; k++) {
        final lo = k / 8, hi = (k + 1) / 8;
        final lip = Vector3(side * .034, -.025, 0);
        final start = _hull(a, lo, side), end = _hull(b, lo, side);
        m.quad(
          start + lip,
          end + lip,
          _hull(b, hi, side),
          _hull(a, hi, side),
          colors[k],
          u: a * .22,
          width: (b - a) * .22,
          v: k * .47,
          height: .45,
        );
        m.quad(start, end, end + lip, start + lip, _tar);
      }
      for (final (level, r, c) in [
        (1.0, .108, _ash),
        (.955, .027, _brass),
        (.858, .046, _oak),
      ]) {
        m.rod(_hull(a, level, side), _hull(b, level, side), r, c);
      }
      if (i.isEven) {
        final p = _hull(a, .8, side);
        m.ball(p, .034, .034, .034, _tar, count: 6);
      }
    }
  }
  for (int i = -5; i <= 5; i++) {
    m.box(Vector3(i * .193, .04, 0), .19, .08, 12.1 - i.abs() * .95, 0xad8859);
  }
  for (final z in [..._stations, -5.85]) {
    m.box(Vector3(0, .67, z), _hull(z, .77, 1).x * 1.48, .14, .42, _ash);
  }
}

void _carvings(Model m) {
  for (final side in sides) {
    final points = side > 0
        ? [
            (7.56, 1.77),
            (7.99, 2.47),
            (8.46, 3.31),
            (8.59, 4.04),
            (8.43, 4.52),
            (8.58, 4.77),
          ]
        : [
            (7.54, 1.88),
            (8.13, 2.71),
            (8.6, 3.27),
            (8.69, 3.73),
            (8.46, 4.02),
            (8.11, 3.89),
            (8.09, 3.59),
            (8.32, 3.55),
          ];
    final radius = side > 0 ? .21 : .145;
    Vector3 at(int i) => Vector3(0, points[i].$2, side * points[i].$1);
    for (int i = 1; i < points.length; i++) {
      m.rod(at(i - 1), at(i), radius, 0x724325, count: 12);
      m.ball(at(i), radius, radius, radius, 0x724325);
      for (final s in sides) {
        final edge = Vector3(s * radius, 0, 0);
        m.rod(at(i - 1) + edge, at(i) + edge, .026, _brass);
      }
    }
    m.rod(Vector3(0, -.49, 6.54 * side), at(0), .12, _oak);
  }
  m.ball(Vector3(0, 4.59, 8.64), .225, .305, .43, _ash);
  m.ball(Vector3(0, 4.51, 9.12), .199, .152, .44, _oak);
  m.ball(Vector3(0, 4.3, 9.04), .175, .09, .36, _ash);
  for (final s in sides) {
    m.ball(Vector3(s * .206, 4.64, 8.79), .041, .088, .106, _brass);
    m.ball(Vector3(s * .244, 4.645, 8.81), .022, .045, .047, _tar);
    m.ball(Vector3(s * .156, 4.58, 9.35), .042, .035, .044, _tar);
    m.rod(
      Vector3(s * .137, 4.79, 8.49),
      Vector3(s * .24, 5.11, 8.16),
      .083,
      _ash,
      end: .014,
    );
  }
  for (int i = 0; i < 5; i++) {
    m.rod(
      Vector3(0, 3.5 + i * .205, 8.36 + i * .026),
      Vector3(0, 3.66 + i * .213, 8.06 + i * .041),
      .085,
      _ash,
      end: .014,
    );
  }
}

void _shields(Model m) {
  const colors = [0xa84c32, 0x3f685e, 0xc79a53, 0x627e81, 0x944931, 0xd2b57a];
  const positions = [-6.25, -5.46, -3.5, -1.34, .72, 2.95, 5.12, 6.05];
  m.use(Finish.paint);
  for (final side in sides) {
    for (final (k, z) in positions.indexed) {
      final p = _hull(z, .94, side)..y -= .15;
      final radius = z.abs() > 5.9 ? .4 : .495;
      final normal = Vector3(side, .13, z * .032).normalized();
      final across = normal.cross(Vector3(0, 1, 0)).normalized();
      final up = across.cross(normal);
      final center = p + normal * .13;
      Vector3 rim(int i) =>
          center +
          (across * cos(tau * i / 40) + up * sin(tau * i / 40)) * radius;
      final c = colors[(k + (side > 0 ? 3 : 0)) % colors.length];
      for (int i = 0; i < 40; i++) {
        final a = rim(i), b = rim(i + 1);
        m.quad(a, b, b - normal * .135, a - normal * .135, _tar);
        m.rod(a, b, .027, 0x674e36, count: 5);
        m.data.normal(normal).color(pigment(i % 10 == 0 ? _brass : c));
        m.data.addTriangle(
          m.data.addVertex(center),
          m.data.addVertex(b),
          m.data.addVertex(a),
        );
        if (i % 5 == 0) {
          m.ball(a * .83 + center * .17, .022, .022, .022, _brass, count: 6);
        }
      }
      m.ball(center, .123, .166, .166, 0x3b3125);
      m.ball(center + normal * .07, .091, .112, .112, 0x826443);
    }
  }
}

void _sail(Model m) {
  final mast = Vector3(0, 9.22, .54);
  Vector3 yard(double r) => Vector3(.735 * r, 8.55 + r * .052, .54 - .678 * r);
  m.rod(Vector3(0, .12, .54), mast, .172, _ash, end: .085, count: 16);
  m.rod(yard(-4.58), yard(4.58), .098, _oak, end: .077, count: 14);
  for (final s in sides) {
    for (int i = 0; i < 3; i++) {
      m.rope(
        mast - Vector3(0, .38 + i * .055, 0),
        _hull(-2.91 + i * 1.22, 1, s),
        .08,
        .025,
        0x735c33,
      );
    }
    m.rope(mast - Vector3(0, .35, 0), yard(s * 3.85), .035, .029, 0x936f42);
    m.rope(yard(s * 4.51), _hull(-6.65, 1, s), .14, .024, 0xb08a54);
    m.rope(
      mast - Vector3(0, .14, 0),
      Vector3(0, 2.72, s * 8.04),
      .095,
      .035,
      0x876539,
    );
  }
  m.use(Finish.canvas);
  for (int i = 0; i <= 32; i++) {
    final v = i / 32;
    for (int j = 0; j <= 54; j++) {
      final u = j / 54, f = sin(pi * u), r = (2 * u - 1) * mix(4.25, 3.84, v);
      final swell = .14 + 1.45 * sin(pi * v) * (.32 + .68 * f) + .78 * f * v;
      final p =
          yard(r) +
          Vector3(
            .678 * swell,
            -.13 - v * (4.92 + .36 * (2 * u - 1).abs()) + .28 * f * v,
            .735 * swell,
          );
      m.data.normal(Vector3(-.678, 0, -.735));
      final k = m.point(p, u, v);
      if (i > 0 && j > 0) {
        m.data.addTriangle(k - 56, k - 55, k - 1).addTriangle(k - 55, k, k - 1);
      }
    }
  }
  m.use(Finish.pennant);
  for (int i = 0; i <= 18; i++) {
    final u = i / 18;
    for (int j = 0; j < 2; j++) {
      final k = m.point(
        mast + Vector3(-.41 * u, .02 - .41 * j * (1 - u) - .08 * u, -1.42 * u),
        u,
        j.toDouble(),
      );
      if (i > 0 && j == 1) {
        m.data.addTriangle(k - 3, k - 1, k).addTriangle(k - 3, k, k - 2);
      }
    }
  }
}

class Longship {
  final root = Node(name: 'Northbound');
  final crew = <_Rower>[];
  Longship(PreprocessedMaterial material) {
    final m = Model();
    _planks(m);
    _carvings(m);
    _shields(m);
    _sail(m);
    // Coxswain at the stern, sitting aft of the five pairs of rowers.
    m.use(Finish.paint);
    m.rod(
      Vector3(0, .77, -5.83),
      Vector3(0, 1.35, -5.82),
      .23,
      0x55443a,
      end: .19,
    );
    m.ball(Vector3(0, 1.49, -5.81), .146, .195, .142, 0xb38256);
    m.ball(Vector3(0, 1.58, -5.85), .158, .168, .132, 0x513a2a);
    for (final s in sides) {
      m.rod(
        Vector3(s * .18, 1.29, -5.84),
        Vector3(s * .24, 1.02, -5.63),
        .082,
        0x55443a,
      );
      m.rod(
        Vector3(s * .24, 1.02, -5.63),
        Vector3(s * .16, .96, -5.52),
        .065,
        0xb38256,
      );
    }
    for (final s in sides) {
      final p = Vector3(.8 * s, 2.1, 6.82 * s);
      m.use(Finish.paint);
      m.rod(p - Vector3(0, .82, 0), p, .065, _oak);
      m.ball(p + Vector3(0, .205, 0), .195, .09, .195, _tar);
      m.use(Finish.lamp);
      m.ball(p, .125, .207, .125, 0xffbf54);
    }
    root.add(m.node('Clinker hull, sail and rigging', material));
    final paddle = Model()
      ..rod(Vector3(0, -1.14, 0), Vector3(0, 3.1, 0), .045, _ash)
      ..ball(Vector3(0, 3.26, 0), .06, .46, .164, _ash);
    final oar = Mesh(paddle.data.build(retainCpuData: false), material);
    final limb = Model()
      ..rod(Vector3.zero(), Vector3(0, 1, 0), .07, 0xac7652, end: .055);
    final arm = Mesh(limb.data.build(retainCpuData: false), material);
    for (final s in sides) {
      for (final z in _stations) {
        crew.add(_Rower(root, material, oar, arm, crew.length, s, z));
      }
    }
  }

  void update(double phase, void Function(Vector3) contact) {
    for (final member in crew) {
      member.row(phase, root.globalTransform, contact);
    }
  }
}

class _Rower {
  final double side, z;
  final int index;
  final Node body, paddle;
  final List<Node> arms = [];
  bool submerged = false;
  static final _up = Vector3(0, 1, 0);

  _Rower(
    Node parent,
    PreprocessedMaterial mat,
    Mesh oar,
    Mesh arm,
    this.index,
    this.side,
    this.z,
  ) : body = Node(name: 'Crew $index'),
      paddle = Node(name: 'Oar $index', mesh: oar) {
    final shirt = [
      0x415753,
      0x754238,
      0x8d7d59,
      0x37444b,
      0x546872,
      0x8d6133,
    ][index % 6];
    final hair = [0x57371c, 0xb58648, 0x36291d, 0x81462b][index % 4];
    final man = Model()
      ..rod(Vector3(0, .1, 0), Vector3(0, .54, 0), .22, shirt, end: .197)
      ..ball(Vector3(0, .51, 0), .253, .144, .18, shirt)
      ..rod(Vector3(0, .21, 0), Vector3(0, .27, 0), .23, _tar)
      ..ball(Vector3(0, .793, -.025), .144, .181, .146, 0xc28b65)
      ..ball(Vector3(0, .855, .012), .151, .15, .148, hair)
      ..ball(Vector3(0, .713, -.095), .127, .131, .105, hair)
      ..ball(Vector3(0, .79, -.169), .037, .04, .046, 0xc28b65);
    if (index % 3 != 1) {
      man.ball(
        Vector3(0, .94, 0),
        .16,
        .105,
        .16,
        index.isEven ? shirt : 0x554938,
      );
    }
    body.add(man.node('Tunic', mat));
    body.position = Vector3(side * (.78 - .14 * pow(z / 4.65, 2)), .75, z);
    paddle.position = _hull(z - .06, .88, side)
      ..y = 1.015 + .12 * pow(z / 5, 2);
    for (int i = 0; i < 4; i++) {
      arms.add(Node(name: 'Arm', mesh: arm));
    }
    parent.addAll([body, paddle, ...arms]);
  }

  void _segment(Node node, Vector3 a, Vector3 b) {
    final d = b - a;
    node.localTransform = Matrix4.compose(
      a,
      Quaternion.fromTwoVectors(_up, d.normalized()),
      Vector3(1, d.length, 1),
    );
  }

  void row(double phase, Matrix4 world, void Function(Vector3) contact) {
    final t = phase + .045 * (index % 5);
    final sweep = .448 * cos(t),
        dy = (.19 - .57 * sin(t) - paddle.position.y) / 3.7;
    final flat = sqrt(1 - dy * dy);
    final direction = Vector3(side * flat * cos(sweep), dy, flat * sin(sweep));
    paddle.rotation = Quaternion.fromTwoVectors(_up, direction);
    final lean = -.14 + .24 * cos(t);
    body.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), lean);
    for (final (i, s) in sides.indexed) {
      final shoulder =
          body.position + Vector3(s * .185, .526, .017 + lean * .49);
      final hand = paddle.position - direction * (s == side ? .72 : 1.03);
      final axis = hand - shoulder;
      final reach = axis.normalize();
      final bend = Vector3(s * .3, -.96, .31);
      bend.sub(axis * bend.dot(axis));
      final elbow =
          shoulder +
          axis * (reach * .5) +
          bend.normalized() * sqrt(max(0, .31 * .31 - reach * reach * .25));
      _segment(arms[i * 2], shoulder, elbow);
      _segment(arms[i * 2 + 1], elbow, hand);
    }
    final tip = world.transformed3(paddle.position + direction * 3.7);
    final wet = tip.y <= 0;
    if (wet != submerged) {
      final start = world.transformed3(paddle.position + direction * 2.71);
      if (start.y > 0) {
        // Entry is along the blade. At release the tip has just cleared
        // the plane, so use its projection at the end of the stroke.
        contact(
          wet
              ? tip + (start - tip) * (-tip.y / (start.y - tip.y))
              : (tip..y = 0),
        );
      }
      submerged = wet;
    }
  }
}

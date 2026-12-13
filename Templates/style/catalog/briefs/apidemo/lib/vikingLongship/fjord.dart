import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Vector3, Matrix4;

import 'model.dart';

double mix(double a, double b, double t) => a + (b - a) * t;
double smooth(double a, double b, double x) {
  final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double channel(double z) => 9 * sin(z * .01) + 12 * sin(z * .0043);
double coast(double z, double side) =>
    channel(z) +
    side *
        (58 +
            14 * sin(z * .021 + side * 1.5) +
            12 * sin(z * .008 + side * 4.2) +
            6 * sin(z * .047 + side * .8) +
            (side < 0 ? 9 : 0));

double _hash(int x, int y) {
  var h = (x * 374761393 + y * 668265263) & 0xffffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0xffffffff;
  return (h ^ (h >> 16)) / 4294967296;
}

double _noise(double x, double y) {
  final i = x.floor(), j = y.floor();
  final u = smooth(0, 1, x - i), v = smooth(0, 1, y - j);
  return mix(
    mix(_hash(i, j), _hash(i + 1, j), u),
    mix(_hash(i, j + 1), _hash(i + 1, j + 1), u),
    v,
  );
}

double _ridge(double x, double y) =>
    .55 * _noise(x, y) +
    .26 * _noise(x * 2.07, y * 2.07) +
    .13 * _noise(x * 4.16, y * 4.16) +
    .06 * _noise(x * 8.5, y * 8.5);
double _bell(double x) => exp(-x * x);

// Distance inland is relative to the curved shoreline on each side.
// All scenery, waterfalls and the camera sample this same height field.
double elevation(double d, double z, double side) {
  if (d <= 0) return d * .39;
  final p = z + (side > 0 ? 37 : 192);
  final village = side > 0 ? _bell((z - 17) / 34) : 0.0;
  final detail = _ridge(d * .037 + side * 25, p * .034);
  final broad = _ridge(d * .01 + 6, p * .011);
  final rim = 2.4 + 3.3 * _noise(p * .046, side * 9) + 15 * village;
  final wall = 16 + 13 * _noise(p * .028, side * 40) + 8 * sin(p * .061);
  var h =
      1.6 * (1 - exp(-d * .49)) +
      .035 * d +
      wall *
          smooth(rim, rim + 4.9 + 4.3 * _noise(p * .07, 5), d) *
          (1 - village * .97);
  h +=
      (11 + 16 * broad) *
      smooth(16 + 25 * village, 61 + 34 * village, d) *
      (.47 + .77 * _noise(p * .014, 5));
  h +=
      smooth(4, 27, d) *
          ((detail - .49) * 12 +
              6 * (1 - (2 * _noise(d * .017 + p * .002, p * .022) - 1).abs())) +
      smooth(47, 113, d) * (detail - .5) * 21;
  h +=
      max(
        2,
        14 + 68 * pow(_ridge(p * .014, side * 4), 2.1) + 24 * sin(p * .022),
      ) *
      _bell((d - 90 - 22 * sin(p * .014)) / 49) *
      smooth(30, 90, d);
  final peak = 240 + 42 * sin(p * .008) + 22 * cos(p * .024);
  final height =
      64 +
      57 * (1 - (2 * _noise(p * .013, 13 + side) - 1).abs()) +
      43 * _ridge(p * .021, side * 4) +
      29 * sin(p * .014);
  h +=
      height *
      exp(-pow((d - peak).abs() / (54 + 22 * broad), 1.22)) *
      smooth(81, 161, d);
  h += smooth(200, 500, d) * (59 + 64 * _ridge(d * .006, p * .014));
  final shelf = side > 0
      ? smooth(39, 52, z) * (1 - smooth(74, 103, z))
      : smooth(181, 207, z) * (1 - smooth(232, 253, z));
  final edge = 4.3 + 1.3 * sin(z * .38) + .56 * sin(z * .89);
  h +=
      shelf *
      (19 + 6 * _noise(z * .11, side)) *
      smooth(edge, edge + 2.7, d) *
      (1 - smooth(32, 74, d));
  final fault = ((h + .12 * z) / 2.7) % 1;
  h += smooth(3, 15, d) * .84 * (smooth(.34, .79, fault) - fault);
  h +=
      smooth(46, 156, d) *
      ((_ridge(d * .08, z * .07) - .46) * 10 +
          5 * (1 - (_noise(d * .074 + z * .036, z * .024) * 2 - 1).abs()));
  final crest = side > 0 ? 284 : 466;
  final r = z - crest;
  final a = d - 103 - 13 * sin(r * .039) - r * .11;
  h +=
      _bell(r / 149) *
      smooth(10, 75, d) *
      (90 + 20 * sin(r * .034) + 14 * sin(r * .079) + 20 * (detail - .5)) *
      max(0, 1 - a.abs() / 108);
  if (side > 0 && z > 394) {
    final q = z - 577, offset = 78 + .13 * q + 7 * sin(q * .034);
    h +=
        smooth(394, 503, z) *
        (1 - smooth(669, 769, z)) *
        max(
          0,
          1 - (d - offset).abs() / (d < offset ? max(19, offset - 6) : 108),
        ) *
        (104 + 20 * sin(q * .029) + 8 * sin(q * .071) + 20 * (detail - .5));
  }
  return h - .19 * max(0, h - 45);
}

Model _spruce(int seed) {
  final tree = Model();
  final rng = Random(seed);
  tree.rod(
    Vector3.zero(),
    Vector3(0, .96, 0),
    .017,
    0x48382b,
    end: .004,
    count: 5,
  );
  for (int i = 0; i < 10; i++) {
    final h = .14 + i * .081;
    final width = (1 - h) * .14 + .026;
    final phase = rng.nextDouble() * tau;
    final apex = Vector3(0, min(1, h + .215), 0);
    final ring = <Vector3>[];
    for (int j = 0; j < 16; j++) {
      final a = phase + tau * j / 16;
      final r = width * (j.isEven ? .66 : 1 + rng.nextDouble() * .32);
      ring.add(
        Vector3(
          cos(a) * r,
          h - (j.isEven ? 0 : .044 + rng.nextDouble() * .04),
          sin(a) * r,
        ),
      );
    }
    tree.use(Finish.needles, .53 + h * .56);
    for (int j = 0; j < 16; j++) {
      final a = ring[j], b = ring[(j + 1) % 16];
      tree.data
          .color(pigment([0x30483c, 0x49664a, 0x42604b, 0x60785a][seed]))
          .normal((apex - a).cross(b - a).normalized());
      tree.data.addTriangle(
        tree.data.addVertex(a),
        tree.data.addVertex(apex),
        tree.data.addVertex(b),
      );
    }
  }
  return tree;
}

Future<void> addFjord(Scene scene, PreprocessedMaterial material) async {
  final rng = Random(392781);
  final trees = List.generate(
    4,
    (i) => _spruce(i).data.build(retainCpuData: false),
  );
  final cols = <double>[
    -5,
    -1,
    0,
    for (int i = 1; i <= 20; i++) i * .8,
    for (int i = 9; i <= 32; i++) i * 2.0,
    for (int i = 17; i <= 40; i++) i * 4.0,
    for (int i = 21; i <= 52; i++) i * 8.0,
    450,
    500,
    560,
  ];
  for (final side in sides) {
    for (int start = -288; start < 1056; start += 96) {
      final rock = Model()..use(Finish.rock);
      final grove = [
        for (final tree in trees)
          InstancedMesh(geometry: tree, material: material),
      ];
      final rows = List.generate(67, (j) {
        final z = start + (j - 1) * 1.5;
        return [
          for (final d in cols)
            Vector3(coast(z, side) + d * side, elevation(d, z, side), z),
        ];
      });
      for (int j = 1; j <= 65; j++) {
        for (int k = 0; k < cols.length; k++) {
          final n =
              (rows[j + 1][k] - rows[j - 1][k])
                  .cross(
                    rows[j][min(k + 1, cols.length - 1)] -
                        rows[j][max(k - 1, 0)],
                  )
                  .normalized() *
              side;
          final p = rows[j][k];
          // Sample the nearby slope towards the sun for soft contact shadows.
          final above =
              rows[min(66, j + 4)][max(
                0,
                min(cols.length - 1, k - (side * 4).round()),
              )];
          final shade = smooth(1, 10, above.y - p.y);
          rock.use(Finish.rock, 1 - .57 * shade);
          rock.data.normal(n);
          final id = rock.data.addVertex(p);
          if (j > 1 && k > 0) {
            final up = id - cols.length;
            if (side > 0) {
              rock.data
                  .addTriangle(up - 1, id - 1, up)
                  .addTriangle(up, id - 1, id);
            } else {
              rock.data
                  .addTriangle(up - 1, up, id - 1)
                  .addTriangle(up, id, id - 1);
            }
          }
        }
      }
      scene.add(rock.node('Granite $side / $start', material));
      for (int i = 0; i < 1680; i++) {
        final z = start + 96 * rng.nextDouble();
        final d = 1.3 + pow(rng.nextDouble(), 1.6) * 100;
        if (side > 0 && z > -30 && z < 47 && d < 20) continue;
        if (d < 13 &&
            (side > 0
                ? (z - 59).abs() < 5 || (z - 364).abs() < 2
                : (z - 216).abs() < 4 ||
                      (z + 52).abs() < 3 ||
                      (z - 544).abs() < 4)) {
          continue;
        }
        final y = elevation(d, z, side);
        if (y > 70 ||
            (elevation(d + 1, z, side) - y).abs() > 1.1 ||
            _noise(z * .045, d * .08) < .28) {
          continue;
        }
        final scale =
            (3.5 + rng.nextDouble() * 6.8) * (1 - .55 * smooth(35, 70, y));
        grove[rng.nextInt(4)].addInstance(
          Matrix4.translationValues(coast(z, side) + side * d, y - 1.06, z)
            ..scaleByDouble(scale, scale, scale, 1),
        );
      }
      for (final group in grove) {
        if (group.instanceCount > 0) {
          scene.add(
            Node(name: 'Spruces')..addComponent(InstancedMeshComponent(group)),
          );
        }
      }
      await Future<void>.delayed(Duration.zero);
    }
  }
  _horizon(scene, material);
  _village(scene, material);
  _falls(scene, material);
}

// Continue the skyline past each end of the navigable strait.
void _horizon(Scene scene, PreprocessedMaterial material) {
  for (final side in sides) {
    final ridge = Model()..use(Finish.rock);
    for (int i = 0; i <= 96; i++) {
      final x = i * 7.5 - 360;
      final summit =
          79 +
          106 * max(0, 1 - (x + 81).abs() / 133) +
          63 * _ridge(x * .012, side * 42) +
          12 * _noise(x * .051, side * 7);
      for (int k = 0; k <= 12; k++) {
        final t = k / 12;
        final z =
            (side > 0 ? 904.0 : -242.0) +
            side * (t * 188 + 37 * _noise(x * .016, t * 3));
        final j = ridge.data.addVertex(
          Vector3(x, t * (summit + 12 * _noise(x * .04, t * 8)) - 3, z),
        );
        if (i > 0 && k > 0) {
          ridge.data
              .addTriangle(j - 14, j - 1, j - 13)
              .addTriangle(j - 13, j - 1, j);
        }
      }
    }
    scene.add(ridge.node('Fjord head', material));
    final stones = Model()..use(Finish.rock);
    final rng = Random(side > 0 ? 417 : 91);
    for (int i = 0; i < 250; i++) {
      final z = rng.nextDouble() * 1000 - 170;
      if (side > 0 && z > -21 && z < 42) continue;
      final d = rng.nextDouble() * 2.3 - 1.32;
      final r = .14 + .83 * pow(rng.nextDouble(), 3);
      stones.ball(
        Vector3(coast(z, side) + side * d, elevation(d, z, side) - .08, z),
        r * .91,
        r * .84,
        r * 1.12,
        0xffffff,
        count: 6,
      );
    }
    scene.add(stones.node('Shore rocks', material));
  }
}

void _village(Scene scene, PreprocessedMaterial material) {
  for (final (z, d, w, l, h, yaw) in [
    (20.0, 12.0, 5.0, 8.0, 3.2, -.2),
    (-5.0, 8.0, 3.8, 5.6, 2.36, .32),
    (32.0, 6.0, 4.0, 6.3, 2.75, -.34),
    (39.0, 11.0, 3.7, 6.0, 2.55, .1),
    (14.0, 3.8, 2.6, 3.8, 1.8, .42),
    (-17.0, 13.0, 4.4, 6.8, 2.7, -.36),
  ]) {
    final m = Model()..use(Finish.planks);
    final floor = elevation(d, z, 1) - .16;
    var depth = 1.0;
    for (final a in sides) {
      for (final b in sides) {
        final dx = a * w * .54, dz = b * l * .54;
        final px = coast(z, 1) + d + dx * cos(yaw) + dz * sin(yaw);
        final pz = z - dx * sin(yaw) + dz * cos(yaw);
        depth = max(depth, floor - elevation(px - coast(pz, 1), pz, 1) + .6);
      }
    }
    m.box(Vector3(0, -depth * .5, 0), w + .12, depth + .16, l + .17, 0x544a40);
    for (int k = 0; k < h / .25; k++) {
      m.box(
        Vector3(0, k * .25 + .12, 0),
        w + k % 2 * .14,
        .253,
        l + (1 - k % 2) * .15,
        k % 3 == 0 ? 0x69422c : 0x916341,
      );
    }
    void roof(double base, double width, double length) {
      for (final s in sides) {
        final x = s * width * .5;
        final y = base + width * .44;
        m.quad(
          Vector3(x, base, -length / 2),
          Vector3(x, base, length / 2),
          Vector3(0, y, length / 2),
          Vector3(0, y, -length / 2),
          0x685739,
        );
        for (final end in sides) {
          final z = end * length * .5;
          m.rod(Vector3(x, base, z), Vector3(0, y, z), .11, 0x35281d);
          m.quad(
            Vector3(x, base, z),
            Vector3(0, base, z),
            Vector3(0, y, z),
            Vector3(x, base + .01, z),
            0x754325,
          );
        }
        m.rod(
          Vector3(x, base, -length / 2),
          Vector3(x, base, length / 2),
          .13,
          0x382a20,
        );
      }
    }

    roof(h, w + 1, l + .9);
    if (z == 20) {
      m.box(Vector3(0, h + 2, 0), w * .54, 2, l * .47, 0x683920);
      roof(h + 3, w * .68, l * .58);
    }
    for (final s in sides) {
      for (final t in sides) {
        m.use(Finish.lamp);
        m.box(
          Vector3(s * (w / 2 + .08), h * .51, t * l * .26),
          .1,
          .51,
          .58,
          0xffcc74,
        );
        m.use(Finish.paint);
        m.box(
          Vector3(s * (w / 2 + .16), h * .51, t * l * .26),
          .07,
          .56,
          .06,
          0x382819,
        );
        m.box(Vector3(s * w * .49, h * .47, t * l * .48), .19, h, .2, 0x462e1a);
      }
      m.box(Vector3(0, h * .39, s * (l / 2 + .11)), .9, h * .78, .12, 0x382519);
    }
    scene.add(
      m.node('Longhouse', material)
        ..localTransform = (Matrix4.translationValues(coast(z, 1) + d, floor, z)
          ..rotateY(yaw)),
    );
  }
  final pier = Model()..use(Finish.planks);
  for (final z in [18.0, -4.0]) {
    final x = coast(z, 1);
    for (int k = 0; k < 24; k++) {
      pier.box(Vector3(x - 6 + .4 * k, .97, z), .39, .15, 2, 0x926338);
    }
    for (final side in sides) {
      for (int k = 0; k < 4; k++) {
        pier.box(
          Vector3(x - 6 + 2.6 * k, 0, z + side * .88),
          .22,
          2.63,
          .22,
          0x583923,
        );
      }
    }
  }
  scene.add(pier.node('Jetties', material));
}

void _falls(Scene scene, PreprocessedMaterial material) {
  for (final (z, s, w) in [
    (57.0, 1.0, 3.35),
    (61.5, 1.0, 1.12),
    (216.0, -1.0, 5.0),
    (364.0, 1.0, 2.8),
    (-52.0, -1.0, 2.8),
    (544.0, -1.0, 5.0),
  ]) {
    final m = Model()..use(Finish.cascade);
    final top = elevation(8.8, z, s);
    for (int j = 0; j <= 60; j++) {
      final t = j / 60, y = mix(top, .03, t);
      for (int i = 0; i <= 8; i++) {
        final u = i / 8;
        final a =
            z +
            (u - .5) * w * (.81 + t * .46) +
            sin(t * 3.5) * .65 +
            .14 * sin(t * 11 + u * 4);
        var d = 8.8;
        while (d > 0 && elevation(d, a, s) > y - .38) {
          d -= .13;
        }
        final k = m.point(
          Vector3(coast(a, s) + s * (d - .6 - 2 * pow(t, 8)), y, a),
          u,
          t,
        );
        if (j > 0 && i > 0) {
          m.data.addTriangle(k - 10, k - 9, k - 1).addTriangle(k - 9, k, k - 1);
        }
      }
    }
    scene.add(m.node('Silver falls', material));
  }
}

part of 'geometry.dart';

extension Valley on ReachBuilder {
  void terrain() {
    // Denser sampling along both banks and where the creek breaks into falls.
    final offsets = [
      -38.0,
      -27.0,
      -21.0,
      -17.0,
      -14.0,
      for (int i = -48; i <= 48; i++) i * .25,
      14.0,
      17.0,
      21.0,
      27.0,
      38.0,
    ];
    land.paint(0x73775b, 0);
    for (int i = 0; i <= 104; i++) {
      final p = Trail(begin + i * .25),
          a = Trail(p.s - .12),
          b = Trail(p.s + .12);
      for (int j = 0; j < offsets.length; j++) {
        final d = offsets[j], h = p.ground(d);
        final dx = Vector3(.24, p.ground(d + .12) - p.ground(d - .12), 0);
        final dz = b.at(d, b.ground(d)) - a.at(d, a.ground(d));
        final n = dx.cross(dz).normalized();
        final k = land.point(
          p.at(d, h),
          n,
          d,
          p.s,
          mix(.35, 1, smooth(.82, 1.45, d.abs())),
        );
        if (i * j != 0) {
          land.face(k - offsets.length - 1, k - offsets.length, k, k - 1);
        }
      }
    }
    water.paint(0xffffff, 0);
    for (int i = 0; i <= 208; i++) {
      final p = Trail(begin + i * .125);
      final slope = (Trail(p.s + .06).water - Trail(p.s - .06).water) / .12;
      final foam = (Trail(p.s + 1.08).water - p.water).clamp(.0, 1.0);
      for (int j = 0; j <= 20; j++) {
        final u = j / 10 - 1;
        final d = p.creek + u * (p.radius + .48);
        final k = water.point(
          p.at(d, p.water),
          Vector3(0, 1, slope).normalized(),
          u,
          slope,
          foam,
        );
        if (i * j != 0) water.face(k - 22, k - 21, k, k - 1);
      }
    }
  }

  void pathway() {
    final kind = Trail(begin + .1).kind;
    final board = kind == Habitat.shelf, bridge = kind == Habitat.crossing;
    final count = switch (kind) {
      Habitat.shelf => 118,
      Habitat.ford => 34,
      Habitat.slot => 84,
      Habitat.falls => 68,
      Habitat.steps || Habitat.roots => 62,
      _ => 50,
    };
    final ds = reach / count;
    for (int i = 0; i < count; i++) {
      final p = Trail(begin + (i + .5) * ds), h = p.y + .04;
      final w = p.half + .04;
      if (kind == Habitat.ford && p.t > .16 && p.t < .84) {
        rock(
          p.at(sign() * .055, h - .34),
          .59 + r(.065),
          .34,
          ds * .455,
          flat: true,
        );
        continue;
      }
      final split = board || bridge || r() < .65 ? 1 : 2;
      final middle = r(.48) - .24;
      for (int col = 0; col < split; col++) {
        final lo = (col == 0 ? -w - r(.048) : middle) + .009,
            hi = (col == split - 1 ? w + r(.048) : middle) - .009;
        final cut = board ? .012 : .036 + r(.054), z = ds * .5 - .007;
        final tilt = r(.021) - .0105, ox = r(20), oz = r(20);
        land.paint(
          board ? 0x926849 : pick([0x948e7d, 0x86867c, 0x837f71, 0x9a9585]),
          board ? 3 : 2,
          .80 + r(.32),
        );
        final rim = <int>[];
        for (final (d, l) in [
          (lo + cut, -z),
          (hi - cut, -z),
          (hi, -z + cut),
          (hi, z - cut),
          (hi - cut, z),
          (lo + cut, z),
          (lo, z - cut),
          (lo, -z + cut),
        ]) {
          final bevel = board ? .009 : .023;
          final inward = d < (hi + lo) / 2 ? bevel : -bevel;
          final q = Trail(p.s + l);
          final v = q.at(d, h + d * tilt);
          final out = Vector3(-inward, 0, -l.sign * bevel).normalized();
          final cap = v - out * bevel;
          rim.add(land.point(cap, up, d + ox, l + oz));
          land.point(
            v - up * bevel,
            (out + up).normalized(),
            d + ox,
            l + oz,
            .8,
          );
          land.point(
            v - up * (board ? .105 : .31),
            out,
            d + ox,
            l + oz - .26,
            .33,
          );
        }
        final top = land.point(
          p.at((lo + hi) * .5, h + .004),
          up,
          (lo + hi) * .5 + ox,
          oz,
        );
        for (int j = 0; j < 8; j++) {
          final a = rim[j], b = rim[(j + 1) % 8];
          land.idx.addAll([top, a, b]);
          land.face(b, a, a + 1, b + 1);
          land.face(b + 1, a + 1, a + 2, b + 2);
        }
        for (int j = 0; j < (board ? 1 : 3); j++) {
          if (r() > .48) continue;
          final d = mix(lo, hi, r()), l = (r() - .5) * ds * .62;
          final a = Trail(p.s + l).at(d, h + tilt * d + .012);
          final angle = r(tau),
              v = Vector3(cos(angle), 0, sin(angle)) * (.028 + r(.053));
          final u = v.cross(up) * .46;
          land.paint(pick([0xb27d37, 0x884e24, 0xd3ae59, 0x766a2b]), 5);
          land.quad(a - v, a - u, a + v + up * .006, a + u, normal: up);
        }
      }
    }
    if (board || bridge) {
      land.paint(0x886044, 3);
      for (final side in [-1.0, 1.0]) {
        Vector3? prev;
        for (int j = 0; j <= 20; j++) {
          final q = Trail(begin + reach * j / 20), base = q.at(side * .87, q.y);
          land.pole(base - up * 1.85, base + up * .98, .083, .068, count: 8);
          if (prev != null) {
            for (final h in [-.13, .44, .86]) {
              land.pole(prev + up * h, base + up * h, .052, .052);
            }
          }
          prev = base;
        }
      }
    }
  }

  // Weather-rounded blocks with broad faces and broken silhouettes.
  void rock(Vector3 p, double w, double h, double depth, {bool flat = false}) {
    final sides = w > .75 ? 14 : 9, rows = w > .75 ? 8 : 5;
    final skew = (r() - .5) * .38, angle = r(tau);
    land.paint(
      pick([0x68695d, 0x64675f, 0x5f6054, 0x767367]),
      flat ? 2 : 1,
      .8 + r(.33),
    );
    double curve(double x) =>
        x.sign * pow(x.abs(), flat ? .43 : .68).toDouble();
    for (int j = 0; j <= rows; j++) {
      final f = j / rows,
          a = (f - .5) * pi,
          y = curve(sin(a)),
          width = curve(cos(a));
      for (int i = 0; i <= sides; i++) {
        final b = tau * i / sides;
        final size =
            1 +
            .087 * sin(3 * b + angle + 2 * y) +
            .05 * sin(5 * b + angle - y * 3);
        final x = curve(cos(b)) * width * size,
            z = curve(sin(b)) * width * size;
        final pt =
            p +
            Vector3(
              (x + skew * y) * w,
              (y + (flat ? 0 : .107) * x + .046 * z) * h,
              z * depth,
            );
        final n = Vector3(
          x * x.abs() / w,
          y * y.abs() / h,
          z * z.abs() / depth,
        ).normalized();
        final k = land.point(pt, n, pt.x, pt.z, .43 + .57 * smooth(.1, .68, f));
        if (i * j != 0) land.face(k - sides - 2, k - 1, k, k - sides - 1);
      }
    }
  }

  void banks() {
    for (int i = 0; i < 142; i++) {
      final p = Trail(begin + r(reach));
      final riverside = i % 3 != 0;
      final d = riverside
          ? p.creek + sign() * (p.radius - 1.46 + r(2.15))
          : -p.creek.sign * (1.43 + r(6.9));
      final w = min(
        (d.abs() - 1.06) * .74,
        .15 + pow(r(), 2) * (riverside ? 1.3 : 2.25),
      ).toDouble();
      if (w < .12) continue;
      final h = w * (.54 + r(.67)), base = p.ground(d);
      rock(p.at(d, base + .12 * h), w, h, w * (.65 + r(.54)));
    }
    final kind = Trail(begin + 1).kind;
    if (kind == Habitat.steps) {
      final q = Trail(begin + 4.8);
      rock(q.at(-3.63, q.y + 1.08), 1.64, 2.26, 2.28);
    }
    if (kind == Habitat.slot || kind == Habitat.cave || kind == Habitat.arch) {
      for (int j = 0; j < 12; j++) {
        final p = Trail(begin + 1 + j * 2.05);
        for (final side in [-1.0, 1.0]) {
          final w = 2.1 + r(1.4);
          rock(p.at(side * (w + 1.98), p.y + 1), w, 3.8 + r(5), 2.45);
        }
        if ((kind == Habitat.cave && j > 1 && j < 10) ||
            (kind == Habitat.arch && j == 6)) {
          rock(p.at(0, p.y + 6.4), 6, 2.26, 2.8);
        }
      }
    }
  }
}

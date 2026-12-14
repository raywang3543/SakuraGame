part of 'geometry.dart';

extension Forest on ReachBuilder {
  void spray(
    Vector3 a,
    Vector3 delta,
    double width,
    int species,
    double light,
  ) {
    final angle = r(tau);
    final across =
        Vector3(
          cos(angle),
          .28 * sign(),
          sin(angle),
        ).cross(delta.normalized()).normalized() *
        width;
    leaf.paint(
      pick(
        species == 2
            ? [0x608234, 0x79933a, 0x436923]
            : [0x759342, 0x527936, 0x447032, 0x628235, 0x3b642e],
      ),
      species,
      light,
    );
    leaf.quad(
      a - across,
      a + across,
      a + delta + across,
      a + delta - across,
      base: .59,
      normal: up,
    );
  }

  void tree(Vector3 root, double h, double radius) {
    final lean = Vector3(r(2) - 1, h, r(2) - 1);
    var last = root;
    final bark = pick([0x594936, 0x61533f, 0x534f40, 0x706351]);
    land.paint(bark, 3);
    for (int i = 0; i < 5; i++) {
      final next =
          root + lean * ((i + 1) / 5) + Vector3(r(.52) - .26, 0, r(.52) - .26);
      land.pole(
        last,
        next,
        radius * (1.18 - i * .21),
        radius * (.98 - i * .21),
        count: 9,
      );
      last = next;
      if (i == 0) {
        for (int k = 0; k < 6; k++) {
          final a = tau * k / 6;
          final tip = root + Vector3(cos(a), 0, sin(a)) * (.75 + r(.56));
          final bank = Trail(-tip.z);
          tip.y = bank.ground(tip.x - center(bank.s)) - .16;
          land.pole(root + up * (radius * 2.6), tip, radius * .53, .055);
        }
        continue;
      }
      for (int j = 0; j < 3; j++) {
        final a = i * 1.9 + j * tau / 3 + r(.45);
        final v = Vector3(cos(a), .28 + r(.6), sin(a));
        final mid = next + v * (h * .145),
            end = mid + v * (h * .096) + up * .48;
        land.pole(next, mid, radius * .36, .061);
        land.pole(mid, end, .061, .021);
        for (int k = 0; k < 8; k++) {
          final b = k * 2.4 + r(.5);
          final direction = Vector3(cos(b), r(1.22) - .28, sin(b));
          spray(
            k < 3 ? mid : end,
            direction * (1.26 + r(1.34)),
            .88 + r(.53),
            0,
            .55 + i * .147 + r(.29),
          );
        }
      }
    }
  }

  void bamboo(Vector3 root) {
    final step = Vector3(r(.17) - .085, .46 + r(.18), r(.17) - .085);
    final width = .043 + r(.047);
    final green = pick([0x57733e, 0x556730, 0x677840, 0x6c8049]);
    for (int i = 0; i < 17; i++) {
      final p = root + step * i.toDouble(), w = width * (1 - .033 * i);
      land.paint(green, 4);
      land.pole(p, p + step, w, w * .97);
      land.paint(0x9da071, 4);
      land.pole(p, p + step * .044, w * 1.18, w * 1.08);
      if (i < 4 || r() < .48) continue;
      final a = i * 2.4 + r();
      final end = p + Vector3(cos(a), .52, sin(a)) * (.49 + r(.61));
      land.pole(p, end, .017, .007);
      for (int j = -1; j <= 1; j++) {
        spray(end, Vector3(cos(a + j), r(.7) - .52, sin(a + j)), .46, 1, 1.12);
      }
    }
  }

  void woodland() {
    final kind = Trail(begin + .4).kind;
    for (int i = 0; i < 62; i++) {
      final p = Trail(begin + r(reach));
      final d = sign() * (2.78 + r(16.8));
      if ((p.creek - d).abs() < p.radius + .57 ||
          p.gorge > .25 && d.abs() < 5 ||
          p.vista > .2 && d * p.creek > 0) {
        continue;
      }
      final root = p.at(d, p.ground(d) - .24);
      tree(root, 7 + r(8), .18 + r(.32));
    }
    for (int i = 0; i < (kind == Habitat.bamboo ? 116 : 15); i++) {
      final p = Trail(begin + r(reach));
      final d = sign() * (2.38 + r(kind == Habitat.bamboo ? 6.4 : 10));
      if ((p.creek - d).abs() < p.radius + .33) continue;
      bamboo(p.at(d, p.ground(d) - .18));
    }
    for (int i = 0; i < 490; i++) {
      final p = Trail(begin + r(reach));
      final d = sign() * (1.01 + pow(r(), 2) * 10);
      if ((d - p.creek).abs() < p.radius + .08 ||
          p.gorge > .3 && d.abs() < 1.7) {
        continue;
      }
      final a = p.at(d, p.ground(d) - .03);
      final waterside = d * p.creek > 0 && d.abs() < p.creek.abs();
      if (waterside && i % 3 != 0) continue;
      final fern = waterside || i % 3 != 0;
      final scale = min(
        (d.abs() - .8) * .71,
        (.24 + r(.65)) * (waterside ? .49 : (fern ? .88 : 1.34)),
      );
      final base = a + up * (fern ? 0 : scale * .42);
      if (!fern) {
        land.paint(0x645934, 3);
        land.pole(a, base, .019, .008, count: 4);
      }
      for (int j = 0; j < 6; j++) {
        final b = j * 2.4 + r(.65);
        final dir = Vector3(cos(b), .31 + r(.88), sin(b)) * scale;
        spray(
          base,
          dir,
          scale * (fern ? .19 : .41),
          fern ? 2 : 0,
          .83 + r(.66),
        );
      }
    }
    if (kind == Habitat.fallen) {
      final p = Trail(begin + 13);
      land.paint(0x65553e, 3);
      final a = p.at(-5, p.y + 5), b = p.at(7, p.water + .2);
      land.pole(a, b, .46, .28, count: 12);
      for (int j = 0; j < 13; j++) {
        final q = a + (b - a) * r();
        land.pole(q, q + Vector3(.61, r(2), sign()), .098, .024);
      }
    }
    if (kind == Habitat.roots) {
      for (int j = 0; j < 13; j++) {
        final p = Trail(begin + 2 * j), side = sign();
        land.paint(0x544232, 3);
        final a = p.at(side * 2.7, p.ground(side * 2.7) + .35),
            b = p.at(side * 1.28, p.y + .19);
        land.pole(a, b, .26, .098);
        land.pole(b, p.at(side * .63, p.y - .08), .098, .04);
      }
    }
  }
}

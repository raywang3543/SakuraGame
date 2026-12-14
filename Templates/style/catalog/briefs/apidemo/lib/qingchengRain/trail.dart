import 'dart:math';

import 'package:vector_math/vector_math.dart' show Vector3, Vector4;

const reach = 26.0;
const start = 1.65;
const tau = 2 * pi;

// Each reach has a fixed rise. The river spends most of that rise at
// rock sills, while the path spreads it over a flight of short steps.
enum Habitat {
  steps,
  bamboo,
  shelf,
  pool,
  ford,
  forest,
  arch,
  slot,
  cave,
  crossing,
  falls,
  roots,
  vista,
  shoal,
  fallen,
}

const itinerary = [
  (Habitat.steps, 3.6),
  (Habitat.bamboo, 4.85),
  (Habitat.shelf, .45),
  (Habitat.pool, .22),
  (Habitat.ford, .16),
  (Habitat.forest, 2.5),
  (Habitat.arch, 4.05),
  (Habitat.slot, 8.9),
  (Habitat.cave, .2),
  (Habitat.crossing, .23),
  (Habitat.falls, 6.65),
  (Habitat.roots, 4.15),
  (Habitat.vista, .21),
  (Habitat.shoal, 2.16),
  (Habitat.fallen, .23),
];
final levels = <double>[
  0,
  ...List.generate(
    itinerary.length,
    (i) => itinerary.take(i + 1).fold<double>(0, (h, entry) => h + entry.$2),
  ),
];

double mix(double a, double b, double f) => a + (b - a) * f;
double smooth(double a, double b, double x) {
  final f = ((x - a) / (b - a)).clamp(0.0, 1.0);
  return f * f * (3 - 2 * f);
}

double center(double s) =>
    2.8 * (cos(s * .148) - 1) + 1.35 * sin(s * .233) + 3.1 * sin(s * .064);
double heading(double s) => atan2(center(s + 4) - center(s), 4);
double incline(double s) => atan2(Trail(s + 4).y - Trail(s).y, 4) - .138;

class Trail {
  Trail(this.s) {
    final i = (s / reach).floor();
    final k = i % itinerary.length;
    final (type, rise) = itinerary[k];
    kind = type;
    t = s / reach - i;
    final base = levels[k] + levels.last * ((i - k) ~/ itinerary.length);
    final ramp = smooth(0, 1, t);
    final envelope = smooth(0, .21, t) * smooth(1, .79, t);
    double zone(Habitat h) => type == h ? envelope : 0;
    final ford = zone(Habitat.ford);
    final side = k > 4 && k <= 9 ? -1.0 : 1.0;
    final across = type == Habitat.crossing || type == Habitat.ford;
    final distance =
        4.36 +
        .38 * sin(.57 * s) +
        .32 * sin(.21 * s) +
        zone(Habitat.pool) * 1.8 +
        zone(Habitat.bamboo) * 3 +
        zone(Habitat.forest) * 4 -
        zone(Habitat.falls) * .53;
    creek = distance * side * (across ? 1 - 2 * smooth(.1, .9, t) : 1);
    radius =
        2.62 +
        .24 * sin(.34 * s) +
        2.02 * zone(Habitat.pool) +
        .68 * zone(Habitat.shoal) -
        .96 * zone(Habitat.cave);
    half = mix(.9 + .057 * sin(.7 * s) - .18 * zone(Habitat.slot), .49, ford);
    final f = type == Habitat.falls;
    final spill = f
        ? (smooth(.25, .28, t) + smooth(.53, .56, t) + smooth(.8, .83, t)) / 3
        : .33 * smooth(.31, .336, t) +
              .36 * smooth(.60, .634, t) +
              .31 * smooth(.84, .867, t);
    final w = rise > .65 ? mix(ramp, spill, f ? .77 : .69) : ramp;
    water = base + rise * w - .91;
    y = mix(base + rise * ramp, water + .14, ford) - .31 * zone(Habitat.shoal);
    gorge = zone(Habitat.slot) + zone(Habitat.arch) + zone(Habitat.cave);
    vista = zone(Habitat.vista);
  }
  final double s;
  late final Habitat kind;
  late final double y, t, creek, water, radius, half, gorge, vista;
  Vector3 at(double d, double height) => Vector3(center(s) + d, height, -s);
  double ground(double d) {
    final a = d.abs(), edge = (d - creek).abs() - radius;
    final hill = max(0.0, a - 1.06);
    // Do not turn the inside shoulder into a wall when the stream
    // swings away from the footpath. Only the outer bank climbs.
    final streamSide = smooth(-.8, .8, d * creek);
    final far = mix(hill, max(0.0, a - creek.abs() - radius), streamSide);
    final shoulder =
        smooth(0, 1, d * creek) *
        (1 - smooth(creek.abs() - radius, creek.abs(), a));
    final noise =
        .34 * sin(d * 1.52 + s * .85) +
        .58 * cos(d * .83 - s * .46) +
        .24 * sin(d * 3.84 + s * 1.77);
    final h =
        y -
        .19 +
        smooth(.88, 2.6, a) * (noise + .23) * (1 - .62 * shoulder) +
        far * (.72 + .35 * sin(s * .18 + d * .16) + .7 * gorge) -
        vista * far * 1.55;
    final bank = mix(water - .58 + .16 * noise, h, smooth(-.42, 1.22, edge));
    return mix(min(bank, y - .18), bank, smooth(.87, 1.32, a));
  }
}

enum Weather {
  after('雨后', 1, 1, 1, 0),
  clear('晴天', 1.52, .48, .075, 0),
  fog('山雾', .37, 2.18, .92, 0),
  rain('细雨', .32, 1.48, 1, 1);

  const Weather(this.label, this.sun, this.haze, this.wet, this.rainfall);
  final String label;
  final double sun, haze, wet, rainfall;
  Vector4 get parameters => Vector4(sun, haze, wet, rainfall);
}

class Walk {
  double station = start,
      lateral = 0,
      yaw = heading(start) + .036,
      pitch = incline(start) - .066;
  double height = Trail(start).y, time = 0, stride = 0;
  bool auto = false, hold = false;
  Weather weather = Weather.after;
  Vector4 climate = Weather.after.parameters;
  Vector4 _from = Weather.after.parameters;
  double _fade = 4.5;
  void select(Weather next) {
    if (next == weather) return;
    weather = next;
    _from = climate;
    _fade = 0;
  }

  void turn(double dx, double dy) {
    yaw += dx;
    pitch = (pitch + dy).clamp(-1.36, 1.36);
  }

  void tick(
    double dt, {
    double forward = 0,
    double sideways = 0,
    bool run = false,
  }) {
    time += dt;
    if (_fade < 4.5) {
      _fade += dt;
      final f = smooth(0, 4.5, _fade);
      climate = _from * (1 - f) + weather.parameters * f;
    }
    final before = station, offset = lateral;
    final blend = 1 - exp(-dt * 2.2);
    if (auto || hold) {
      station += dt * 1.56;
      lateral *= 1 - blend;
      final p = Trail(station);
      final look = auto
          ? switch (p.kind) {
                  Habitat.pool || Habitat.falls || Habitat.vista => .66,
                  Habitat.steps || Habitat.shoal || Habitat.fallen => .24,
                  _ => .0,
                } *
                sin(p.t * pi) *
                sin(p.t * pi)
          : 0.0;
      final delta = heading(station) + look * p.creek.sign - yaw;
      turn(
        (atan2(sin(delta), cos(delta)) * blend).clamp(-dt * 1.18, dt * 1.18),
        (incline(station) - .24 * look - pitch) * blend,
      );
    } else {
      final angle = yaw - heading(station);
      final speed =
          (run ? 2.95 : 1.56) *
          dt /
          max(1.0, sqrt(forward * forward + sideways * sideways));
      station = max(
        -reach,
        station + speed * (forward * cos(angle) - sideways * sin(angle)),
      );
      lateral += speed * (forward * sin(angle) + sideways * cos(angle));
    }
    final p = Trail(station);
    final limit = p.half - .23;
    lateral = lateral.clamp(-limit, limit);
    stride += sqrt(pow(station - before, 2) + pow(lateral - offset, 2));
    height = mix(height, p.y, 1 - exp(-dt * 9));
  }

  Vector3 get eye =>
      Trail(station).at(lateral, height + 1.66 + .013 * sin(stride * 9));
  Vector3 get sight =>
      Vector3(sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch));
}

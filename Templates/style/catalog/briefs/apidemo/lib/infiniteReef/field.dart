import 'dart:math';

// The camera looks along +Z. The entire frustum ends on a 32 x 16 patch,
// even at the lowest point of the displaced sand (y >= -.47).
const eyeHeight = 3.25, pitch = .65;
double verticalFov(double aspect) => 2 * atan(min(.42, .96 / aspect));

double channel(double z) => 1.25 * sin(z * .24) + .64 * sin(z * .43);

class Drift {
  double x = channel(4), z = 0;
  bool cruising = true;

  void advance(double dt, double right, double forward) {
    if (right != 0 || forward != 0) {
      cruising = false;
      final step = dt * 3.2 / sqrt(right * right + forward * forward);
      x += right * step;
      z += forward * step;
    } else if (cruising) {
      // Keep the current lane when restarting after manual exploration.
      final next = z + dt * .88;
      x += channel(next + 4) - channel(z + 4);
      z = next;
    }
  }
}

enum Prop {
  boulder,
  coralBranch,
  coralTable,
  braincoral,
  seaFan,
  tubesponge,
  kelp,
  weed,
  starfish,
  amphora;

  String get file => switch (this) {
    coralBranch => 'coral_branch',
    coralTable => 'coral_table',
    seaFan => 'sea_fan',
    _ => name,
  };
}

typedef Placement = ({Prop prop, double x, double z, double size, double yaw});

// The seed depends only on the world cell. Re-entering a cell recomputes
// exactly the same cluster, without storing an ever-growing world map.
const cell = 2.35;
List<Placement> cluster(int i, int j) {
  final rng = Random((i * 73856093) ^ (j * 19349663) ^ 0x81c0);
  double next() => rng.nextDouble();
  final x = (i + .27 + .46 * next()) * cell;
  final z = (j + .27 + .46 * next()) * cell;
  final items = <Placement>[];
  void add(Prop prop, double dx, double dz, double size) {
    final yaw = next() * 2 * pi;
    // Keep satellites inside their own cell. Neighbouring clusters must not
    // change when one side of the visible window is discarded.
    if (items.isNotEmpty) {
      final pad = .36 * size;
      if ((x + dx - (i + .5) * cell).abs() + pad > cell / 2 ||
          (z + dz - (j + .5) * cell).abs() + pad > cell / 2) {
        return;
      }
      for (final other in items) {
        if (other.prop != prop) continue;
        final dx1 = x + dx - other.x, dz1 = z + dz - other.z;
        final minSpacing = .49 * (size + other.size);
        if (dx1 * dx1 + dz1 * dz1 < minSpacing * minSpacing) return;
      }
    }
    items.add((prop: prop, x: x + dx, z: z + dz, size: size, yaw: yaw));
  }

  // Narrow winding sand channels separate groups of larger reef formations.
  final bank = ((x - channel(z) + 5.5) % 11 - 5.5).abs();
  if (bank < .94 || next() < .10) {
    if (next() < .67) add(Prop.starfish, 0, 0, .29 + .28 * next());
    return items;
  }
  final size = .88 + .70 * next();
  const crowns = [
    Prop.coralBranch,
    Prop.coralTable,
    Prop.seaFan,
    Prop.tubesponge,
    Prop.coralBranch,
    Prop.kelp,
    Prop.amphora,
  ];
  const edges = [
    Prop.weed,
    Prop.braincoral,
    Prop.tubesponge,
    Prop.coralTable,
    Prop.weed,
  ];
  final crown = crowns[rng.nextInt(crowns.length)];
  if (crown == Prop.amphora) {
    add(crown, 0, 0, size * .74);
  } else {
    add(Prop.boulder, -.22 * size, -.06 * size, size * .63);
    add(crown, .21 * size, .10 * size, size * (crown == Prop.kelp ? .56 : .94));
  }
  for (int k = 0; k < 4; k++) {
    final angle = k * pi / 2 + next();
    final radius = (.49 + next() * .19) * size;
    add(
      edges[rng.nextInt(edges.length)],
      cos(angle) * radius,
      sin(angle) * radius,
      (.30 + next() * .29) * size,
    );
  }
  return items;
}

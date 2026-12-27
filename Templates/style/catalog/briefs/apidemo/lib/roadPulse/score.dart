import 'dart:math' as math;
import 'dart:typed_data';

const folder = 'lib/roadPulse/audio';
const bpm = 128,
    beat = 60 / bpm,
    bar = 4 * beat,
    barsPerScene = 8,
    loop = bar * barsPerScene;
const clips = ['sunset', 'tunnel', 'sky', 'rush', 'wind', 'jet'];
const names = ['落日公路', '霓虹隧道', '云端飞跃', '极速直道'];
const spaces = ['开阔声场 · 轻风', '低通滤波 · 隧道回声', '长混响 · 高空风声', '宽频推进 · 涡轮增压'];
const cutoff = [19000.0, 1550.0, 13500.0, 20000.0];
const reverb = [.045, .31, .42, .075];
const wind = [.23, .13, .52, .66];

double ease(double t) => t * t * (3 - 2 * t);

// At most one active crossfade and one editable request for the next bar.
class Score {
  int from = 0, to = 0, requested = 0;
  bool automatic = true;
  double since = -bar, next = loop, time = 0;
  Uint8List? spectrum;
  final bands = Float64List(32);
  double mix = 1, bass = 0, treble = 0, travel = 0;
  // A future automatic cue must not select its button ahead of the music.
  bool get waiting => requested != to;
  int get destination => waiting ? requested : (to + 1) % names.length;
  int get currentBar => !automatic || waiting
      ? 1
      : (barsPerScene + 1 - ((next - time) / bar).ceil()).clamp(
          1,
          barsPerScene,
        );
  bool get fading => mix < 1;
  double value(List<double> items) => items[from] * (1 - mix) + items[to] * mix;
  double gain(int i) => i == to
      ? math.sin(mix * math.pi / 2)
      : i == from
      ? math.cos(mix * math.pi / 2)
      : 0;
  void begin(int i) {
    from = to = requested = i;
    next = automatic ? loop : double.infinity;
    time = travel = 0;
    since = -bar;
    advance(0);
  }

  void setAutomatic(bool enabled) {
    if (automatic == enabled) return;
    automatic = enabled;
    // Preserve a manual cue already promised for the next downbeat.
    if (!waiting) {
      next = enabled ? (time / bar).ceil() * bar + loop : double.infinity;
    }
  }

  void select(int i) {
    automatic = false;
    requested = i;
    next = i == to ? double.infinity : ((time + .045) / bar).ceil() * bar;
  }

  void advance(double t) {
    final dt = t - time;
    time = t;
    // Advance from the scheduled downbeat, never from a late render frame.
    while (t >= next) {
      final route = destination;
      from = to;
      to = requested = route;
      since = next;
      next = automatic ? since + loop : double.infinity;
    }
    mix = ease(((t - since) / bar).clamp(0.0, 1.0));
    travel += dt * value(const [1.0, 1.27, .78, 2.05]);
    final data = spectrum;
    if (data == null) return;
    final sample = (time % loop) * 48;
    final row = sample.floor();
    double read(int i, int k) {
      final a = data[(i * 720 + row) * 32 + k];
      final b = data[(i * 720 + (row + 1) % 720) * 32 + k];
      return (a + (b - a) * (sample - row)) / 255;
    }

    bass = treble = 0;
    for (int k = 0; k < 32; k++) {
      final v = read(from, k) * (1 - mix) + read(to, k) * mix;
      bands[k] = v;
      if (k < 6) bass += v / 6;
      if (k >= 22) treble += v / 10;
    }
  }
}

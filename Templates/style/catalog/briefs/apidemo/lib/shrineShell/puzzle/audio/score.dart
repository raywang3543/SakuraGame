import 'dart:math';
import 'dart:typed_data';

/// Five phase-aligned stems. Generate the same 76 BPM phrases once in Dart
/// and crossfade their gains without restarting the measure.
const rate = 22050;
const _roots = [50, 45, 47, 42, 43, 50, 40, 45];
const _chords = [
  [62, 69, 74, 78],
  [61, 64, 69, 76],
  [59, 66, 71, 74],
  [57, 61, 66, 69],
  [55, 59, 62, 69],
  [62, 66, 69, 76],
  [59, 64, 69, 76],
  [57, 64, 69, 74],
];
const _melody = [
  [78, 81, 83, 81],
  [78, 76, 74, 0],
  [76, 78, 74, 71],
  [69, 73, 74, 0],
  [71, 74, 76, 81],
  [78, 81, 86, 83],
  [81, 78, 76, 74],
  [73, 76, 69, 0],
];
const labels = ['风与琴', '木弦', '和声', '笛声', '合奏'];
int stageFor(int n) => n >= 9
    ? 4
    : n >= 7
    ? 3
    : n >= 4
    ? 2
    : n >= 2
    ? 1
    : 0;

class Score {
  final _random = Random(8052);
  static const beat = 30 / 76;
  static final samples = (rate * beat * 64).round();
  double _hz(int m) => 440 * pow(2, (m - 69) / 12).toDouble();

  // Recurrent sinusoid with an exponential envelope and a short fade-in.
  void _tone(
    Float32List data,
    double start,
    double freq,
    double level,
    double duration, {
    double attack = .006,
    double end = 0,
  }) {
    final offset = (start * rate).round(), length = (duration * rate).round();
    final gain = exp(-8 / length), rise = rate * attack;
    final step = 2 * pi / rate * freq;
    double phase = 0;
    for (int j = 0; j < length; j++) {
      final a = j < rise ? j / rise : 1.0;
      data[(j + offset) % data.length] += sin(phase) * a * level;
      phase += end == 0
          ? step
          : step * (1 + (end / freq - 1) * min(1.0, j / (length * .68)));
      if (j >= rise) level *= gain;
    }
  }

  void _pluck(Float32List d, double t, int m, double a, double len) {
    const levels = [1.0, .38, .17, .07, .038];
    for (int i = 0; i < 5; i++) {
      _tone(
        d,
        t,
        _hz(m) * (i + 1 + .0008 * i * i),
        a * levels[i],
        len / (1 + .41 * i),
      );
    }
  }

  Float32List stem(int track) {
    final d = Float32List(samples);
    if (track == 0) {
      double wind = 0;
      for (int i = 0; i < d.length; i++) {
        wind = .88 * wind + (_random.nextDouble() - .5) * .008;
        d[i] = wind * (.73 + .23 * sin(i * 6 * pi / d.length));
      }
    }
    for (int bar = 0; bar < 8; bar++) {
      final p = _chords[bar], root = _roots[bar];
      for (int k = 0; k < 8; k++) {
        final t = (bar * 8 + k) * beat;
        switch (track) {
          case 0:
            if (k == 0 || k == 3 || k == 6) {
              _pluck(
                d,
                t,
                p[k == 0
                    ? 1
                    : k == 3
                    ? 3
                    : 2],
                .103,
                3.5,
              );
            }
          case 1:
            if (k == 0 || k == 4) {
              _pluck(d, t, root + (k == 0 ? 0 : 7), .129, 3.25);
            }
            if (k.isOdd) _pluck(d, t, p[k ~/ 2], .064, 1.55);
          case 2:
            if (k == 0) {
              for (final m in [root, p[0], p[2]]) {
                for (final detune in [.997, 1.003]) {
                  _tone(d, t, _hz(m) * detune, .027, 5.3, attack: 1.05);
                }
              }
            }
          case 3:
            final m = _melody[bar][k ~/ 2];
            if (k.isEven && m > 0) {
              _tone(d, t, _hz(m), .076, 1.68, attack: .122);
              _tone(d, t, _hz(m) * 2.001, .009, 1.25, attack: .13);
            }
          case 4:
            if (k == 1 || k == 5) {
              _pluck(d, t, p[k == 1 ? 2 : 3] + 12, .054, 2.9);
            }
        }
      }
    }
    return d;
  }

  Float32List effect(int index) {
    final d = Float32List(index == 0 ? rate ~/ 7 : rate * 3);
    if (index == 0) {
      _tone(d, 0, 390, .079, .11, attack: .002, end: 260);
    } else {
      for (int i = 0; i < 750; i++) {
        d[i] = (_random.nextDouble() - .5) * .45 * exp(-i / 115);
      }
      _tone(d, 0, 790, .22, .045, attack: .001, end: 335);
      _tone(d, .009, 260, .31, .099, attack: .002, end: 127);
      final notes = index == 9
          ? [62, 66, 69, 74, 78, 81, 86]
          : [
              const [0, 74, 76, 78, 81, 83, 86, 88, 90][index],
            ];
      for (int i = 0; i < notes.length; i++) {
        _pluck(d, .028 + i * .115, notes[i], .126, 2.24);
      }
    }
    return d;
  }
}

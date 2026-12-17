// Offline material bake. Run from apidemo with libwebp's CLI tools on PATH.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const _width = 1672, _height = 941;
const _assets = 'lib/lighting2D/assets';

double _ramp(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

// A separable tent kernel keeps mortar lines continuous without amplifying
// every brushstroke or compression artifact into a reflective facet.
Float32List _smooth(Float32List input, int radius) {
  for (final step in [1, _width]) {
    final output = Float32List(input.length);
    for (var i = 0; i < input.length; i++) {
      final pos = step == 1 ? i % _width : i ~/ _width;
      final size = step == 1 ? _width : _height;
      var sum = 0.0;
      for (var j = -radius; j <= radius; j++) {
        final offset = (pos + j).clamp(0, size - 1) - pos;
        sum += input[i + offset * step] * (radius + 1 - j.abs());
      }
      output[i] = sum / ((radius + 1) * (radius + 1));
    }
    input = output;
  }
  return input;
}

Future<void> main() async {
  final decode = await Process.run('dwebp', [
    '$_assets/court.webp',
    '-ppm',
    '-o',
    '-',
  ], stdoutEncoding: null);
  if (decode.exitCode != 0) throw StateError(decode.stderr.toString());
  final pixels = decode.stdout as Uint8List;
  final header = ascii.encode('P6\n$_width $_height\n255\n');
  const count = _width * _height;
  if (pixels.length != header.length + count * 3 ||
      ascii.decode(pixels.sublist(0, header.length)) != ascii.decode(header)) {
    throw FormatException('Expected $_width x $_height RGB source');
  }

  final height = Float32List(count);
  final gloss = Float32List(count);
  for (var i = 0; i < count; i++) {
    final k = header.length + 3 * i;
    final r = pixels[k].toDouble(),
        g = pixels[k + 1].toDouble(),
        b = pixels[k + 2].toDouble();
    final x = i % _width - 836, y = (i ~/ _width - 476) / .89;
    final radius = math.sqrt(x * x + y * y);
    final stone = _ramp((622 - radius) / 95);
    final dial = _ramp((303 - radius) / 27);
    // Warm inlays occupy a narrow range of hues within the sundial.
    // Keep moss, grout, leaves and the old painted shadows matte.
    final metal = _ramp((g - b - 25) / 24) * _ramp((r - g - 7) / 19) * dial;
    final luma = .3 * r + .6 * g + .1 * b;
    final paving = _ramp((luma - 67) / 77);
    final water = _ramp((b - r) / 62) * (1 - stone);
    height[i] = (1.0 + 2.2 * stone) * paving + .005 * luma + 2.4 * metal;
    gloss[i] = 5 + stone * 16 * paving + 232 * metal + water * 162;
  }
  final fine = _smooth(height, 1), broad = _smooth(height, 4);
  final mask = _smooth(gloss, 1);
  double slope(int a, int b) =>
      .32 * (fine[a] - fine[b]) + .62 * (broad[a] - broad[b]);
  int encode(double v) => (128 + 4 * (v * 31.75).round()).clamp(0, 255);
  for (var i = 0; i < count; i++) {
    final dx = i % _width == 0 || i % _width == _width - 1
        ? 0.0
        : slope(i - 1, i + 1);
    final dy = i < _width || i >= count - _width
        ? 0.0
        : slope(i - _width, i + _width);
    final len = math.sqrt(1 + dx * dx + dy * dy);
    final k = header.length + 3 * i;
    pixels[k] = encode(dx / len);
    pixels[k + 1] = encode(dy / len);
    pixels[k + 2] = (8 * (mask[i] / 8).round()).clamp(0, 255);
  }

  final encoder = await Process.start('cwebp', [
    '-quiet',
    '-lossless',
    '-m',
    '6',
    '-o',
    '$_assets/court_normal.webp',
    '--',
    '-',
  ]);
  encoder.stderr.listen(stderr.add);
  encoder.stdin.add(pixels);
  await encoder.stdin.close();
  if (await encoder.exitCode != 0) throw StateError('cwebp failed');
}

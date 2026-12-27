import 'dart:js_interop';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'score.dart';

typedef Point3 = (double, double, double);

// Listener at the driver's head, facing -Z. Distances in metres, +Y up.
class HeadphoneStage {
  HeadphoneStage(this.ctx, this.output);

  final web.AudioContext ctx;
  final web.AudioNode output;
  final _paths = <web.AudioBufferSourceNode>[];

  web.PannerNode _emitter(Point3 p) {
    final node = ctx.createPanner()
      ..panningModel = 'HRTF'
      ..distanceModel = 'inverse'
      ..refDistance = 1
      ..rolloffFactor = .36
      ..channelCountMode = 'explicit'
      ..channelCount = 1;
    node.positionX.value = p.$1;
    node.positionY.value = p.$2;
    node.positionZ.value = p.$3;
    node.connect(output);
    return node;
  }

  web.GainNode _gain(web.AudioNode input, double level) {
    final node = ctx.createGain()..gain.value = level;
    input.connect(node);
    return node;
  }

  // Two distinct first arrivals, followed by a moving return in time with the
  // score. Keep the direct bass and kick stable at the driver's seat.
  web.AudioParam scene(
    int i,
    web.AudioNode music,
    web.AudioNode air,
    double initial,
  ) {
    const rooms = [
      (
        wall: (1.6, .30, -1.1),
        left: .016,
        right: .023,
        send: .37,
        echo: .17,
        air: .90,
      ),
      (
        wall: (1.1, .15, .53),
        left: .029,
        right: .051,
        send: .52,
        echo: .34,
        air: .66,
      ),
      (
        wall: (1.8, 2.2, .72),
        left: .065,
        right: .089,
        send: .53,
        echo: .26,
        air: 1.75,
      ),
      (
        wall: (1.0, -.25, -.45),
        left: .009,
        right: .014,
        send: .31,
        echo: .16,
        air: 2.10,
      ),
    ];
    final room = rooms[i];
    _gain(music, const [.88, .86, .88, .91][i]).connect(output);
    final high = ctx.createBiquadFilter()..type = 'highpass';
    high.frequency.value = const [330, 190, 450, 300][i];
    music.connect(high);
    final split = ctx.createChannelSplitter(2);
    _gain(high, room.send).connect(split);
    final (x, y, z) = room.wall;
    for (var side = 0; side < 2; side++) {
      final delay = ctx.createDelay()
        ..delayTime.value = side == 0 ? room.left : room.right;
      split.connect(delay, side);
      delay.connect(_emitter((side == 0 ? -x : x, y, z)));
    }

    final moving = _emitter((0, 0, 0));
    final windLevel = _gain(air, initial);
    _gain(windLevel, room.air).connect(moving);
    final echo = ctx.createDelay()
      ..delayTime.value = beat * const [.50, .25, .75, .125][i];
    _gain(high, room.echo).connect(echo);
    echo.connect(moving);
    _path(i, moving);
    return windLevel.gain;
  }

  // Three looping control signals drive XYZ on the audio clock. They never
  // enter the speaker bus, and pause/seek together with the score.
  void _path(int scene, web.PannerNode target) {
    const n = 8192;
    final coords = List.generate(3, (_) => Float32List(n));
    for (var k = 0; k < n; k++) {
      final a = 2 * math.pi * k / n;
      final s = math.sin(a), c = math.cos(a);
      final Point3 p = switch (scene) {
        0 => (2.8 * s, .35 + .32 * c, -1.6 * c),
        1 => (1.25 * c, .35 + .5 * s * s, .9 * math.sin(2 * a) - .35),
        2 => (-2.1 * c, 1.7 + 1.25 * s, 1.8 * s),
        _ => (.95 * s, -.2 + .26 * s, -5.2 * c),
      };
      coords[0][k] = p.$1;
      coords[1][k] = p.$2;
      coords[2][k] = p.$3;
    }
    final curve = ctx.createBuffer(3, n, n);
    final driver = ctx.createBufferSource()
      ..buffer = curve
      ..loop = true;
    driver.playbackRate.value = 1 / (bar * const [4, 2, 4, 1][scene]);
    final channels = ctx.createChannelSplitter(3);
    driver.connect(channels);
    final params = [target.positionX, target.positionY, target.positionZ];
    for (int axis = 0; axis < 3; axis++) {
      curve.copyToChannel(coords[axis].toJS, axis);
      channels.connect(params[axis], axis);
    }
    _paths.add(driver);
  }

  void start(double at) {
    for (final driver in _paths) {
      driver.start(at);
    }
  }

  web.AudioBufferSourceNode pass(int i, web.AudioBuffer clip, double at) {
    const routes = [
      ((-4.0, .3, -4.0), (-1.1, .2, .1), (3.0, .5, 5.0)),
      ((3.0, .2, -5.0), (.8, .1, .1), (-1.5, .6, 3.0)),
      ((-3.0, -.7, -4.0), (-.4, 1.6, -.3), (2.0, 4.0, 3.0)),
      ((1.8, -.1, 6.0), (.85, .0, .0), (-1.5, .1, -7.0)),
    ];
    final (start, near, end) = routes[i];
    final rate = const [1.2, .88, .96, 1.34][i];
    final source = ctx.createBufferSource()
      ..buffer = clip
      ..playbackRate.value = rate;
    final node = _emitter(start);
    _gain(source, const [1.65, 2.0, 2.5, 2.8][i]).connect(node);
    final duration = clip.duration / rate;
    void move(web.AudioParam param, double a, double b, double c) {
      param.setValueAtTime(a, at);
      param.linearRampToValueAtTime(b, at + duration * .46);
      param.linearRampToValueAtTime(c, at + duration);
    }

    move(node.positionX, start.$1, near.$1, end.$1);
    move(node.positionY, start.$2, near.$2, end.$2);
    move(node.positionZ, start.$3, near.$3, end.$3);
    source.start(at);
    return source;
  }
}

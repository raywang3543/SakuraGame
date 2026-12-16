import 'dart:math';

import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart' show Matrix4, Vector3;

import 'motion.dart';
import 'paper.dart';

Matrix4 _at(
  double x,
  double y,
  double z, {
  double roll = 0,
  double yaw = 0,
  double pitch = 0,
  double scale = 1,
}) => Matrix4.identity()
  ..setTranslationRaw(x, y, z)
  ..rotateY(yaw)
  ..rotateZ(roll)
  ..rotateX(pitch)
  ..scaleByDouble(scale, scale, scale, 1.0);

/// Rigid print layers, with pivots inherited from the paper-city courier atlas.
class CourierRig {
  CourierRig(PaperRenderer paper, Node model, {int skin = 0}) {
    final parts = {for (final n in model.meshNodes) n.name: n};
    Node make(String key) {
      final piece = paper.instance(parts[key]!, PaperSurface.actor);
      root.add(piece);
      return piece;
    }

    coat = make('coat');
    head = make('head$skin');
    tail = make('tail$skin');
    bag = make('bag');
    tailOffset = skin == 0 ? -.255 : -.047;
    for (final side in [-1.0, 1.0]) {
      _limbs.add(_Side(side, make, skin));
    }
  }

  final root = Node(name: 'courier');
  late final Node coat, head, tail, bag;
  late final double tailOffset;
  final List<_Side> _limbs = [];

  /// All angles are radians. Feed distance-based phase for a walking cycle.
  /// The returned angle is also the axis for the projected shadow.
  double pose({
    required Vector3 foot,
    required double yaw,
    required double fold,
    required double time,
    double? cameraYaw,
    double stride = 0,
  }) {
    final angle = paperYaw(yaw, fold, cameraYaw: cameraYaw);
    final free = 1 - fold, breath = sin(time * pi / 2);
    final bob = (.012 * breath + .043 * stride.abs()) * free;
    root.localTransform = _at(foot.x, foot.y, foot.z, yaw: angle);
    final spine = _at(0, .46 + bob, 0, roll: .036 * stride * free);
    final face = spine * _at(0, .71, .002, roll: .02 * stride * free);
    coat.localTransform = spine * _at(0, .57, 0);
    bag.localTransform =
        spine * _at(-.048, .415, .051, roll: -.12 + .08 * stride * free);
    head.localTransform = face;
    tail.localTransform =
        spine *
        _at(
          -.181,
          .066,
          .041,
          roll: free * (.1 + .16 * stride + .12 * breath),
          yaw: .04 * fold,
        ) *
        _at(tailOffset, 0, 0, scale: .79);
    final scarf =
        spine *
        _at(
          -.185,
          .628,
          .069,
          roll: free * (.18 + .17 * stride),
          yaw: pi + .012 * fold,
        );
    _limbs.first.scarf.localTransform = scarf * _at(.139, 0, 0, scale: .74);
    _limbs.last.scarf.localTransform =
        scarf * _at(.385, .042, .009, roll: -.29 + .15 * stride, scale: .68);

    for (final side in _limbs) {
      final s = side.sign, step = s * stride, lift = max(0.0, step) * .104;
      side.collar.localTransform = spine * _at(0, .62, s > 0 ? .058 : -.056);
      side.cap.localTransform =
          face *
          _at(0, .421, s > 0 ? .029 : -.031, pitch: .027 * breath * free);
      final ear = side.ear;
      if (ear != null) {
        final Matrix4 mount =
            face *
            _at(
              s * (side.skin == 1 ? .486 : .345),
              .318,
              0,
              roll: s * .05 * free,
              yaw: s * .09 * fold,
              scale: side.skin == 2 ? .91 : .99,
            );
        if (s > 0) mount.scaleByDouble(-1.0, 1.0, 1.0, 1.0);
        ear.localTransform = mount;
      }
      // Attach the boot to the shin, independent of the coat's bob.
      // A slight layer offset keeps the leg and coat from fighting for depth.
      final swing = step * .43 * free;
      final hip = _at(
        .159 * s,
        .465 + .6 * bob,
        .016,
        roll: s * .087 * free,
        pitch: -swing,
      );
      side.leg.localTransform = hip..scaleByDouble(1.0, 1.22, 1.0, 1.0);
      side.boot.localTransform = _at(
        .181 * s,
        .187 + lift * free,
        -.012 + .20 * sin(swing),
        roll: s * .035,
        pitch: -lift * 3.3 * free,
        scale: .9,
      );
      final arm =
          spine *
          _at(
            s * .275,
            .518,
            -.012,
            roll: s * .49 * free,
            pitch: step * .48 * free,
          );
      side.sleeve.localTransform = arm;
      side.hand.localTransform = arm * _at(0, -.313, -.015, roll: -s * .25);
    }
    return angle;
  }
}

class _Side {
  _Side(this.sign, Node Function(String) make, this.skin)
    : ear = skin == 3 ? null : make('ear$skin'),
      leg = make('leg$skin'),
      boot = make('boot'),
      sleeve = make('sleeve'),
      hand = make('hand'),
      scarf = make('scarf'),
      cap = make('cap'),
      collar = make('collar');
  final double sign;
  final int skin;
  final Node? ear;
  final Node leg, boot, sleeve, hand, scarf, cap, collar;
}

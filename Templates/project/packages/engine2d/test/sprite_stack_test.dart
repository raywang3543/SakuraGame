import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_2d/engine_2d.dart';
import 'package:kinetic_engine_2d/sprite_stack.dart';

const layout = <String, Object>{
  'version': 1,
  'texture': 'stack.png',
  'order': 'bottom-to-top',
  'layers': 2,
  'frameWidth': 4,
  'frameHeight': 4,
  'columns': 2,
  'rows': 1,
  'padding': 1,
  'pivot': [2, 2],
  'layerSpacing': 3,
};

class _Bundle extends CachingAssetBundle {
  _Bundle(this.json);
  final Map<String, Object> json;
  @override
  Future<ByteData> load(String key) async {
    if (key == 'car/stack.json') {
      return ByteData.sublistView(utf8.encode(jsonEncode(json)));
    }
    final recorder = PictureRecorder();
    final c = Canvas(recorder);
    if (key == 'car/stack.png') {
      c.drawRect(
        const Rect.fromLTWH(1, 1, 4, 4),
        Paint()..color = const Color(0xffff0000),
      );
      c.drawRect(
        const Rect.fromLTWH(9, 2, 2, 2),
        Paint()..color = const Color(0xff00ff00),
      );
    } else if (key == 'car/normal.png') {
      c.drawColor(const Color(0xffff8080), BlendMode.src);
    } else {
      throw StateError('Unexpected asset: $key');
    }
    final pic = recorder.endRecording();
    final img = await pic.toImage(12, 6);
    final bytes = await img.toByteData(format: ImageByteFormat.png);
    img.dispose();
    pic.dispose();
    return bytes!;
  }
}

Future<int Function(int, int)> pixels(SpriteStackComponent sprite) async {
  final rec = PictureRecorder();
  final canvas = Canvas(rec)..translate(40, 40);
  sprite.renderTree(canvas);
  expect(canvas.getSaveCount(), 1);
  final pic = rec.endRecording();
  final img = await pic.toImage(80, 80);
  final bytes = (await img.toByteData())!;
  img.dispose();
  pic.dispose();
  return (int x, int y) => bytes.getUint32(4 * ((40 + y) * 80 + 40 + x));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'grid packing supports padding, partial rows and an off-frame pivot',
    () {
      final d = SpriteStackLayout.parse(
        jsonEncode({
          ...layout,
          'pivot': [-1, 4],
          'layers': 3,
          'rows': 2,
        }),
      );
      expect(d.frame(2), const Rect.fromLTWH(1, 7, 4, 4));
      expect(d.pivot, const Offset(-1, 4));
      expect(() => d.frame(3), throwsRangeError);
      for (final bad in [
        {'version': 2},
        {'rows': 3},
        {'columns': 0},
        {'frameWidth': -1},
        {'layers': 257},
        {'padding': -1},
        {
          'pivot': [0],
        },
        {'layerSpacing': 0},
        {'texture': '../car.png'},
        {'order': 'top-to-bottom'},
      ]) {
        expect(
          () => SpriteStackLayout.parse(jsonEncode({...layout, ...bad})),
          throwsFormatException,
        );
      }
    },
  );

  test('rejects incompatible texture dimensions', () async {
    await expectLater(
      SpriteStackAsset.load(
        'car/stack.json',
        bundle: _Bundle({...layout, 'frameWidth': 5}),
      ),
      throwsFormatException,
    );
  });

  test('shared assets, occlusion, pitch, rotation, scale and depth', () async {
    final asset = await SpriteStackAsset.load(
      'car/stack.json',
      bundle: _Bundle(layout),
    );
    addTearDown(asset.dispose);
    final car = SpriteStackComponent(
      asset: asset,
      pitch: math.pi / 2,
      scale: Vector2.all(6),
    );
    final other = SpriteStackComponent(asset: asset, position: Vector2(0, 1));
    expect(car.priority, lessThan(other.priority));
    car.position.y = 2;
    car.update(0);
    expect(car.priority, greaterThan(other.priority));
    car.position.y = 0;
    final flat = await pixels(car);
    expect(flat(-5, 0), 0xff0000ff);
    expect(flat(5, 0), 0x00ff00ff);
    expect(flat(14, 0), 0);
    car.yaw = math.pi;
    expect((await pixels(car))(-5, 0), 0x00ff00ff);
    car.pitch = math.pi / 4;
    expect((await pixels(car))(-5, -14), 0x00ff00ff);
    car.groupGap = 4;
    expect((await pixels(car))(-5, -14), 0);
  });

  test(
    'normal shader samples the same cells and respects ambient intensity',
    () async {
      final asset = await SpriteStackAsset.load(
        'car/stack.json',
        bundle: _Bundle({...layout, 'normal': 'normal.png'}),
        normalProgram: await FragmentProgram.fromAsset(
          'shaders/sprite_stack.frag',
        ),
      );
      final car = SpriteStackComponent(
        asset: asset,
        scale: Vector2.all(6),
        pitch: math.pi / 2,
        light: const SpriteStackLight(ambient: .5, power: 0),
      );
      addTearDown(() {
        car.onRemove();
        asset.dispose();
      });
      final lit = await pixels(car);
      expect(lit(-5, 0) >> 24, closeTo(128, 1));
      expect((lit(5, 0) >> 16) & 255, closeTo(128, 1));
      car.light = const SpriteStackLight(
        azimuth: 0,
        elevation: 0,
        ambient: 0,
        power: 1,
      );
      expect(((await pixels(car))(5, 0) >> 16) & 255, greaterThan(250));
      car.yaw = math.pi;
      expect((await pixels(car))(-5, 0), 0x000000ff);
      car.yaw = 0;
      car.light = null;
      expect((await pixels(car))(5, 0), 0x00ff00ff);
    },
    skip: kIsWeb,
  ); // Chrome's test server omits shader assets. Check the release viewer too.
}

import 'dart:convert';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_2d/dual_grid.dart';

class _TrackedBundle extends _Bundle {
  _TrackedBundle(super.files);
  int active = 0, peak = 0;
  @override
  Future<ByteData> load(String key) async {
    active++;
    if (active > peak) peak = active;
    try {
      await Future<void>.delayed(
        Duration(milliseconds: key.endsWith('0.png') ? 12 : 1),
      );
      return await super.load(key);
    } finally {
      active--;
    }
  }
}

class _Bundle extends CachingAssetBundle {
  _Bundle(this.files);
  final Map<String, Uint8List> files;
  @override
  Future<ByteData> load(String key) async {
    final data = files[key];
    if (data == null) throw StateError('Unexpected asset: $key');
    return ByteData.sublistView(data);
  }
}

Future<Uint8List> _png(int size, Color color) async {
  final recorder = PictureRecorder();
  final c = Canvas(recorder);
  c.drawColor(color, BlendMode.src);
  c.drawRect(
    Rect.fromLTWH(0, 0, size / 2, size.toDouble()),
    Paint()..color = const Color(0xff0000ff),
  );
  final picture = recorder.endRecording();
  final img = await picture.toImage(size, size);
  final bytes = (await img.toByteData(format: ImageByteFormat.png))!;
  img.dispose();
  picture.dispose();
  return Uint8List.sublistView(bytes);
}

Map<String, dynamic> _manifest() => {
  'format': 'DualGridMap',
  'version': 1,
  'name': '沙漠',
  'width': 2,
  'height': 2,
  'size': 8,
  'decor': true,
  'brushes': [
    for (final id in ['base', 'road'])
      <String, dynamic>{
        'name': id,
        'visible': true,
        'atlas': 'tilesets/$id.png',
        'data': List.generate(3, (_) => [0, 0, 0]),
      },
  ],
  'assets': [
    {'id': 'a', 'png': 'decorations/a.png'},
  ],
  'layers': [
    {
      'name': '装饰',
      'visible': true,
      'items': [
        <String, dynamic>{
          'assetId': 'a',
          'x': 8,
          'y': 8,
          'scale': 2,
          'flip': true,
        },
        <String, dynamic>{
          'assetId': 'a',
          'x': 16,
          'y': 16,
          'scale': 2,
          'flip': false,
        },
      ],
    },
  ],
};

Future<int Function(int, int)> _pixels(DualGridComponent map) async {
  final recorder = PictureRecorder();
  final canvas = Canvas(recorder);
  map.renderTree(canvas);
  expect(canvas.getSaveCount(), 1);
  final picture = recorder.endRecording();
  final img = await picture.toImage(20, 20);
  final bytes = (await img.toByteData())!;
  img.dispose();
  picture.dispose();
  return (int x, int y) => bytes.getUint32(4 * (y * 20 + x));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Map<String, Uint8List> files;
  setUpAll(() async {
    files = {
      'tilesets/base.png': await _png(32, const Color(0xffff0000)),
      'tilesets/road.png': await _png(32, const Color(0xff00ff00)),
      'decorations/a.png': await _png(2, const Color(0xffffff00)),
    };
  });
  Future<DualGridAsset> load(Map<String, dynamic> manifest) =>
      DualGridAsset.load(
        'level/map.json',
        bundle: _Bundle({
          'level/map.json': utf8.encode(jsonEncode(manifest)),
          for (final e in files.entries) 'level/${e.key}': e.value,
        }),
      );

  test('PNG and lossless WebP share a map in folders and ZIPs', () async {
    final data = _manifest();
    data['brushes'][0]['atlas'] = 'tilesets/base.webp';
    data['assets'][0]['png'] = 'decorations/a.webp';
    data['lighting'] = {
      'width': 12,
      'height': 12,
      'inset': 3,
      'ao': 'lighting/ao.webp',
      'shadow': 'lighting/shadow.png',
    };
    // Static VP8L with alpha at 32, 2 and 12 pixels respectively.
    final mixed = {
      'map.json': utf8.encode(jsonEncode(data)),
      'tilesets/base.webp': base64Decode(
        'UklGRh4AAABXRUJQVlA4TBEAAAAvH8AHEAdQxFpVtaqBiOh/AAA=',
      ),
      'tilesets/road.png': files['tilesets/road.png']!,
      'decorations/a.webp': base64Decode(
        'UklGRh4AAABXRUJQVlA4TBEAAAAvAUAAEAdQxFpVtaqBiOh/AAA=',
      ),
      'lighting/ao.webp': base64Decode(
        'UklGRh4AAABXRUJQVlA4TBEAAAAvC8ACEAdQxFpVtaqBiOh/AAA=',
      ),
      'lighting/shadow.png': await _png(12, const Color(0x55000000)),
    };
    final archive = Archive();
    for (final e in mixed.entries) {
      archive.addFile(ArchiveFile.bytes(e.key, e.value));
    }
    for (final key in ['map.json', 'compressed.zip']) {
      final asset = await DualGridAsset.load(
        key,
        bundle: _Bundle({
          ...mixed,
          'compressed.zip': ZipEncoder().encodeBytes(archive),
        }),
      );
      addTearDown(asset.dispose);
      expect(asset.brushes.first.atlas.width, 32);
      expect(asset.images['a']!.height, 2);
      expect(asset.lighting!.ao.width, 12);
      final bytes = (await asset.lighting!.ao.toByteData())!;
      expect(bytes.getUint8(3), 170);
    }
  });

  test(
    'WebP checks path, container type, lengths and size before decoding',
    () async {
      final data = _manifest();
      data['brushes'][0]['atlas'] = 'tilesets/base.webp';
      final tiny = base64Decode(
        'UklGRh4AAABXRUJQVlA4TBEAAAAvAUAAEAdQxFpVtaqBiOh/AAA=',
      );
      Future<DualGridAsset> open(Uint8List bytes) => DualGridAsset.load(
        'map.json',
        bundle: _Bundle({
          ...files,
          'map.json': utf8.encode(jsonEncode(data)),
          'tilesets/base.webp': bytes,
        }),
      );
      for (final bad in [
        files['tilesets/base.png']!,
        tiny,
        tiny.sublist(0, 18),
        Uint8List.fromList(tiny)..[16] = 255,
        Uint8List.fromList(tiny)..[20] = 0,
      ]) {
        await expectLater(open(bad), throwsFormatException);
      }
      data['brushes'][0]['atlas'] = 'tilesets/../base.webp';
      await expectLater(open(tiny), throwsFormatException);
    },
  );

  test(
    'lighting masks share a cropped logical rectangle and asset lifetime',
    () async {
      final data = _manifest();
      final info = <String, dynamic>{
        'width': 12,
        'height': 12,
        'inset': 3,
        'ao': 'lighting/ao.png',
        'shadow': 'lighting/shadow.png',
      };
      data['lighting'] = info;
      final mask = await _png(12, const Color(0x55000000));
      Future<DualGridAsset> open() => DualGridAsset.load(
        'map.json',
        bundle: _Bundle({
          ...files,
          'map.json': utf8.encode(jsonEncode(data)),
          'lighting/ao.png': mask,
          'lighting/shadow.png': mask,
        }),
      );
      final asset = await open();
      final light = asset.lighting!;
      expect(light.bounds, const Rect.fromLTWH(3, 3, 10, 10));
      expect(light.ao.width, 12);
      expect(light.shadow.height, 12);
      asset.dispose();
      expect(light.ao.debugDisposed, isTrue);
      expect(light.shadow.debugDisposed, isTrue);
      for (final (key, value) in <(String, Object)>[
        ('inset', 8),
        ('width', 11),
        ('shadow', 'lighting/ao.png'),
        ('ao', 'lighting/../other.png'),
        ('ao', 'decorations/a.png'),
      ]) {
        data['lighting'] = {...info, key: value};
        await expectLater(open(), throwsFormatException);
      }
    },
  );

  test('directory loads are bounded and preserve manifest ordering', () async {
    final data = _manifest();
    final names = ['a', for (int i = 0; i < 14; i++) 'tree$i'];
    data['assets'] = [
      for (final id in names) {'id': id, 'png': 'decorations/$id.png'},
    ];
    final bundle = _TrackedBundle({
      ...files,
      'map.json': utf8.encode(jsonEncode(data)),
      for (final id in names)
        'decorations/$id.png': files['decorations/a.png']!,
    });
    final asset = await DualGridAsset.load('map.json', bundle: bundle);
    addTearDown(asset.dispose);
    expect(asset.images.keys, orderedEquals(names));
    expect(bundle.peak, inInclusiveRange(2, 6));
    expect(bundle.active, 0);
  });

  test('source texels, filter and logical grid are independent', () async {
    final data = _manifest()..['size'] = 48;
    data['brushes'][0].addAll({'tilePixels': 192, 'filter': 'linear'});
    data['brushes'][1].addAll({'tilePixels': 12, 'filter': 'nearest'});
    final asset = await DualGridAsset.load(
      'map.json',
      bundle: _Bundle({
        ...files,
        'map.json': utf8.encode(jsonEncode(data)),
        'tilesets/base.png': await _png(768, const Color(0xffff0000)),
        'tilesets/road.png': await _png(48, const Color(0xff00ff00)),
      }),
    );
    addTearDown(asset.dispose);
    final map = DualGridComponent(asset: asset)..showDecorations = false;
    addTearDown(map.onRemove);
    expect((map.width, map.height), (96, 96));
    expect(asset.brushes.first.tilePixels, 192);
    expect(asset.brushes.first.filter, FilterQuality.low);
    expect(asset.brushes.last.tilePixels, 12);
    expect(asset.brushes.last.filter, FilterQuality.none);
    final revision = map.groundRevision;
    expect((await _pixels(map))(4, 4), 0x0000ffff);
    map.setTerrain(1, 0, 1);
    expect(map.getTileId(0, 0), 2);
    expect(map.groundRevision, revision + 1);
    expect((await _pixels(map))(4, 4), 0xff0000ff);
    map.setTerrain(1, 0, 1, brush: 1);
    expect((await _pixels(map))(4, 4), 0x00ff00ff);
    map.setBrushVisible(1, false);
    expect((await _pixels(map))(4, 4), 0xff0000ff);
    expect(map.groundRevision, revision + 3);
  });

  test(
    'height interpolation clamps at edges, legacy maps remain flat',
    () async {
      final old = await load(_manifest());
      expect(old.hasElevation, isFalse);
      expect(old.elevationAt(Offset.zero), 0);
      expect(old.layers.first.plane, DualGridPlane.ground);
      old.dispose();
      final data = await load(
        _manifest()
          ..['elevation'] = [
            [-4, 0, 4],
            [0, 4, 8],
            [4, 8, 12],
          ],
      );
      expect(data.elevationAt(const Offset(4, 4)), 0);
      expect(data.elevationAt(const Offset(8, 4)), 2);
      expect(data.elevationAt(const Offset(50, 50)), 12);
      expect(data.elevationAt(const Offset(-1, 0)), -4);
      data.dispose();
    },
  );

  test('invalid height, plane, foot, fade and mask are rejected', () async {
    for (final key in ['height', 'plane', 'foot', 'fade', 'occlusion']) {
      final data = _manifest();
      final dynamic layer = data['layers'][0];
      if (key == 'height') {
        data['elevation'] = [
          [1, 2],
        ];
      } else if (key == 'plane') {
        layer[key] = 'invalid';
      } else {
        layer['items'][0][key] = key == 'occlusion' ? [0, .4, .5, .3] : 1.5;
      }
      await expectLater(load(data), throwsFormatException);
    }
  });

  test(
    'depth merges stable ties, flipped masks, layers and visibility',
    () async {
      final data = _manifest();
      final dynamic layer = data['layers'][0];
      layer['plane'] = 'depth';
      final dynamic tree = layer['items'][0];
      tree['foot'] = .75;
      tree['fade'] = .35;
      tree['occlusion'] = [0, 0, .5, 1];
      final asset = await load(data);
      final grid = DualGridComponent(asset: asset);
      const view = Rect.fromLTWH(0, 0, 13, 13);
      final prop = grid.depth.query(view).single;
      expect(prop.foot, const Offset(8, 9));
      expect(prop.mask, const Rect.fromLTRB(8, 6, 10, 10));
      final log = <String>[];
      DualGridActor actor(String name, double x, double y) => DualGridActor(
        foot: Offset(x, y),
        bounds: const Rect.fromLTWH(-.5, -1, 1, 1),
        draw: (_) => log.add(name),
        reveal: (_) => log.add('outline $name'),
      );
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      final actors = [
        actor('front', 9, 10),
        actor('tie', 9, 9),
        actor('behind', 9, 8),
        actor('outside', 7, 8),
        actor('culled', 25, 10),
      ];
      grid.depth.render(
        canvas,
        view,
        actors,
        paintProp: (_, p, alpha) {
          expect(alpha, closeTo(.35, .001));
          log.add('tree');
        },
      );
      expect(log, [
        'behind',
        'outside',
        'tree',
        'outline behind',
        'tie',
        'front',
      ]);
      log.clear();
      grid.depth.render(
        canvas,
        view,
        [actors.first],
        paintProp: (_, p, alpha) {
          expect(alpha, 1);
          log.add('tree');
        },
      );
      expect(log, ['tree', 'front']);
      grid.setLayerVisibleAt(0, false);
      expect(grid.depth.query(view), isEmpty);
      expect(canvas.getSaveCount(), 1);
      recorder.endRecording().dispose();
      asset.dispose();
    },
  );

  test('foreground stays last and actors render even without decor', () async {
    final data = _manifest();
    data['layers'][0]['plane'] = 'foreground';
    final asset = await load(data);
    final grid = DualGridComponent(asset: asset);
    final log = <String>[];
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    void render() =>
        grid.depth.render(canvas, const Rect.fromLTWH(0, 0, 13, 13), [
          DualGridActor(
            foot: const Offset(9, 12),
            bounds: const Rect.fromLTWH(-1, -2, 2, 2),
            draw: (_) => log.add('unit'),
          ),
        ], paintProp: (_, p, alpha) => log.add('prop'));
    render();
    grid.showDecorations = false;
    render();
    expect(log, ['unit', 'prop', 'unit']);
    recorder.endRecording().dispose();
    asset.dispose();
  });

  test('alpha mask clips the outline at transparent branches', () async {
    final data = _manifest();
    data['layers'][0]['plane'] = 'depth';
    final atlas = await _png(2, const Color(0x00000000));
    final asset = await DualGridAsset.load(
      'level/map.json',
      bundle: _Bundle({
        'level/map.json': utf8.encode(jsonEncode(data)),
        for (final e in files.entries) 'level/${e.key}': e.value,
        'level/decorations/a.png': atlas,
      }),
    );
    final map = DualGridComponent(asset: asset);
    const view = Rect.fromLTWH(0, 0, 14, 14);
    const body = Rect.fromLTWH(-2, -2, 4, 3);
    final rec = PictureRecorder();
    final c = Canvas(rec);
    map.depth.render(c, view, [
      DualGridActor(
        foot: const Offset(8, 9),
        bounds: body,
        draw: (g) => g.drawRect(body, Paint()..color = const Color(0xff00ff00)),
        reveal: (g) =>
            g.drawRect(body, Paint()..color = const Color(0xffff0000)),
      ),
    ]);
    final pic = rec.endRecording();
    final image = await pic.toImage(14, 14);
    final pixels = (await image.toByteData())!;
    expect(pixels.getUint32((8 * 14 + 6) * 4), 0x00ff00ff);
    expect(pixels.getUint32((8 * 14 + 9) * 4), 0xff0000ff);
    image.dispose();
    pic.dispose();
    asset.dispose();
  });

  const blue = 0x0000ffff,
      green = 0x00ff00ff,
      red = 0xff0000ff,
      yellow = 0xffff00ff;

  test(
    'ZIP renders a clipped, flipped, scaled decoration above terrain',
    () async {
      final archive = Archive()
        ..add(ArchiveFile.string('map.json', jsonEncode(_manifest())));
      files.forEach((path, data) => archive.add(ArchiveFile.bytes(path, data)));
      final asset = await DualGridAsset.load(
        'a.zip',
        bundle: _Bundle({'a.zip': ZipEncoder().encodeBytes(archive)}),
      );
      final map = DualGridComponent(asset: asset);
      addTearDown(asset.dispose);
      addTearDown(map.onRemove);
      expect(asset.name, '沙漠');
      expect(map.width, 16);
      final pixel = await _pixels(map);
      expect(pixel(6, 6), yellow);
      expect(pixel(8, 6), blue);
      expect(pixel(16, 15), 0);
      map.setLayerVisible('装饰', false);
      expect((await _pixels(map))(6, 6), blue);
      map.setLayerVisibleAt(0, true);
      map.showDecorations = false;
      expect((await _pixels(map))(6, 6), blue);
      expect(() => map.setLayerVisible('missing', false), throwsArgumentError);
    },
  );

  test(
    'editing a shared point refreshes four tiles only in this instance',
    () async {
      final a = await load(_manifest());
      final m = DualGridComponent(asset: a);
      final other = DualGridComponent(asset: a);
      addTearDown(a.dispose);
      addTearDown(m.onRemove);
      expect((await _pixels(m))(1, 10), blue);
      m.setTerrain(1, 1, 1);
      expect(
        [
          for (var y = 0; y < 2; y++)
            for (var x = 0; x < 2; x++) m.getTileId(x, y),
        ],
        [8, 4, 2, 1],
      );
      expect(other.getTerrain(1, 1), 0);
      expect((await _pixels(m))(1, 10), red);
      m.setTerrain(1, 1, 1, brush: 1);
      expect((await _pixels(m))(1, 10), green);
      m.setBrushVisible(1, false);
      expect((await _pixels(m))(1, 10), red);
      m.setTerrain(2, 2, 1);
      expect(m.getTileId(1, 1), 9);
      expect(() => m.getTileId(2, 2), throwsRangeError);
      expect(() => m.setTerrain(2, 2, 2), throwsRangeError);
      expect(() => m.getTerrain(-1, 0), throwsRangeError);
    },
  );

  test('first visible brush draws zero and other brushes skip it', () async {
    final a = await load(_manifest());
    final m = DualGridComponent(asset: a);
    addTearDown(a.dispose);
    addTearDown(m.onRemove);
    m.setTerrain(0, 1, 1);
    expect((await _pixels(m))(1, 1), blue);
    m.setTerrain(1, 0, 1);
    expect((await _pixels(m))(1, 1), red);
    m.setBrushVisible(0, false);
    expect((await _pixels(m))(1, 1), blue);
    m.setBrushVisible(0, true);
    expect((await _pixels(m))(1, 1), red);
    m.setBrushVisible(0, false);
    m.setBrushVisible(1, false);
    expect((await _pixels(m))(1, 1), 0);
  });

  test('v2 embedded project loads without sibling files', () async {
    final p = _manifest()
      ..['format'] = 'DualGridTiles'
      ..['version'] = 2;
    String url(String path) =>
        'data:image/png;base64,${base64Encode(files[path]!)}';
    for (final b in p['brushes']) {
      b['atlas'] = url(b['atlas']);
    }
    p['assets'][0]['png'] = url('decorations/a.png');
    final a = await DualGridAsset.load(
      'a.json',
      bundle: _Bundle({'a.json': utf8.encode(jsonEncode(p))}),
    );
    expect(a.brushes.length, 2);
    expect(a.images['a']!.width, 2);
    a.dispose();
  });

  test(
    'rejects invalid grids, paths, dimensions, references and incomplete ZIP',
    () async {
      for (final mutate in <void Function(Map<String, dynamic>)>[
        (p) => p['version'] = 3,
        (p) => p['brushes'][0]['data'][1][0] = 2,
        (p) => p['brushes'][0]['data'].removeLast(),
        (p) => p['brushes'][0]['atlas'] = 'tilesets/../base.png',
        (p) => p['size'] = 16,
        (p) => p['brushes'][0]['tilePixels'] = 192,
        (p) => p['brushes'][0]['tilePixels'] = 513,
        (p) => p['brushes'][0]['filter'] = 'typo',
        (p) => p['layers'][0]['items'][0]['assetId'] = 'missing',
        (p) => p['layers'][0]['items'][0]['scale'] = 0,
      ]) {
        final p = _manifest();
        mutate(p);
        await expectLater(load(p), throwsFormatException);
      }
      final bad = Archive()
        ..add(ArchiveFile.string('map.json', jsonEncode(_manifest())));
      await expectLater(
        DualGridAsset.load(
          'a.zip',
          bundle: _Bundle({'a.zip': ZipEncoder().encodeBytes(bad)}),
        ),
        throwsFormatException,
      );
    },
  );
}

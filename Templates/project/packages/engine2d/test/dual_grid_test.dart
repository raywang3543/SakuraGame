import 'dart:convert';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kinetic_engine_2d/dual_grid.dart';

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

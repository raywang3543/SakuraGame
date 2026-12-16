@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'paper shader has valid, distinct Metal fragment buffer slots',
    () async {
      // flutter test runs flutter_tester beside the SDK's shader compiler.
      final compiler = File(Platform.resolvedExecutable).parent.uri
          .resolve('impellerc');
      final config = File('.dart_tool/package_config.json');
      final packages =
          jsonDecode(await config.readAsString())['packages'] as List;
      final scene = packages.singleWhere(
        (pkg) => pkg['name'] == 'flutter_scene',
      );
      final root = config.absolute.uri.resolve(scene['rootUri'] as String);
      final includes = Directory.fromUri(root).uri
          .resolve('shaders')
          .toFilePath();
      final tmp = await Directory.systemTemp.createTemp('paper_courier_metal_');
      addTearDown(() => tmp.delete(recursive: true));
      final reflection = File('${tmp.path}/press.json');
      final result = await Process.run(compiler.toFilePath(), [
        '--metal-desktop',
        '--input=lib/paperCourier/press.frag',
        '--include=$includes',
        '--sl=${tmp.path}/press.metal',
        '--spirv=${tmp.path}/press.spv',
        '--reflection-json=${reflection.path}',
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      final data = jsonDecode(await reflection.readAsString());
      final indices = <int>{};
      // An unused ViewInfo can still be reflected with a UINT_MAX index.
      for (final buffer in data['buffers'] as List) {
        final slot = buffer['ext_res_0'] as int;
        expect(slot, inInclusiveRange(0, 30), reason: buffer['name']);
        expect(
          indices.add(slot),
          isTrue,
          reason: 'duplicate Metal buffer $slot',
        );
      }
      expect(indices, isNotEmpty);
    },
    skip: !Platform.isMacOS,
  );
}

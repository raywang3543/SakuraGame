import 'dart:convert';
import 'dart:io';

import 'package:flutter_scene/build_hooks.dart';
import 'package:hooks/hooks.dart';

void main(List<String> args) {
  build(args, (input, output) async {
    // Bundle the sibling catalog without relying on the launch directory.
    final root = input.packageRoot;
    final directory = Directory.fromUri(root.resolve('assets/briefs/'))
      ..createSync(recursive: true);
    final manifest = File.fromUri(root.resolve('../briefs.json'));
    final catalog =
        jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
    final files = <String>{'briefs.json'};
    for (final entry in catalog.values) {
      final name = entry['screenshotPath'] as String;
      if (!RegExp(r'^[a-zA-Z0-9_-]+\.webp$').hasMatch(name)) {
        throw FormatException('Invalid brief preview path: $name');
      }
      files.add(name);
    }
    for (final name in files) {
      final source = File.fromUri(root.resolve('../$name'));
      output.dependencies.add(source.uri);
      final destination = File.fromUri(directory.uri.resolve(name));
      // Source timestamps can move backwards when switching Git revisions.
      source.copySync(destination.path);
    }
    for (final old in directory.listSync().whereType<File>()) {
      final name = old.uri.pathSegments.last;
      if (name.endsWith('.webp') && !files.contains(name)) old.deleteSync();
    }

    await buildTargetShaderBundleJson(
      buildInput: input,
      buildOutput: output,
      manifestFileName: 'lib/sakuraCrossing/shaders/sakura.shaderbundle.json',
      glesLanguageVersion: 300,
    );
    await buildTargetShaderBundleJson(
      buildInput: input,
      buildOutput: output,
      manifestFileName: 'lib/paperCourier/paper_courier.shaderbundle.json',
      glesLanguageVersion: 300,
    );
    await buildMaterials(
      buildInput: input,
      buildOutput: output,
      discoveryRoot: 'lib/',
    );
  });
}

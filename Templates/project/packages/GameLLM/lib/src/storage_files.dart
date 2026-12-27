import 'dart:io';

import 'package:path_provider/path_provider.dart';

final class ProfileRecord {
  ProfileRecord(this.scope, this.name);
  final String scope, name;

  Future<File> _target() async {
    final home = await getApplicationSupportDirectory();
    return File('${home.path}/llm_api_config/scope_$scope/id_$name.json');
  }

  Future<String?> read() async {
    final target = await _target();
    if (!await target.exists()) return null;
    return target.readAsString();
  }

  Future<void> save(String value) async {
    final target = await _target();
    final parent = await target.parent.create(recursive: true);
    // Keep pending writes on the same filesystem for atomic replacement.
    final stage = await parent.createTemp('.write-');
    try {
      final pending = File('${stage.path}/data');
      await pending.writeAsString(value, flush: true);
      await pending.rename(target.path);
    } finally {
      try {
        await stage.delete(recursive: true);
      } on FileSystemException {
        // Failure to remove the staging folder does not undo a committed save.
      }
    }
  }

  Future<void> archive() async {
    final file = await _target();
    if (!await file.exists()) return;
    final dir = await file.parent.createTemp('recovery-');
    await file.rename('${dir.path}/id_$name.json');
  }
}

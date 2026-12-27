import 'package:material_ui/material_ui.dart';

import 'api_format.dart';
import 'api_key_storage.dart';
import 'configuration.dart';
import 'model_catalog.dart';
import 'reasoning_effort.dart';
import 'storage.dart';
import 'thinking_mode.dart';
import 'ui/editor.dart';
import 'ui/theme.dart';

/// Keep one instance per game profile. Dialogs edit [id]. The original
/// Model Connect getters always default to 'common' when called without an ID.
final class GameLLM {
  GameLLM({
    this.id = 'common',
    LlmConfigStorage storage = const LocalLlmConfigStorage(),
    this._modelLoader = LlmModelCatalog.fetch,
    String? encryptionKey,
    bool migratePlaintext = false,
  }) : _profiles = ApiKeyStorage(
         storage,
         encryptionKey: encryptionKey,
         migratePlaintext: migratePlaintext,
       );

  final String id;
  final ApiKeyStorage _profiles;
  final LlmModelLoader _modelLoader;
  Future<LlmConfiguration?>? _dialog;

  Future<LlmConfiguration?> show(BuildContext context) => _edit(context, false);
  Future<LlmConfiguration?> showSimple(BuildContext context) =>
      _edit(context, true);

  Future<LlmConfiguration?> _edit(BuildContext context, bool simple) {
    return _dialog ??= showDialog<LlmConfiguration>(
      context: context,
      barrierDismissible: false,
      barrierColor: const Color(0xB8000000),
      animationStyle: MediaQuery.disableAnimationsOf(context)
          ? AnimationStyle.noAnimation
          : null,
      builder: (context) => Theme(
        data: LlmEditorialTheme.theme(),
        child: ProfileEditor(
          simple: simple,
          read: current,
          loadModels: _modelLoader,
          save: (value) =>
              _profiles.write(value.encodeForSecureStorage(), id: id),
          backup: _profiles.canReset
              ? () => _profiles.backupAndReset(id: id)
              : null,
        ),
      ),
    ).whenComplete(() => _dialog = null);
  }

  /// A snapshot of the profile used by both editors.
  Future<LlmConfiguration?> current() => getConfiguration(id: id);

  Future<LlmConfiguration?> getConfiguration({String id = 'common'}) async {
    final record = await _profiles.read(id: id);
    return record == null
        ? null
        : LlmConfiguration.decodeFromSecureStorage(record);
  }

  Future<T?> _read<T>(String id, T Function(LlmConfiguration) select) async {
    final value = await getConfiguration(id: id);
    return value == null ? null : select(value);
  }

  Future<String?> getApiKey({String id = 'common'}) =>
      _read(id, (c) => c.apiKey);
  Future<String?> getBaseUrl({String id = 'common'}) =>
      _read(id, (c) => c.baseUrl);
  Future<String?> getRequestUrl({String id = 'common'}) =>
      _read(id, (c) => c.requestUrl);
  Future<String?> getModelId({String id = 'common'}) =>
      _read(id, (c) => c.modelId);
  Future<LlmApiFormat?> getApiFormat({String id = 'common'}) =>
      _read(id, (c) => c.apiFormat);
  Future<bool?> getWebSearchEnabled({String id = 'common'}) =>
      _read(id, (c) => c.webSearchEnabled);
  Future<LlmReasoningEffort?> getReasoningEffort({String id = 'common'}) =>
      _read(id, (c) => c.reasoningSelection.effort);
  Future<LlmThinkingMode?> getThinkingMode({String id = 'common'}) =>
      _read(id, (c) => c.reasoningSelection.thinkingMode);
}

typedef LlmApiConfig = GameLLM;

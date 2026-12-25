import 'dart:js_interop';

@JS('sakuraToyText')
external JSFunction? get _text;

Future<Map<Object?, Object?>?> callToyText(
  String method,
  Map<String, Object> params,
) async {
  final call = _text;
  if (call == null) return null;
  final result = call.callAsFunction(
    null,
    method.toJS,
    params.jsify(),
  ) as JSPromise<JSObject>;
  return (await result.toDart).dartify() as Map<Object?, Object?>;
}

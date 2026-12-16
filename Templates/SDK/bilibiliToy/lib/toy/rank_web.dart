import 'dart:js_interop';

@JS('sakuraToyRank')
external JSFunction? get _rank;

Future<Map<Object?, Object?>?> callToyRank(
  String method,
  Map<String, Object> params,
) async {
  final call = _rank;
  if (call == null) return null;
  final result = call.callAsFunction(
    null,
    method.toJS,
    params.jsify(),
  ) as JSPromise<JSObject>;
  return (await result.toDart).dartify() as Map<Object?, Object?>;
}

import 'dart:js_interop';

@JS('sakuraToyInteraction')
external JSFunction? get _interaction;

@JS('sakuraWatchToyReturn')
external JSFunction? get _watchReturn;

void Function()? watchToyReturn(void Function() listener) {
  final subscribe = _watchReturn;
  if (subscribe == null) return null;
  final stop = subscribe.callAsFunction(null, listener.toJS) as JSFunction?;
  if (stop == null) return null;
  return () => stop.callAsFunction();
}

Future<Map<Object?, Object?>?> callToyInteraction(
  String method,
  Map<String, Object> params,
) async {
  final call = _interaction;
  if (call == null) return null;
  final result = call.callAsFunction(
    null,
    method.toJS,
    params.jsify(),
  ) as JSPromise<JSObject>;
  return (await result.toDart).dartify() as Map<Object?, Object?>;
}

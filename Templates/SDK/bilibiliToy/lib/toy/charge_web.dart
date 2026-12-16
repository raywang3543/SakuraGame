import 'dart:js_interop';

@JS('sakuraToyCharge')
external JSFunction? get _charge;

@JS('sakuraWatchToyCharge')
external JSFunction? get _watch;

Future<Map<Object?, Object?>?> callToyCharge(
  String method,
  int minPrice,
) async {
  final call = _charge;
  if (call == null) return null;
  final result = call.callAsFunction(
    null,
    method.toJS,
    {'minPrice': minPrice}.jsify(),
  ) as JSPromise<JSObject>;
  return (await result.toDart).dartify() as Map<Object?, Object?>;
}

void Function()? watchToyCharge(void Function(Object?) listener) {
  final subscribe = _watch;
  if (subscribe == null) return null;
  final callback = ((JSAny? result) => listener(result.dartify())).toJS;
  final off = subscribe.callAsFunction(null, callback) as JSFunction?;
  if (off == null) return null;
  return () => off.callAsFunction();
}

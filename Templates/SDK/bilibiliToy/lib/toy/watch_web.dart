import 'dart:js_interop';

import 'package:flutter/widgets.dart';

@JS('sakuraWatchToySafeArea')
external JSFunction? get _watch;

VoidCallback? watchToyInsets(ValueChanged<EdgeInsets> onChange) {
  final subscribe = _watch;
  if (subscribe == null) return null;
  final listener = (double left, double top, double right, double bottom) {
    onChange(EdgeInsets.fromLTRB(left, top, right, bottom));
  }.toJS;
  final off = subscribe.callAsFunction(null, listener) as JSFunction;
  return () => off.callAsFunction();
}

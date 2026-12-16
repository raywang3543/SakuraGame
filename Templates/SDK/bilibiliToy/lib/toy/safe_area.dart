import 'package:flutter/widgets.dart';

import 'watch_stub.dart' if (dart.library.js_interop) 'watch_web.dart';

/// Wrap the foreground only. The camera and background keep the full viewport.
/// The builder receives the consumed padding for DOM input and world projection.
class ToySafeArea extends StatefulWidget {
  const ToySafeArea({super.key, required this.builder});

  final Widget Function(BuildContext context, EdgeInsets insets) builder;

  @override
  State<ToySafeArea> createState() => _ToySafeAreaState();
}

class _ToySafeAreaState extends State<ToySafeArea> {
  EdgeInsets? _insets;
  VoidCallback? _stop;

  @override
  void initState() {
    super.initState();
    if (const bool.fromEnvironment('BILIBILI_TOY')) {
      _stop = watchToyInsets((next) {
        if (mounted && next != _insets) setState(() => _insets = next);
      });
    }
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // An explicit zero from Toy is authoritative, including after rotation.
    final padding = _insets ?? media.padding;
    final safe =
        padding.horizontal < media.size.width &&
            padding.vertical < media.size.height
        ? padding
        : EdgeInsets.zero;
    return Padding(
      padding: safe,
      child: MediaQuery.removePadding(
        context: context,
        removeLeft: true,
        removeTop: true,
        removeRight: true,
        removeBottom: true,
        child: Builder(builder: (context) => widget.builder(context, safe)),
      ),
    );
  }
}

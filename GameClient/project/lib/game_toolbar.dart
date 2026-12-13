import 'package:flutter/material.dart';

import 'game_service_theme.dart';

class GameToolbar extends StatefulWidget {
  const GameToolbar({
    super.key,
    required this.onBack,
    required this.onForward,
    required this.onRefresh,
    required this.onSettings,
  });

  final VoidCallback? onBack;
  final VoidCallback? onForward;
  final VoidCallback onRefresh;
  final VoidCallback onSettings;

  @override
  State<GameToolbar> createState() => _GameToolbarState();
}

class _GameToolbarState extends State<GameToolbar> {
  // Fractions of the available travel keep the bar in bounds after rotation.
  FractionalOffset _position = FractionalOffset.bottomRight;
  FractionalOffset? _dragOrigin;

  void _move(Offset delta, Size area, Size bar) {
    final origin = _dragOrigin;
    if (origin == null) return;

    double moveAxis(double start, double distance, double travel) {
      if (travel <= 0) return start;
      return (start + distance / travel).clamp(0.0, 1.0);
    }

    setState(() {
      _position = FractionalOffset(
        moveAxis(origin.dx, delta.dx, area.width - bar.width),
        moveAxis(origin.dy, delta.dy, area.height - bar.height),
      );
    });
  }

  void _finishDrag() {
    if (_dragOrigin != null) setState(() => _dragOrigin = null);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: _position,
            child: Builder(
              builder: (barContext) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onLongPressStart: (_) =>
                    setState(() => _dragOrigin = _position),
                onLongPressMoveUpdate: (details) => _move(
                  details.offsetFromOrigin,
                  constraints.biggest,
                  barContext.size!,
                ),
                onLongPressEnd: (_) => _finishDrag(),
                onLongPressCancel: _finishDrag,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _buildBar(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBar(BuildContext context) {
    final dragging = _dragOrigin != null;
    // Leave long presses to the bar while keeping mouse hover and labels.
    return TooltipTheme(
      data: TooltipTheme.of(context)
          .copyWith(triggerMode: TooltipTriggerMode.manual),
      child: Material(
        color: GameServiceTheme.surface,
        shape: StadiumBorder(
          side: BorderSide(
            color: dragging
                ? Theme.of(context).colorScheme.primary
                : GameServiceTheme.edge,
          ),
        ),
        elevation: dragging ? 8 : 4,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: '后退',
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              IconButton(
                tooltip: '前进',
                onPressed: widget.onForward,
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
              IconButton(
                tooltip: '刷新',
                onPressed: widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              IconButton(
                tooltip: '设置',
                onPressed: widget.onSettings,
                icon: const Icon(Icons.settings_outlined),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

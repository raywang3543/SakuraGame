import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';

class ScenePage extends StatefulWidget {
  const ScenePage(this.brief, {super.key});
  final Brief brief;
  @override
  State<ScenePage> createState() => _ScenePageState();
}

class _ScenePageState extends State<ScenePage> {
  Animation<double>? _entrance;
  bool _showScene = false;

  @override
  void initState() {
    super.initState();
    // Several scenes consume every key. Handle Escape before their Focus nodes.
    FocusManager.instance.addEarlyKeyEventHandler(_escape);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_showScene) return;
    final animation = ModalRoute.of(context)?.animation;
    if (animation == null) {
      _showScene = true;
      return;
    }
    if (animation == _entrance) return;
    _entrance?.removeStatusListener(_onTransition);
    _entrance = animation;
    animation.addStatusListener(_onTransition);
    _onTransition(animation.status);
  }

  void _onTransition(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    // Submit the final slide frame before scene initialization can block it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _showScene || _entrance?.isCompleted != true) return;
      _entrance?.removeStatusListener(_onTransition);
      setState(() => _showScene = true);
    });
  }

  KeyEventResult _escape(KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.escape ||
        ModalRoute.of(context)?.isCurrent != true) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) Navigator.of(context).pop();
    return KeyEventResult.handled;
  }

  @override
  void dispose() {
    _entrance?.removeStatusListener(_onTransition);
    FocusManager.instance.removeEarlyKeyEventHandler(_escape);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final brief = widget.brief;
    return Scaffold(
      backgroundColor: const Color(0xff16181c),
      appBar: AppBar(
        toolbarHeight: 48,
        backgroundColor: const Color(0xff16181c),
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        leadingWidth: 104,
        leading: TextButton.icon(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(foregroundColor: Colors.white),
          icon: const Icon(Icons.arrow_back_rounded, size: 19),
          label: const Text('演示库'),
        ),
        centerTitle: true,
        title: Text(
          brief.title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: '演示介绍',
            icon: const Icon(Icons.info_outline_rounded, size: 20),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(brief.title),
                scrollable: true,
                content: Text(
                  brief.description,
                  style: const TextStyle(height: 1.65),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('关闭'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      // Existing demos use MediaQuery for their camera and pointer mapping.
      body: LayoutBuilder(
        builder: (context, constraints) => MediaQuery(
          data: MediaQuery.of(context).copyWith(size: constraints.biggest),
          child: SizedBox.expand(
            child: _showScene
                ? brief.scene
                : const Center(
                    child: CircularProgressIndicator(
                      color: Colors.white70,
                      semanticsLabel: '正在加载场景',
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

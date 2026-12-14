import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter_windows/webview_flutter_windows.dart';

import 'game_service_theme.dart';
import 'game_toolbar.dart';
import 'server_settings_dialog.dart';

class WindowsGameWebView extends StatefulWidget {
  const WindowsGameWebView({
    super.key,
    required this.initialUrl,
    required this.onServerChanged,
  });

  final Uri initialUrl;
  final Future<void> Function(Uri) onServerChanged;

  @override
  State<WindowsGameWebView> createState() => _WindowsGameWebViewState();
}

class _WindowsGameWebViewState extends State<WindowsGameWebView> {
  final _controller = WebviewController();
  final _subscriptions = <StreamSubscription<dynamic>>[];
  bool _ready = false;
  bool _canGoBack = false;
  bool _canGoForward = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_initialize());
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      _subscriptions.add(_controller.historyChanged.listen((history) {
        if (!mounted) return;
        setState(() {
          _canGoBack = history.canGoBack;
          _canGoForward = history.canGoForward;
        });
      }));
      _subscriptions.add(_controller.loadingState.listen((state) {
        if (mounted && state == LoadingState.loading && _error != null) {
          setState(() => _error = null);
        }
      }));
      _subscriptions.add(_controller.onLoadError.listen((status) {
        if (mounted && status != WebErrorStatus.operationCanceled) {
          setState(() => _error = '页面加载失败，请检查服务器地址和网络连接。');
        }
      }));

      // Games navigate in the same WebView2 window. Install the shortcut only
      // on top-level game pages, never inside embedded frames or on the portal.
      final script = await rootBundle.loadString('assets/return_home.js');
      if (!mounted) return;
      final home = widget.initialUrl;
      final base = home.path.endsWith('/index.html')
          ? home.resolve('.').path
          : home.path.endsWith('/') ? home.path : '${home.path}/';
      await _controller.addScriptToExecuteOnDocumentCreated('''
        (() => {
          const home = ${jsonEncode(home.toString())};
          const base = ${jsonEncode(base)};
          if (window !== window.top || location.origin !== new URL(home).origin ||
              !location.pathname.startsWith(base)) return;
          const slug = location.pathname.slice(base.length).split('/')[0];
          if (!slug || slug === 'icons' || slug === '_portal') return;
          $script(home, base + slug + '/');
        })();
      ''');
      if (!mounted) return;
      setState(() => _ready = true);
      await _controller.loadUrl(home.toString());
    } on PlatformException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.code == 'environment_creation_failed'
            ? '无法启动 WebView2，请安装或修复 Microsoft Edge WebView2 运行时后重启客户端。'
            : '无法打开游戏库（${error.code}）。';
      });
    }
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    unawaited(_controller.dispose());
    super.dispose();
  }

  Future<void> _showSettings() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ServerSettingsDialog(
        url: widget.initialUrl,
        onSave: widget.onServerChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_ready) Webview(_controller),
          if (!_ready && _error == null)
            const Center(child: CircularProgressIndicator()),
          if (_error != null)
            ColoredBox(
              color: GameServiceTheme.canvas,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(_error!, textAlign: TextAlign.center),
                ),
              ),
            ),
          if (_ready)
            GameToolbar(
              onBack: _canGoBack ? _controller.goBack : null,
              onForward: _canGoForward ? _controller.goForward : null,
              onRefresh: _controller.reload,
              onSettings: _showSettings,
            ),
        ],
      ),
    );
  }
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'catalog.dart';
import 'scene_page.dart';

void main() {
  final demo = scenes[Uri.base.queryParameters['demo']];
  if (demo != null) {
    demo.launch();
    return;
  }
  runApp(const ApiDemoApp());
}

const _appName = '效果演示';
const _accent = Color(0xffc84437);
const _ink = Color(0xff20232a);
const _secondary = Color(0xff626670);
const _line = Color(0xffe5e5e3);

class ApiDemoApp extends StatelessWidget {
  const ApiDemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: _appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _accent, primary: _accent),
        scaffoldBackgroundColor: const Color(0xfff7f7f5),
      ),
      home: Gallery(load: () => Brief.load(rootBundle)),
    );
  }
}

class Gallery extends StatefulWidget {
  const Gallery({super.key, required this.load});
  final Future<List<Brief>> Function() load;

  @override
  State<Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<Gallery> {
  final _search = TextEditingController();
  final _scroll = ScrollController();
  late Future<List<Brief>> _catalog = widget.load();
  String _filter = '';

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _query(String text) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() => _filter = text.trim().toLowerCase());
  }

  void _open(Brief brief) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/demo/${brief.id}'),
        builder: (_) => ScenePage(brief),
      ),
    );
  }

  Widget _header(int count, bool narrow) {
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/app_icon.png',
          width: 36,
          height: 36,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 10),
        const Text(
          _appName,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 26,
            color: _ink,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$count 个场景',
          style: const TextStyle(color: _secondary, fontSize: 14),
        ),
      ],
    );
    final search = TextField(
      controller: _search,
      onChanged: _query,
      style: const TextStyle(color: _ink, fontSize: 14),
      decoration: InputDecoration(
        isDense: true,
        hintText: '搜索演示',
        hintStyle: const TextStyle(color: Color(0xff80838b)),
        prefixIcon: const Icon(Icons.search_rounded, size: 21),
        suffixIcon: _search.text.isEmpty
            ? null
            : IconButton(
                tooltip: '清空搜索',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _search.clear();
                  _query('');
                },
              ),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          vertical: 13,
          horizontal: 14,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _accent),
        ),
      ),
    );
    return Padding(
      padding: EdgeInsets.symmetric(vertical: narrow ? 16 : 24),
      child: narrow
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [heading, const SizedBox(height: 14), search],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                heading,
                SizedBox(width: 248, child: search),
              ],
            ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: FutureBuilder<List<Brief>>(
        future: _catalog,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('无法读取演示清单'),
                  TextButton(
                    onPressed: () => setState(() {
                      _catalog = widget.load();
                    }),
                    child: const Text('重新加载'),
                  ),
                ],
              ),
            );
          }
          final all = snapshot.data;
          if (all == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final visible = all
              .where(
                (item) => '${item.title} ${item.id} ${item.description}'
                    .toLowerCase()
                    .contains(_filter),
              )
              .toList();
          return LayoutBuilder(
            builder: (context, box) {
              final narrow = box.maxWidth < 540;
              final gutter = math.max(
                narrow ? 16.0 : 28.0,
                (box.maxWidth - 1480) / 2,
              );
              const gap = 20.0;
              final cols = ((box.maxWidth - 2 * gutter + gap) / 340)
                  .floor()
                  .clamp(1, 4);
              return Padding(
                padding: EdgeInsets.symmetric(horizontal: gutter),
                child: Column(
                  children: [
                    _header(visible.length, narrow),
                    Expanded(
                      child: visible.isEmpty
                          ? Center(
                              child: Text(
                                all.isEmpty ? '暂无演示' : '没有找到匹配的演示',
                                style: const TextStyle(color: _secondary),
                              ),
                            )
                          : ListView.separated(
                              controller: _scroll,
                              padding: const EdgeInsets.only(bottom: 32),
                              itemCount: (visible.length / cols).ceil(),
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: gap),
                              // Let cards grow when fallback fonts load and
                              // change line breaks after the first layout.
                              itemBuilder: (context, row) => Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  for (var i = 0; i < cols; i++) ...[
                                    if (i != 0) const SizedBox(width: gap),
                                    Expanded(
                                      child: row * cols + i >= visible.length
                                          ? const SizedBox()
                                          : _Card(
                                              visible[row * cols + i],
                                              _open,
                                            ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    ),
  );
}

class _Card extends StatefulWidget {
  const _Card(this.brief, this.open);
  final Brief brief;
  final ValueChanged<Brief> open;
  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  bool hovered = false, focused = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.brief;
    final active = hovered || focused;
    final enabled = item.scene != null;
    return Material(
      color: Colors.white,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: active ? _accent : _line,
          width: focused ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: enabled ? () => widget.open(item) : null,
        onHover: (value) => setState(() => hovered = value),
        onFocusChange: (value) => setState(() => focused = value),
        hoverColor: const Color(0x08c84437),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1.6,
              child: Image.asset(
                item.preview,
                fit: BoxFit.cover,
                // Crop legacy window chrome above the subject while
                // keeping left-aligned titles in wider screenshots.
                alignment: const Alignment(-.8, .5),
                excludeFromSemantics: true,
                cacheWidth: 960,
                errorBuilder: (_, _, _) => const ColoredBox(
                  color: Color(0xffededea),
                  child: Center(
                    child: Text('预览图不可用', style: TextStyle(color: _secondary)),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 15, 16, 7),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                  ),
                  if (enabled)
                    Icon(
                      Icons.arrow_outward_rounded,
                      size: 21,
                      color: active ? _accent : _secondary,
                    )
                  else
                    const Text('暂未接入', style: TextStyle(color: _secondary)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 20),
              child: Text(
                item.description,
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: _secondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

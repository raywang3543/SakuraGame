import 'dart:math' as math;

import 'package:flutter/foundation.dart'
    show ValueListenable, defaultTargetPlatform;
import 'package:material_ui/material_ui.dart';

const _swatches = [
  Color(0xffc77d86),
  Color(0xff6c8956),
  Color(0xffbd693b),
  Color(0xff86a0ab),
];
const _ink = Color(0xff6c5c4c);

class Timeline extends StatelessWidget {
  const Timeline({
    super.key,
    required this.active,
    required this.paused,
    required this.onPlay,
    required this.onSelect,
  });
  final ValueListenable<int> active;
  final bool paused;
  final VoidCallback onPlay;
  final ValueChanged<int> onSelect;

  Widget _season(int i, bool selected, bool mobile) {
    final title = '春夏秋冬'[i];
    return Semantics(
      button: true,
      selected: selected,
      label: '切换到$title天',
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: () => onSelect(i),
        hoverColor: const Color(0x75ebdecc),
        child: Ink(
          padding: EdgeInsets.symmetric(horizontal: mobile ? 13 : 12),
          height: mobile ? 43 : 38,
          decoration: ShapeDecoration(
            color: selected ? const Color(0x88ebdecc) : Colors.transparent,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected ? const Color(0xa8d8c4b0) : Colors.transparent,
              ),
            ),
          ),
          child: Row(
            spacing: 7,
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _swatches[i],
                ),
                child: const SizedBox.square(dimension: 7),
              ),
              Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  color: selected ? const Color(0xff4c392a) : _ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context),
        insets = MediaQuery.paddingOf(context);
    final mobile = size.width <= 600;
    final touch =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.android;
    final font = (size.width * .03).clamp(27.0, 39.0);
    final top = math.max(
      insets.top + 16,
      size.height / 2 -
          math.min(size.height * (mobile ? .30 : .42), mobile ? 247.0 : 390.0),
    );
    final bottom = math.max(
      insets.bottom + 15,
      size.height / 2 -
          math.min(size.height * (mobile ? .32 : .44), mobile ? 260.0 : 420.0),
    );
    return Stack(
      children: [
        Positioned(
          top: top,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: Padding(
                padding: EdgeInsets.only(left: font * .21),
                child: Text(
                  '四季小树',
                  style: TextStyle(
                    fontFamily: 'Songti SC',
                    fontFamilyFallback: const ['STSong', 'Noto Serif CJK SC'],
                    fontSize: font,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                    color: const Color(0xff514131),
                    letterSpacing: font * .21,
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: bottom,
          left: 10,
          right: 10,
          child: Column(
            spacing: 11,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1068513a),
                        blurRadius: 13,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Material(
                    color: const Color(0xa1fcf7ee),
                    shape: const StadiumBorder(
                      side: BorderSide(color: Color(0xb3d7c7b3)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(5),
                      child: ValueListenableBuilder<int>(
                        valueListenable: active,
                        builder: (context, selected, _) => Row(
                          spacing: 3,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (int i = 0; i < 4; i++)
                              _season(i, i == selected, mobile),
                            Tooltip(
                              message: paused ? '继续四季循环' : '暂停四季循环',
                              child: InkWell(
                                customBorder: const StadiumBorder(),
                                onTap: onPlay,
                                hoverColor: const Color(0x75ebdecc),
                                child: SizedBox(
                                  width: mobile ? 43 : 37,
                                  height: mobile ? 43 : 38,
                                  child: Icon(
                                    paused
                                        ? Icons.play_arrow_rounded
                                        : Icons.pause_rounded,
                                    size: 17,
                                    color: _ink,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IgnorePointer(
                child: Text(
                  touch ? '滑动旋转 · 双指缩放' : '拖拽旋转 · 滚轮缩放',
                  style: const TextStyle(
                    color: Color(0xff796a59),
                    fontSize: 11,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

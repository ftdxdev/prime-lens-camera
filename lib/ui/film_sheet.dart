// 필름 선택 — 밀착 인화지(contact sheet) 시트 (스펙 5.2).
import 'package:material_ui/material_ui.dart';

import '../core/presets.dart';
import '../data/app_state.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'thumbs.dart';
import 'widgets/fc_controls.dart';

/// 시트를 띄운다. 썸네일 탭 → 선택 후 즉시 닫힘.
Future<void> showFilmSheet(
  BuildContext context, {
  required AppState state,
  required ValueChanged<Preset> onEdit,
  required VoidCallback onNew,
}) {
  final h = MediaQuery.sizeOf(context).height * 0.665;
  final d = FcMotion.of(context, FcMotion.sheet);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: FcColors.surface1,
    barrierColor: FcColors.scrim,
    elevation: 0,
    shape: const RoundedRectangleBorder(),
    showDragHandle: false,
    sheetAnimationStyle: AnimationStyle(
      duration: d,
      reverseDuration: d,
      curve: Curves.linear,
    ),
    builder: (c) => SizedBox(
      height: h,
      child: FilmSheet(
        state: state,
        onSelect: (p) {
          FcHaptics.tick();
          state.select(p.id);
          Navigator.of(c).pop();
        },
        onEdit: (p) {
          Navigator.of(c).pop();
          onEdit(p);
        },
        onNew: () {
          Navigator.of(c).pop();
          onNew();
        },
        onClose: () => Navigator.of(c).pop(),
      ),
    ),
  );
}

class FilmSheet extends StatefulWidget {
  final AppState state;
  final ValueChanged<Preset> onSelect;
  final ValueChanged<Preset> onEdit;
  final VoidCallback onNew;
  final VoidCallback onClose;
  final ThumbCache? cache;
  const FilmSheet({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onEdit,
    required this.onNew,
    required this.onClose,
    this.cache,
  });

  @override
  State<FilmSheet> createState() => _FilmSheetState();
}

class _FilmSheetState extends State<FilmSheet> {
  ThumbCache get cache => widget.cache ?? ThumbCache.instance;

  @override
  void initState() {
    super.initState();
    cache.addListener(_changed);
    final s = widget.state;
    cache.ensure(s.recent.isNotEmpty ? s.recent.first : null, s.allPresets);
  }

  @override
  void dispose() {
    cache.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: widget.state, builder: (c, _) => _build(c));

  Widget _build(BuildContext context) {
    final s = widget.state;
    final list = s.allPresets;
    final sel = s.selected;
    final customCount = s.customPresets.length;
    return Container(
      decoration: const BoxDecoration(
        color: FcColors.surface1,
        border: Border(top: BorderSide(color: FcColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          Center(child: Container(width: 24, height: 3, color: FcColors.line2)),
          SizedBox(
            height: 44,
            child: Row(
              children: [
                const SizedBox(width: 16),
                Semantics(
                  header: true,
                  child: const Text('필름 선택', style: FcText.title),
                ),
                const SizedBox(width: 8),
                Text(
                  '기본 ${kBuiltInPresets.length} · 내 필터 $customCount',
                  style: FcText.readout.copyWith(fontSize: 11),
                ),
                const Spacer(),
                FcIconButton(
                  FcIconData.tune,
                  onTap: () => widget.onEdit(sel),
                  label: '필터 편집',
                ),
                FcIconButton(
                  FcIconData.close,
                  onTap: widget.onClose,
                  label: '닫기',
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SizedBox(
              height: 24,
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: sel.name,
                      style: FcText.caption.copyWith(
                        color: FcColors.signal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    TextSpan(
                      text: sel.description.isEmpty
                          ? ''
                          : ' — ${sel.description}',
                      style: FcText.caption.copyWith(color: FcColors.mute),
                    ),
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(height: 4),
          const Divider(height: 1, thickness: 1, color: FcColors.line),
          Expanded(
            child: ScrollConfiguration(
              behavior: const _NoGlow(),
              child: LayoutBuilder(
                builder: (context, c) {
                  const gap = 6.0;
                  final cellW = (c.maxWidth - 32 - gap * 3) / 4;
                  final thumbH = cellW * 4 / 3;
                  return GridView.builder(
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: gap,
                      mainAxisSpacing: 0,
                      childAspectRatio: cellW / (thumbH + 34),
                    ),
                    itemCount: list.length + 1,
                    itemBuilder: (context, i) {
                      if (i == list.length) return _newCell(thumbH);
                      final p = list[i];
                      return _cell(i + 1, p, p.id == sel.id, thumbH);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cell(int n, Preset p, bool selected, double thumbH) {
    final im = cache.imageFor(p);
    final no = n.toString().padLeft(2, '0');
    return Semantics(
      button: true,
      selected: selected,
      label: '$no ${p.name}',
      hint: '두 번 탭하여 선택, 길게 눌러 편집',
      excludeSemantics: true,
      onTap: () => widget.onSelect(p),
      onLongPress: () => widget.onEdit(p),
      child: GestureDetector(
        key: ValueKey('film_${p.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelect(p),
        onLongPress: () {
          FcHaptics.medium();
          widget.onEdit(p);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: thumbH,
              child: Stack(
                clipBehavior: Clip.none,
                fit: StackFit.expand,
                children: [
                  Container(
                    color: FcColors.surface2,
                    child: im == null
                        ? null
                        : RawImage(image: im, fit: BoxFit.cover),
                  ),
                  if (selected)
                    Positioned(
                      left: -5,
                      top: -5,
                      right: -5,
                      bottom: -5,
                      child: IgnorePointer(
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: FcColors.signal,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Text(
                  no,
                  style: FcText.engrave.copyWith(
                    color: selected ? FcColors.signal : FcColors.dim,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FcText.caption.copyWith(
                      color: selected ? FcColors.signal : FcColors.ink,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                if (!p.builtIn) const FcMineTag(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _newCell(double thumbH) {
    return Semantics(
      button: true,
      label: '새 필터',
      excludeSemantics: true,
      onTap: widget.onNew,
      child: GestureDetector(
        key: const ValueKey('film_new'),
        behavior: HitTestBehavior.opaque,
        onTap: widget.onNew,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: thumbH,
              child: CustomPaint(
                painter: _DashedRect(),
                child: const Center(
                  child: FcIcon(FcIconData.add, size: 22, color: FcColors.mute),
                ),
              ),
            ),
            const SizedBox(height: 7),
            Text(
              '+ 새 필터',
              style: FcText.caption.copyWith(color: FcColors.mute),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoGlow extends ScrollBehavior {
  const _NoGlow();
  @override
  Widget buildOverscrollIndicator(
    BuildContext c,
    Widget child,
    ScrollableDetails d,
  ) => child;
  @override
  Widget buildScrollbar(BuildContext c, Widget child, ScrollableDetails d) =>
      child;
}

class _DashedRect extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = FcColors.line2
      ..strokeWidth = 1;
    const dash = 3.0, gap = 3.0;
    void hline(double y) {
      for (double x = 0; x < size.width; x += dash + gap) {
        canvas.drawLine(
          Offset(x, y),
          Offset((x + dash).clamp(0, size.width), y),
          p,
        );
      }
    }

    void vline(double x) {
      for (double y = 0; y < size.height; y += dash + gap) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, (y + dash).clamp(0, size.height)),
          p,
        );
      }
    }

    hline(0.5);
    hline(size.height - 0.5);
    vline(0.5);
    vline(size.width - 0.5);
  }

  @override
  bool shouldRepaint(_DashedRect old) => false;
}

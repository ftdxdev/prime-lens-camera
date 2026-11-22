// 필름 선택 — 밀착 인화지(contact sheet) 시트 (스펙 5.2).
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../core/presets.dart';
import '../data/app_state.dart';
import '../l10n/l10n.dart';
import 'samples.dart';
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
  ValueChanged<Preset>? onLocked,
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
        onLocked: onLocked == null
            ? null
            : (p) {
                Navigator.of(c).pop();
                onLocked(p);
              },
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

  /// 잠긴(Pro) 필름을 눌렀을 때. 잠긴 칸도 샘플은 그대로 보여주고 자물쇠만 단다.
  final ValueChanged<Preset>? onLocked;

  /// 처음 보여줄 장면 (null 이면 이번 실행에서 마지막으로 본 장면, 기본 거리).
  final SampleScene? initialScene;
  const FilmSheet({
    super.key,
    required this.state,
    required this.onSelect,
    required this.onEdit,
    required this.onNew,
    required this.onClose,
    this.cache,
    this.initialScene,
    this.onLocked,
  });

  /// 이번 실행 동안 마지막으로 고른 장면 (시트를 다시 열어도 유지).
  static SampleScene lastScene = SampleScene.street;

  @override
  State<FilmSheet> createState() => _FilmSheetState();
}

class _FilmSheetState extends State<FilmSheet> {
  ThumbCache get cache => widget.cache ?? ThumbCache.instance;
  late SampleScene _scene = widget.initialScene ?? FilmSheet.lastScene;

  String? get _recent =>
      widget.state.recent.isNotEmpty ? widget.state.recent.first : null;
  bool get _hasMine => _recent != null || cache.demoSource != null;

  @override
  void initState() {
    super.initState();
    cache.addListener(_changed);
    if (_scene == SampleScene.mine && !_hasMine) _scene = SampleScene.street;
    _ensure();
  }

  /// 미리 렌더가 없는 칸(커스텀, 또는 내 사진이면 전부)만 계산.
  void _ensure() {
    final all = widget.state.allPresets;
    cache.ensure(
      _recent,
      _scene.isSample
          ? [
              for (final p in all)
                if (_scene.assetFor(p) == null) p,
            ]
          : all,
      scene: _scene,
    );
  }

  void _setScene(SampleScene sc) {
    if (sc == _scene) return;
    if (sc == SampleScene.mine && !_hasMine) return;
    FcHaptics.tick();
    setState(() => _scene = sc);
    FilmSheet.lastScene = sc;
    _ensure();
  }

  /// 좌우 스와이프로 장면 순환 (내 사진은 있을 때만).
  void _cycleScene(int dir) {
    final order = [...SampleScene.samples, if (_hasMine) SampleScene.mine];
    final i = math.max(0, order.indexOf(_scene));
    _setScene(order[(i + dir) % order.length]);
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
    final l = l10n(context);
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
                  child: Text(l.filmSelect, style: FcText.title),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l.filmCounts(kBuiltInPresets.length, customCount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FcText.readout.copyWith(fontSize: 11),
                  ),
                ),
                FcIconButton(
                  FcIconData.close,
                  onTap: widget.onClose,
                  label: l.close,
                ),
                const SizedBox(width: 4),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: SizedBox(
              height: 48,
              child: Row(
                children: [
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: presetName(l, sel),
                            style: FcText.caption.copyWith(
                              color: FcColors.signal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          TextSpan(
                            text: presetDescription(l, sel).isEmpty
                                ? ''
                                : ' — ${presetDescription(l, sel)}',
                            style: FcText.caption.copyWith(color: FcColors.mute),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onEdit(sel),
                    child: Text(l.editThisFilm),
                  ),
                ],
              ),
            ),
          ),
          _sceneBar(l),
          const SizedBox(height: 4),
          const Divider(height: 1, thickness: 1, color: FcColors.line),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() < 200) return;
                _cycleScene(v < 0 ? 1 : -1);
              },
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
                        return _cell(i + 1, p, p.id == sel.id, thumbH, l);
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 장면 선택: `거리 · 풍경 · 음식 · 사람 | 내 사진`. 썸네일 좌우 스와이프로도 바뀜.
  Widget _sceneBar(L l) {
    Widget chip(SampleScene sc) {
      final on = sc == _scene;
      final enabled = sc != SampleScene.mine || _hasMine;
      return Semantics(
        button: true,
        selected: on,
        enabled: enabled,
        label: l.sceneSem(sc.label(l)),
        hint: l.sceneHint,
        excludeSemantics: true,
        onTap: enabled ? () => _setScene(sc) : null,
        child: GestureDetector(
          key: ValueKey('scene_${sc.name}'),
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => _setScene(sc) : null,
          child: Container(
            height: 28,
            margin: const EdgeInsets.only(right: 4),
            padding: const EdgeInsets.symmetric(horizontal: 7),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? FcColors.surface2 : null,
              border: Border.all(
                color: on ? FcColors.signal : FcColors.line2,
                width: 1,
              ),
            ),
            child: Text(
              sc.label(l),
              style: FcText.caption.copyWith(
                color: !enabled
                    ? FcColors.dim
                    : on
                    ? FcColors.ink
                    : FcColors.mute,
                fontWeight: on ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 40,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
        child: Row(
          children: [
            for (final sc in SampleScene.samples) chip(sc),
            Container(
              width: 1,
              height: 16,
              margin: const EdgeInsets.only(left: 4, right: 8),
              color: FcColors.line2,
            ),
            chip(SampleScene.mine),
          ],
        ),
      ),
    );
  }

  Widget _thumb(Preset p) {
    final asset = _scene.assetFor(p);
    if (asset != null) {
      return Image.asset(
        asset,
        key: ValueKey(asset),
        fit: BoxFit.cover,
        gaplessPlayback: true,
        filterQuality: FilterQuality.medium,
      );
    }
    final key = ThumbCache.keyFor(
      _scene,
      _recent,
      demo: cache.demoSource != null,
    );
    final im = cache.sourceKey == key ? cache.imageFor(p) : null;
    return im == null
        ? const SizedBox.expand()
        : RawImage(image: im, fit: BoxFit.cover);
  }

  Widget _cell(int n, Preset p, bool selected, double thumbH, L l) {
    final no = n.toString().padLeft(2, '0');
    final name = presetName(l, p);
    final locked = widget.state.filmLocked(p);
    void tap() {
      if (locked) {
        FcHaptics.light();
        widget.onLocked?.call(p);
      } else {
        widget.onSelect(p);
      }
    }

    void longPress() {
      if (locked) {
        widget.onLocked?.call(p);
      } else {
        widget.onEdit(p);
      }
    }

    return Semantics(
      button: true,
      selected: selected,
      label: locked ? l.proLockedSem('$no $name') : '$no $name',
      hint: locked ? l.proLockedHint : l.filmCellHint,
      excludeSemantics: true,
      onTap: tap,
      onLongPress: longPress,
      child: GestureDetector(
        key: ValueKey('film_${p.id}'),
        behavior: HitTestBehavior.opaque,
        onTap: tap,
        onLongPress: () {
          FcHaptics.medium();
          longPress();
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
                  Container(color: FcColors.surface2, child: _thumb(p)),
                  if (locked)
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        key: ValueKey('lock_${p.id}'),
                        width: 22,
                        height: 22,
                        color: FcColors.readoutPlate,
                        alignment: Alignment.center,
                        child: const FcIcon(
                          FcIconData.lock,
                          size: 14,
                          color: FcColors.ink,
                        ),
                      ),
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
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FcText.caption.copyWith(
                      color: selected
                          ? FcColors.signal
                          : (locked ? FcColors.mute : FcColors.ink),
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
      label: l10n(context).newFilter,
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
              l10n(context).newFilterCell,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

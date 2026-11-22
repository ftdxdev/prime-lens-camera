// 화각 링 — 렌즈 경통 거리 눈금처럼 생긴 가로 눈금 링 (스펙 5.1-C).
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';

class FocalRing extends StatefulWidget {
  final List<int> values;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool enabled;

  /// 최대 광각 한계에 걸린 값 (숫자 아래 signal 점).
  final int? limitedValue;
  final double spacing;

  /// 잠긴 값 (Pro). 흐리게 + 작은 자물쇠. 그 칸에 멈추면 선택 대신 [onLocked] 를 부르고 되돌아간다.
  final Set<int> lockedValues;
  final ValueChanged<int>? onLocked;

  const FocalRing({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.limitedValue,
    this.spacing = 64,
    this.lockedValues = const {},
    this.onLocked,
  });

  /// 한 번의 드래그로 움직일 수 있는 최대 칸 수.
  static const maxSteps = 2;

  /// 링 높이: 눈금 10–20 · 숫자 중심 34 · 별칭 중심 54.
  static const height = 64.0;

  @override
  State<FocalRing> createState() => FocalRingState();
}

class FocalRingState extends State<FocalRing>
    with SingleTickerProviderStateMixin {
  /// 가운데 인덱스에 걸린 위치 (값 인덱스 단위, 소수 가능).
  late double _pos;
  late final AnimationController _snap;
  Animation<double>? _snapAnim;
  int _dragStart = 0;
  int _lastDetent = 0;
  bool _dragging = false;

  double get position => _pos;

  int get _selIndex => math.max(0, widget.values.indexOf(widget.selected));

  @override
  void initState() {
    super.initState();
    _pos = _selIndex.toDouble();
    _snap = AnimationController(vsync: this)
      ..addListener(() {
        if (_snapAnim != null) setState(() => _pos = _snapAnim!.value);
      });
  }

  @override
  void didUpdateWidget(FocalRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging &&
        oldWidget.selected != widget.selected &&
        (_pos - _selIndex).abs() > 1e-6 &&
        !_snap.isAnimating) {
      _animateTo(_selIndex);
    }
  }

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  void _animateTo(int index) {
    final d = FcMotion.of(context, FcMotion.ringSnap);
    if (d == Duration.zero) {
      setState(() => _pos = index.toDouble());
      return;
    }
    _snapAnim = Tween(
      begin: _pos,
      end: index.toDouble(),
    ).animate(CurvedAnimation(parent: _snap, curve: Curves.easeOut));
    _snap
      ..duration = d
      ..forward(from: 0);
  }

  void _commit(int index) {
    final v = widget.values[index];
    if (widget.lockedValues.contains(v)) {
      // 잠긴 렌즈: 원래 화각으로 돌아가고 안내만 (선택은 바뀌지 않음)
      _animateTo(_selIndex);
      widget.onLocked?.call(v);
      return;
    }
    _animateTo(index);
    if (v != widget.selected) widget.onChanged(v);
  }

  void _onDragStart(DragStartDetails d) {
    _snap.stop();
    _dragging = true;
    _dragStart = _pos.round();
    _lastDetent = _dragStart;
  }

  void _onDragUpdate(DragUpdateDetails d) {
    final n = widget.values.length;
    setState(() {
      _pos = (_pos - d.delta.dx / widget.spacing).clamp(0.0, n - 1.0);
    });
    final detent = _pos.round();
    if (detent != _lastDetent) {
      _lastDetent = detent;
      FcHaptics.tick();
    }
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    // 플링 속도 무시, 시작 값에서 최대 2칸
    final target = _pos
        .round()
        .clamp(_dragStart - FocalRing.maxSteps, _dragStart + FocalRing.maxSteps)
        .clamp(0, widget.values.length - 1);
    _commit(target);
  }

  void _onTapUp(TapUpDetails d, double width) {
    final dx = d.localPosition.dx - width / 2;
    final i = (_pos + dx / widget.spacing).round();
    if (i < 0 || i >= widget.values.length) return;
    FcHaptics.tick();
    _commit(i);
  }

  @override
  Widget build(BuildContext context) {
    final i = _selIndex;
    final vals = widget.values;
    final l = l10n(context);
    String sem(int mm) {
      final a = focalAlias(l, mm);
      final base = a.isEmpty ? l.mmSem(mm) : '${l.mmSem(mm)} $a';
      return widget.lockedValues.contains(mm) ? l.proLockedSem(base) : base;
    }

    return Semantics(
      label: l.focalRing,
      value: sem(widget.selected),
      increasedValue: i + 1 < vals.length ? sem(vals[i + 1]) : null,
      decreasedValue: i > 0 ? sem(vals[i - 1]) : null,
      onIncrease: widget.enabled && i + 1 < vals.length
          ? () => _commit(i + 1)
          : null,
      onDecrease: widget.enabled && i > 0 ? () => _commit(i - 1) : null,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.38,
        child: IgnorePointer(
          ignoring: !widget.enabled,
          child: LayoutBuilder(
            builder: (context, c) {
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down, // 손가락 1:1 (터치 슬롭 포함)
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                onHorizontalDragCancel: () {
                  _dragging = false;
                  _commit(_pos.round().clamp(0, vals.length - 1));
                },
                onTapUp: (d) => _onTapUp(d, c.maxWidth),
                child: ExcludeSemantics(
                  child: CustomPaint(
                    size: Size(c.maxWidth, FocalRing.height),
                    painter: _RingPainter(
                      values: vals,
                      aliases: [
                        for (final v in vals) focalAlias(l, v).toUpperCase(),
                      ],
                      pos: _pos,
                      spacing: widget.spacing,
                      limitedIndex: widget.limitedValue == null
                          ? -1
                          : vals.indexOf(widget.limitedValue!),
                      locked: [
                        for (final v in vals) widget.lockedValues.contains(v),
                      ],
                      textScaler: MediaQuery.textScalerOf(context)
                          .clamp(maxScaleFactor: 1.3),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final List<int> values;
  final List<String> aliases;
  final double pos;
  final double spacing;
  final int limitedIndex;
  final List<bool> locked;
  final TextScaler textScaler;
  _RingPainter({
    required this.locked,
    required this.values,
    required this.aliases,
    required this.pos,
    required this.spacing,
    required this.limitedIndex,
    required this.textScaler,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final sel = pos.round();
    final p = Paint()..strokeWidth = 1;
    // 눈금 (값 사이 작은 눈금 4개)
    final steps = (values.length - 1) * 5;
    for (var k = 0; k <= steps; k++) {
      final x = cx + (k / 5 - pos) * spacing;
      if (x < -2 || x > size.width + 2) continue;
      final major = k % 5 == 0;
      p.color = major
          ? (k ~/ 5 == sel ? FcColors.ink : FcColors.mute)
          : FcColors.line2;
      final xx = x.roundToDouble() + 0.5;
      canvas.drawLine(Offset(xx, 10), Offset(xx, major ? 20 : 15), p);
    }
    // 숫자
    for (var i = 0; i < values.length; i++) {
      final x = cx + (i - pos) * spacing;
      if (x < -spacing || x > size.width + spacing) continue;
      final isLocked = i < locked.length && locked[i];
      var style = i == sel ? FcText.dialValue : FcText.dialTick;
      if (isLocked && i != sel) style = style.copyWith(color: FcColors.dim);
      final tp = TextPainter(
        text: TextSpan(text: '${values[i]}', style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, 34 - tp.height / 2));
      if (isLocked) {
        _paintLock(canvas, Offset(x + tp.width / 2 + 6, 28));
      }
      // 별칭 (각인 스타일, 숫자 아래)
      var aliasHalf = 0.0;
      final alias = i < aliases.length ? aliases[i] : '';
      if (alias.isNotEmpty) {
        final ap = TextPainter(
          text: TextSpan(
            text: alias,
            style: FcText.engrave.copyWith(
              color: i == sel && !isLocked ? FcColors.machined : FcColors.dim,
              letterSpacing: 1.2,
            ),
          ),
          textDirection: TextDirection.ltr,
          textScaler: textScaler,
        )..layout();
        aliasHalf = ap.width / 2;
        ap.paint(canvas, Offset(x - ap.width / 2, 54 - ap.height / 2));
      }
      if (i == limitedIndex) {
        // 최대 광각 한계: 별칭 왼쪽 signal 점 (별칭 없으면 숫자 아래)
        final dot = alias.isEmpty
            ? Offset(x, 54)
            : Offset(x - aliasHalf - 5, 54);
        canvas.drawRect(
          Rect.fromCenter(center: dot, width: 3, height: 3),
          Paint()..color = FcColors.signal,
        );
      }
    }
    // 가운데 고정 인덱스 ▼
    final tri = Path()
      ..moveTo(cx - 5, 2)
      ..lineTo(cx + 5, 2)
      ..lineTo(cx, 8)
      ..close();
    canvas.drawPath(tri, Paint()..color = FcColors.signal);
  }

  /// 7×9dp 각진 자물쇠 (몸통 + 고리). [o] 는 왼쪽 위.
  static void _paintLock(Canvas canvas, Offset o) {
    final p = Paint()
      ..color = FcColors.dim
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawRect(Rect.fromLTWH(o.dx + 0.5, o.dy + 4.5, 6, 4), p);
    final shackle = Path()
      ..moveTo(o.dx + 1.5, o.dy + 4.5)
      ..lineTo(o.dx + 1.5, o.dy + 0.5)
      ..lineTo(o.dx + 5.5, o.dy + 0.5)
      ..lineTo(o.dx + 5.5, o.dy + 4.5);
    canvas.drawPath(shackle, p);
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      !listEquals(o.locked, locked) ||
      o.pos != pos ||
      o.limitedIndex != limitedIndex ||
      o.values != values ||
      !listEquals(o.aliases, aliases);
}

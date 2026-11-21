// 화각 링 — 렌즈 경통 거리 눈금처럼 생긴 가로 눈금 링 (스펙 5.1-C).
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/fc_tokens.dart';

class FocalRing extends StatefulWidget {
  final List<int> values;
  final int selected;
  final ValueChanged<int> onChanged;
  final bool enabled;

  /// 최대 광각 한계에 걸린 값 (숫자 아래 signal 점).
  final int? limitedValue;
  final double spacing;

  const FocalRing({
    super.key,
    required this.values,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
    this.limitedValue,
    this.spacing = 64,
  });

  /// 한 번의 드래그로 움직일 수 있는 최대 칸 수.
  static const maxSteps = 2;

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
    return Semantics(
      label: '화각',
      value: '${widget.selected}밀리미터',
      increasedValue: i + 1 < vals.length ? '${vals[i + 1]}밀리미터' : null,
      decreasedValue: i > 0 ? '${vals[i - 1]}밀리미터' : null,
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
                    size: Size(c.maxWidth, 60),
                    painter: _RingPainter(
                      values: vals,
                      pos: _pos,
                      spacing: widget.spacing,
                      limitedIndex: widget.limitedValue == null
                          ? -1
                          : vals.indexOf(widget.limitedValue!),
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
  final double pos;
  final double spacing;
  final int limitedIndex;
  final TextScaler textScaler;
  _RingPainter({
    required this.values,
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
      canvas.drawLine(Offset(xx, 12), Offset(xx, major ? 22 : 17), p);
    }
    // 숫자
    for (var i = 0; i < values.length; i++) {
      final x = cx + (i - pos) * spacing;
      if (x < -spacing || x > size.width + spacing) continue;
      final style = i == sel ? FcText.dialValue : FcText.dialTick;
      final tp = TextPainter(
        text: TextSpan(text: '${values[i]}', style: style),
        textDirection: TextDirection.ltr,
        textScaler: textScaler,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, 38 - tp.height / 2));
      if (i == limitedIndex) {
        canvas.drawRect(
          Rect.fromCenter(center: Offset(x, 53), width: 2, height: 2),
          Paint()..color = FcColors.signal,
        );
      }
    }
    // 가운데 고정 인덱스 ▼
    final tri = Path()
      ..moveTo(cx - 5, 3)
      ..lineTo(cx + 5, 3)
      ..lineTo(cx, 9)
      ..close();
    canvas.drawPath(tri, Paint()..color = FcColors.signal);
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.pos != pos || o.limitedIndex != limitedIndex || o.values != values;
}

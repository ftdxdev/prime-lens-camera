// 눈금자 슬라이더 (스펙 5.3) — Material Slider 대체. 편집기·설정 공용.
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';

class RulerSlider extends StatefulWidget {
  final String label;
  final double value;
  final double min;
  final double max;

  /// 값 반올림 단위 (기본 0.01).
  final double step;

  /// 햅틱 한 칸 (기본: 범위/20 = 눈금 한 칸).
  final double? hapticStep;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  /// 더블탭 시 되돌릴 값 (시작점 필름의 값).
  final double? resetValue;
  final String Function(double)? format;

  /// 색상(0..360) 눈금이면 기준선 아래 12구간 색 띠.
  final bool hueBand;
  final bool enabled;

  const RulerSlider({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = -1,
    this.max = 1,
    this.step = 0.01,
    this.hapticStep,
    this.onChangeEnd,
    this.resetValue,
    this.format,
    this.hueBand = false,
    this.enabled = true,
  });

  static String signed(double v) {
    if (v.abs() < 0.005) return '0.00';
    return '${v > 0 ? '+' : '−'}${v.abs().toStringAsFixed(2)}';
  }

  @override
  State<RulerSlider> createState() => _RulerSliderState();
}

class _RulerSliderState extends State<RulerSlider> {
  double? _drag; // 드래그 중 내부 값 (반올림 전)

  double get _range => widget.max - widget.min;
  double get _tick => widget.hapticStep ?? _range / 20;

  double _round(double v) =>
      ((v / widget.step).round() * widget.step).clamp(widget.min, widget.max);

  String _text(double v) {
    if (widget.format != null) return widget.format!(v);
    if (widget.min < 0) return RulerSlider.signed(v);
    return v.toStringAsFixed(2);
  }

  void _update(double dx, double width) {
    final prev = _drag ?? widget.value;
    final next = (prev + dx * _range / width).clamp(widget.min, widget.max);
    _drag = next;
    final a = _round(prev), b = _round(next);
    if (a == b) return;
    // 0 을 지나면 lightImpact, 눈금을 지나면 selectionClick
    final zeroInside = widget.min < 0 && widget.max > 0;
    if (zeroInside &&
        ((a < 0 && b >= 0) || (a > 0 && b <= 0) || (a != 0 && b == 0))) {
      FcHaptics.light();
    } else if ((a / _tick).floor() != (b / _tick).floor()) {
      FcHaptics.tick();
    }
    widget.onChanged(b);
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.value;
    final isZero = (widget.min < 0 && v.abs() < 0.005);
    final adjust = _range / 40;
    return Semantics(
      label: widget.label,
      value: _semantic(v),
      increasedValue: _semantic(_round(v + adjust)),
      decreasedValue: _semantic(_round(v - adjust)),
      onIncrease: widget.enabled ? () => _commit(_round(v + adjust)) : null,
      onDecrease: widget.enabled ? () => _commit(_round(v - adjust)) : null,
      child: Opacity(
        opacity: widget.enabled ? 1 : 0.38,
        child: LayoutBuilder(
          builder: (context, c) {
            final rulerW = c.maxWidth - 32;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              dragStartBehavior: DragStartBehavior.down,
              onHorizontalDragStart: widget.enabled
                  ? (_) => _drag = widget.value
                  : null,
              onHorizontalDragUpdate: widget.enabled
                  ? (d) => _update(d.delta.dx, rulerW)
                  : null,
              onHorizontalDragEnd: widget.enabled
                  ? (_) {
                      _drag = null;
                      widget.onChangeEnd?.call(widget.value);
                    }
                  : null,
              onDoubleTap: widget.enabled && widget.resetValue != null
                  ? () {
                      FcHaptics.light();
                      _commit(widget.resetValue!);
                    }
                  : null,
              child: ExcludeSemantics(
                child: Container(
                  constraints: const BoxConstraints(minHeight: 62),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(widget.label, style: FcText.body),
                          ),
                          Text(
                            _text(v),
                            style: FcText.readout13.copyWith(
                              color: isZero ? FcColors.mute : FcColors.ink,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      CustomPaint(
                        size: Size(rulerW, 24),
                        painter: _RulerPainter(
                          t: (v - widget.min) / _range,
                          zeroT: widget.min < 0 && widget.max > 0
                              ? (0 - widget.min) / _range
                              : 0,
                          hueBand: widget.hueBand,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _semantic(double v) {
    final l = l10n(context);
    final t = _text(v)
        .replaceAll('+', '${l.plus} ')
        .replaceAll('−', '${l.minus} ');
    return t;
  }

  void _commit(double v) {
    widget.onChanged(v);
    widget.onChangeEnd?.call(v);
  }
}

class _RulerPainter extends CustomPainter {
  final double t; // 0..1
  final double zeroT;
  final bool hueBand;
  _RulerPainter({required this.t, required this.zeroT, required this.hueBand});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    const base = 20.0;
    final p = Paint()..strokeWidth = 1;
    // 기준선
    p.color = FcColors.line;
    canvas.drawLine(const Offset(0, base + 0.5), Offset(w, base + 0.5), p);
    // 눈금 21개
    final zeroIdx = (zeroT * 20).round();
    for (var i = 0; i <= 20; i++) {
      final x = (i / 20 * (w - 1)).roundToDouble() + 0.5;
      double h;
      if (i == zeroIdx) {
        p.color = FcColors.ink;
        h = 14;
      } else if (i % 5 == 0) {
        p.color = FcColors.dim;
        h = 9;
      } else {
        p.color = FcColors.line2;
        h = 5;
      }
      canvas.drawLine(Offset(x, base - h), Offset(x, base), p);
    }
    if (hueBand) {
      for (var k = 0; k < 12; k++) {
        final c = HSVColor.fromAHSV(1, k * 30.0 + 15, 0.6, 0.85).toColor();
        canvas.drawRect(
          Rect.fromLTWH(w * k / 12, base + 1.5, w / 12, 2),
          Paint()..color = c,
        );
      }
    }
    final px = t.clamp(0.0, 1.0) * (w - 2) + 1;
    final zx = zeroT * (w - 2) + 1;
    final sig = Paint()..color = FcColors.signal;
    // 채움: 0 에서 현재 값까지 기준선 위 2.5dp
    canvas.drawRect(
      Rect.fromLTRB(px < zx ? px : zx, base - 2.5, px < zx ? zx : px, base),
      sig,
    );
    // 포인터: 2×18 막대 + 9×5.5 아래 방향 삼각형
    canvas.drawRect(Rect.fromLTWH(px - 1, base - 18, 2, 18), sig);
    final tri = Path()
      ..moveTo(px - 4.5, base - 18 - 5.5)
      ..lineTo(px + 4.5, base - 18 - 5.5)
      ..lineTo(px, base - 18)
      ..close();
    canvas.drawPath(tri, sig);
  }

  @override
  bool shouldRepaint(_RulerPainter o) =>
      o.t != t || o.zeroT != zeroT || o.hueBand != hueBand;
}

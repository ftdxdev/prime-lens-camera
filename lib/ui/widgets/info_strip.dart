// 정보 스트립 — 뷰파인더 아래 LCD 한 줄 (스펙 5.1-B).
import 'package:material_ui/material_ui.dart';

import '../../core/focal.dart';
import '../../data/app_state.dart';
import '../theme/fc_tokens.dart';

class InfoStrip extends StatefulWidget {
  final int target;
  final ZoomPlan? plan;
  final bool front;
  final int processing;
  final bool failed;
  final int shotsToday;
  final Color? background;

  const InfoStrip({
    super.key,
    required this.target,
    required this.plan,
    this.front = false,
    this.processing = 0,
    this.failed = false,
    this.shotsToday = 0,
    this.background,
  });

  /// 렌즈·배율 표기: `광각 ×1.5`, 배율 1.0 이면 `광각 광학`.
  static String lensText(ZoomPlan? plan) {
    if (plan == null) return '';
    final l = plan.lens;
    if (l == null) {
      return plan.zoom > 1.001 || plan.zoom < 0.999
          ? '줌 ×${plan.zoom.toStringAsFixed(1)}'
          : '광학';
    }
    final dig = plan.digital;
    return dig <= 1.049
        ? '${l.kind.label} 광학'
        : '${l.kind.label} ×${dig.toStringAsFixed(1)}';
  }

  /// TalkBack 한 줄.
  static String semanticsText(int target, ZoomPlan? plan, bool front) {
    if (front) return '전면 카메라';
    final eff = plan?.effectiveFocal.round() ?? target;
    final parts = <String>['$eff밀리미터'];
    final l = plan?.lens;
    if (l != null) {
      parts.add(
        plan!.digital <= 1.049
            ? '${l.kind.label} 렌즈 광학'
            : '${l.kind.label} 렌즈 ${plan.digital.toStringAsFixed(1)}배',
      );
    }
    if (plan?.limitedWide ?? false) parts.add('최대 광각');
    if ((plan?.cropFactor ?? 1) > 1.001) {
      parts.add('크롭 ${plan!.cropFactor.toStringAsFixed(2)}배');
    }
    return parts.join(', ');
  }

  @override
  State<InfoStrip> createState() => _InfoStripState();
}

class _InfoStripState extends State<InfoStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );

  @override
  void initState() {
    super.initState();
    _syncBlink();
  }

  @override
  void didUpdateWidget(InfoStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBlink();
  }

  void _syncBlink() {
    if (widget.processing > 0) {
      if (!_blink.isAnimating) _blink.repeat();
    } else {
      _blink.stop();
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final plan = w.plan;
    final eff = plan?.effectiveFocal.round() ?? w.target;
    final left = <Widget>[];
    if (w.failed) {
      left.add(
        Text('저장 실패', style: FcText.caption.copyWith(color: FcColors.signal)),
      );
    } else if (w.front) {
      left.add(Text('전면', style: FcText.readout));
    } else {
      if (eff != w.target) {
        left.add(
          Text(
            '${w.target}',
            style: FcText.readoutL.copyWith(color: FcColors.mute),
          ),
        );
        left.add(Text('→$eff', style: FcText.readoutL));
      } else {
        left.add(Text('$eff', style: FcText.readoutL));
      }
      left.add(const SizedBox(width: 4));
      left.add(const Text('mm', style: FcText.unit));
      final lt = InfoStrip.lensText(plan);
      if (lt.isNotEmpty) {
        left.add(const SizedBox(width: 12));
        left.add(Text(lt, style: FcText.readout));
      }
      if (plan?.limitedWide ?? false) {
        left.add(const SizedBox(width: 10));
        left.add(
          Text('최대 광각', style: FcText.caption.copyWith(color: FcColors.mute)),
        );
      }
      if ((plan?.cropFactor ?? 1) > 1.001) {
        left.add(const SizedBox(width: 10));
        left.add(
          Text(
            '크롭 ×${plan!.cropFactor.toStringAsFixed(2)}',
            style: FcText.readout.copyWith(color: FcColors.signal),
          ),
        );
      }
    }
    final noAnim = MediaQuery.maybeDisableAnimationsOf(context) == true;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
      child: Container(
        height: 32,
        color: w.background,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                liveRegion: true,
                label: InfoStrip.semanticsText(w.target, plan, w.front),
                excludeSemantics: true,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: left,
                  ),
                ),
              ),
            ),
            if (w.processing > 0)
              AnimatedBuilder(
                animation: _blink,
                builder: (_, child) => Opacity(
                  opacity: noAnim || _blink.value < 0.5 ? 1 : 0.4,
                  child: child,
                ),
                child: Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Text(
                    '현상 중 ${w.processing}',
                    style: FcText.caption.copyWith(color: FcColors.mute),
                  ),
                ),
              ),
            Semantics(
              label: '오늘 ${w.shotsToday}장 촬영',
              excludeSemantics: true,
              child: Row(
                children: [
                  Text(
                    'No.',
                    style: FcText.engrave.copyWith(
                      color: FcColors.mute,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border.all(color: FcColors.line2),
                    ),
                    child: Text(
                      AppState.counterText(w.shotsToday),
                      style: FcText.readout13.copyWith(height: 1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

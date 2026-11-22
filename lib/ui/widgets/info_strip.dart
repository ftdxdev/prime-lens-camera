// 정보 스트립 — 뷰파인더 아래 LCD 한 줄 (스펙 5.1-B).
import 'package:material_ui/material_ui.dart';

import '../../core/focal.dart';
import '../../data/app_state.dart';
import '../../l10n/l10n.dart';
import '../theme/fc_icons.dart';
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
  static String lensText(ZoomPlan? plan, [L? l]) {
    l ??= koL;
    if (plan == null) return '';
    final lens = plan.lens;
    if (lens == null) {
      return plan.zoom > 1.001 || plan.zoom < 0.999
          ? l.zoomX(plan.zoom.toStringAsFixed(1))
          : l.optical;
    }
    final k = lensKindLabel(l, lens.kind);
    final dig = plan.digital;
    return dig <= 1.049 ? '$k ${l.optical}' : '$k ×${dig.toStringAsFixed(1)}';
  }

  /// TalkBack 한 줄.
  static String semanticsText(int target, ZoomPlan? plan, bool front, [L? l]) {
    l ??= koL;
    if (front) return l.frontCameraSem;
    final eff = plan?.effectiveFocal.round() ?? target;
    final alias = focalAlias(l, target);
    final parts = <String>[
      alias.isEmpty ? l.mmSem(eff) : '${l.mmSem(eff)} $alias',
    ];
    final lens = plan?.lens;
    if (lens != null) {
      final k = lensKindLabel(l, lens.kind);
      parts.add(
        plan!.digital <= 1.049
            ? l.lensOpticalSem(k)
            : l.lensDigitalSem(k, plan.digital.toStringAsFixed(1)),
      );
    }
    if (plan?.limitedWide ?? false) parts.add(l.maxWide);
    if ((plan?.cropFactor ?? 1) > 1.001) {
      parts.add(l.cropSem(plan!.cropFactor.toStringAsFixed(2)));
    }
    return parts.join(', ');
  }

  @override
  State<InfoStrip> createState() => _InfoStripState();
}

class _InfoStripState extends State<InfoStrip>
    with SingleTickerProviderStateMixin {
  bool _showDetails = false;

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
    final l = l10n(context);
    final plan = w.plan;
    final eff = plan?.effectiveFocal.round() ?? w.target;
    final left = <Widget>[];
    if (w.failed) {
      left.add(
        Text(
          l.saveFailed,
          style: FcText.caption.copyWith(color: FcColors.signal),
        ),
      );
    } else if (w.front) {
      left.add(Text(l.front, style: FcText.readout));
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
      final alias = focalAlias(l, w.target);
      if (alias.isNotEmpty) {
        left.add(const SizedBox(width: 6));
        left.add(
          Text(
            alias.toUpperCase(),
            style: FcText.engrave.copyWith(
              color: FcColors.mute,
              letterSpacing: 1.2,
            ),
          ),
        );
      }
      final lt = InfoStrip.lensText(plan, l);
      if (_showDetails && lt.isNotEmpty) {
        left.add(const SizedBox(width: 12));
        left.add(Text(lt, style: FcText.readout));
      }
      if (plan?.limitedWide ?? false) {
        left.add(const SizedBox(width: 10));
        left.add(
          Text(l.maxWide, style: FcText.caption.copyWith(color: FcColors.mute)),
        );
      }
      if ((plan?.cropFactor ?? 1) > 1.001) {
        left.add(const SizedBox(width: 10));
        left.add(
          Text(
            _showDetails ? l.cropX(plan!.cropFactor.toStringAsFixed(2)) : l.cropMode,
            style: FcText.readout.copyWith(color: FcColors.signal),
          ),
        );
      }
    }
    final interactive = !w.front && !w.failed && plan != null;
    void toggleDetails() => setState(() => _showDetails = !_showDetails);
    if (interactive) {
      left.add(
        FcIcon(
          _showDetails ? FcIconData.expandLess : FcIconData.expandMore,
          size: 16,
          color: FcColors.mute,
        ),
      );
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
                button: interactive,
                onTap: interactive ? toggleDetails : null,
                label: w.failed ? l.saveFailed : InfoStrip.semanticsText(w.target, plan, w.front, l),
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: interactive ? toggleDetails : null,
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
                    l.developing(w.processing),
                    style: FcText.caption.copyWith(color: FcColors.mute),
                  ),
                ),
              ),
            Semantics(
              label: l.shotsTodaySem(w.shotsToday),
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

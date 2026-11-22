// 기계식 셔터 버튼 (스펙 5.1-E): 링 74 / 원판 62 / 가공선 48, 눌림 58.
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';

class ShutterButton extends StatefulWidget {
  /// 손을 뗀 순간(발사). 햅틱·소리·블랙아웃은 호출 쪽에서.
  final VoidCallback onFire;
  final bool busy;
  const ShutterButton({super.key, required this.onFire, this.busy = false});

  @override
  State<ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<ShutterButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final busy = widget.busy;
    final dur = _down
        ? FcMotion.of(context, FcMotion.shutterDown)
        : FcMotion.of(context, FcMotion.shutterUp);
    final disc = _down ? 58.0 : 62.0;
    final discColor = _down ? FcColors.machined : FcColors.ink;
    return Semantics(
      button: true,
      enabled: !busy,
      label: l10n(context).shutter,
      excludeSemantics: true,
      onTap: busy ? null : widget.onFire,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: busy
            ? null
            : (_) {
                FcHaptics.light();
                setState(() => _down = true);
              },
        onTapUp: busy
            ? null
            : (_) {
                setState(() => _down = false);
                widget.onFire();
              },
        onTapCancel: () => setState(() => _down = false),
        child: SizedBox(
          width: 80,
          height: 80,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FcColors.ink.withValues(alpha: 0.55),
                    width: 2,
                  ),
                ),
              ),
              AnimatedContainer(
                duration: dur,
                curve: Curves.linear,
                width: disc,
                height: disc,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy ? FcColors.ink.withValues(alpha: 0.5) : discColor,
                ),
              ),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: FcColors.machined, width: 1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// 공용 조작 부품: 눌림 배경 아이콘 버튼, 사각 토글, 정보 띠, 테두리 버튼.
import 'package:material_ui/material_ui.dart';

import '../theme/fc_icons.dart';
import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';

/// 48×48 히트 영역, 눌림 시 `surface2` 배경(0ms on / 80ms off), 리플 없음.
class FcPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double width;
  final double height;
  final String? semanticLabel;
  final String? semanticValue;
  final String? semanticHint;
  final bool? toggled;
  const FcPress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.width = 48,
    this.height = 48,
    this.semanticLabel,
    this.semanticValue,
    this.semanticHint,
    this.toggled,
  });

  @override
  State<FcPress> createState() => _FcPressState();
}

class _FcPressState extends State<FcPress> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null || widget.onLongPress != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      value: widget.semanticValue,
      hint: widget.semanticHint,
      toggled: widget.toggled,
      excludeSemantics: widget.semanticLabel != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: AnimatedContainer(
          duration: _down ? Duration.zero : FcMotion.toggle,
          width: widget.width,
          height: widget.height,
          color: _down ? FcColors.surface2 : const Color(0x00171716),
          alignment: Alignment.center,
          child: Opacity(opacity: enabled ? 1 : 0.38, child: widget.child),
        ),
      ),
    );
  }
}

class FcIconButton extends StatelessWidget {
  final FcIconData icon;
  final VoidCallback? onTap;
  final String label;
  final double size;
  final Color color;
  const FcIconButton(
    this.icon, {
    super.key,
    required this.onTap,
    required this.label,
    this.size = 20,
    this.color = FcColors.ink,
  });

  @override
  Widget build(BuildContext context) => FcPress(
    onTap: onTap,
    semanticLabel: label,
    child: FcIcon(icon, size: size, color: color),
  );
}

/// 사각 토글 44×24 (히트 48), 반경 2 (스펙 5.5).
class FcSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;
  const FcSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final d = FcMotion.of(context, FcMotion.toggle);
    return Semantics(
      label: label,
      toggled: value,
      enabled: onChanged != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onChanged == null
            ? null
            : () {
                FcHaptics.light();
                onChanged!(!value);
              },
        child: SizedBox(
          width: 52,
          height: 48,
          child: Center(
            child: Opacity(
              opacity: onChanged == null ? 0.38 : 1,
              child: AnimatedContainer(
                duration: d,
                curve: Curves.linear,
                width: 44,
                height: 24,
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(2),
                  border: Border.all(
                    color: value ? FcColors.signal : FcColors.line2,
                  ),
                ),
                child: AnimatedAlign(
                  duration: d,
                  curve: Curves.linear,
                  alignment: value
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: value ? FcColors.ink : FcColors.mute,
                      borderRadius: BorderRadius.circular(1),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 테두리 사각 텍스트 버튼 (높이 40, 반경 2, 1dp line2).
class FcOutlineButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const FcOutlineButton(this.text, {super.key, this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(2),
            border: Border.all(color: FcColors.line2),
          ),
          child: Text(text, style: FcText.body),
        ),
      ),
    ),
  );
}

/// '내' 태그 (Mono 9, 1dp line2 박스).
class FcMineTag extends StatelessWidget {
  final Color color;
  const FcMineTag({super.key, this.color = FcColors.mute});
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(left: 4),
    padding: const EdgeInsets.symmetric(horizontal: 2),
    decoration: BoxDecoration(border: Border.all(color: FcColors.line2)),
    child: Text(
      l10n(context).mineTag,
      style: TextStyle(
        fontFamily: FcText.sans,
        fontSize: 9,
        height: 12 / 9,
        color: color,
      ),
    ),
  );
}

/// SnackBar 대신 화면 위쪽 32dp 정보 띠 (surface2, caption) — 1.5초.
class FcInfoBand {
  static OverlayEntry? _entry;

  static void show(
    BuildContext context,
    String text, {
    Duration duration = const Duration(milliseconds: 1500),
    double top = 72,
  }) {
    _entry?.remove();
    final overlay = Overlay.of(context);
    final entry = OverlayEntry(
      builder: (c) => Positioned(
        left: 0,
        right: 0,
        top: MediaQuery.paddingOf(c).top + top,
        child: Semantics(
          liveRegion: true,
          child: Container(
            height: 32,
            color: FcColors.surface2,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              text,
              style: FcText.caption.copyWith(decoration: TextDecoration.none),
            ),
          ),
        ),
      ),
    );
    _entry = entry;
    overlay.insert(entry);
    Future.delayed(duration, () {
      if (_entry == entry) {
        entry.remove();
        _entry = null;
      }
    });
  }
}

/// 확인 다이얼로그 (5.6): 반경 2, 테두리 line, 그림자 없음, 폭 = 화면 − 48.
Future<bool> fcConfirm(
  BuildContext context, {
  required String title,
  String? body,
  required String ok,
  bool destructive = true,
}) async {
  final r = await showDialog<bool>(
    context: context,
    barrierColor: FcColors.scrim,
    builder: (c) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 8, 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: FcText.title),
            if (body != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 12),
                child: Text(
                  body,
                  style: FcText.body.copyWith(color: FcColors.mute),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(l10n(c).cancel),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(
                    ok,
                    style: FcText.body.copyWith(
                      color: destructive ? FcColors.signal : FcColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  return r ?? false;
}

// 같은 라우트 안의 하단 시트. showModalBottomSheet 는 새 라우트 위에
// 스크림을 올리는데, Android 에서 CameraPreview(Texture)를 ColorFiltered 로
// 감싼 뷰파인더가 검정/노이즈만 남는 일이 있다. 시트를 카메라 화면 Stack 에
// 직접 올리면 프리뷰(필름 룩 포함)가 뒤에서 계속 보인다.
import 'package:material_ui/material_ui.dart';

import '../theme/fc_tokens.dart';

class InRouteBottomSheet extends StatefulWidget {
  final Widget child;
  final VoidCallback onDismiss;
  final double? height;
  const InRouteBottomSheet({
    super.key,
    required this.child,
    required this.onDismiss,
    this.height,
  });

  @override
  State<InRouteBottomSheet> createState() => _InRouteBottomSheetState();
}

class _InRouteBottomSheetState extends State<InRouteBottomSheet>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final Animation<double> _t;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: FcMotion.sheet,
      reverseDuration: FcMotion.sheet,
    );
    _t = CurvedAnimation(parent: _c, curve: Curves.linear);
    _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _dismiss() async {
    if (!_c.isAnimating) {
      await _c.reverse();
    }
    if (mounted) widget.onDismiss();
  }

  @override
  Widget build(BuildContext context) {
    final h = widget.height;
    return AnimatedBuilder(
      animation: _t,
      builder: (context, _) {
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _dismiss,
                child: ColoredBox(
                  color: FcColors.scrim.withValues(
                    alpha: FcColors.scrim.a * _t.value,
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 1),
                  end: Offset.zero,
                ).animate(_t),
                child: h == null
                    ? widget.child
                    : SizedBox(
                        height: h,
                        width: double.infinity,
                        child: widget.child,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }
}

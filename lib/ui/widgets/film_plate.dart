// 필름 플레이트 (스펙 5.1-D): 카메라 뒤판의 필름 메모 홀더.
import 'package:material_ui/material_ui.dart';

import '../theme/fc_icons.dart';
import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';
import 'fc_controls.dart';

class FilmPlate extends StatelessWidget {
  final String name;
  final bool mine;
  final VoidCallback onOpen;
  final VoidCallback onEdit;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const FilmPlate({
    super.key,
    required this.name,
    required this.mine,
    required this.onOpen,
    required this.onEdit,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final l = l10n(context);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FcIconButton(
              FcIconData.chevronLeft,
              onTap: onPrev,
              label: l.prevFilm,
            ),
            const SizedBox(width: 16),
            Semantics(
              button: true,
              label: l.filmLabel(name),
              hint: l.filmPlateHint,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onOpen,
                onLongPress: () {
                  FcHaptics.medium();
                  onEdit();
                },
                child: SizedBox(
                  width: 216,
                  height: 48,
                  child: Center(
                    child: Container(
                      width: 216,
                      height: 40,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: FcColors.line2),
                      ),
                      padding: const EdgeInsets.only(left: 12, right: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            child: Text(
                              'FILM',
                              style: FcText.engrave.copyWith(
                                color: FcColors.mute,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    name,
                                    style: FcText.bodyStrong,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                if (mine) const FcMineTag(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 26),
                          const FcIcon(
                            FcIconData.expandLess,
                            size: 18,
                            color: FcColors.mute,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            FcIconButton(
              FcIconData.chevronRight,
              onTap: onNext,
              label: l.nextFilm,
            ),
          ],
        ),
      ),
    );
  }
}

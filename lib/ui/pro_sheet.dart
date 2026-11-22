// Pro 안내 시트 (1회 구매). 필름 선택 시트와 같은 '밀착 인화지' 문법:
// 반경 0, 1dp 헤어라인, Mono 표, 신호색은 '왜 열렸는지' 한 줄에만.
// 하지 않는 것: 자동으로 띄우기, 카운트다운·할인 연출, 닫기 숨기기, 반복 알림.
// 사용자가 잠긴 화각·필름·편집기를 직접 눌렀을 때와 설정에서만 열린다.
import 'package:material_ui/material_ui.dart';

import '../core/presets.dart';
import '../core/pro.dart';
import '../data/app_state.dart';
import '../data/pro_service.dart';
import '../l10n/l10n.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'widgets/fc_controls.dart';

/// 시트가 열린 이유 (맨 위 한 줄).
sealed class ProReason {
  const ProReason();
  String text(L l);
}

class ProReasonLens extends ProReason {
  final int mm;
  const ProReasonLens(this.mm);
  @override
  String text(L l) => l.proReasonLens(focalAlias(l, mm), mm);
}

class ProReasonFilm extends ProReason {
  final Preset preset;
  const ProReasonFilm(this.preset);
  @override
  String text(L l) => l.proReasonFilm(presetName(l, preset));
}

class ProReasonEditor extends ProReason {
  const ProReasonEditor();
  @override
  String text(L l) => l.proReasonEditor;
}

Future<void> showProSheet(
  BuildContext context, {
  required AppState state,
  ProReason? reason,
}) {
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
    builder: (c) => ProSheet(
      state: state,
      reason: reason,
      onClose: () => Navigator.of(c).pop(),
    ),
  );
}

class ProSheet extends StatefulWidget {
  final AppState state;
  final ProReason? reason;
  final VoidCallback onClose;
  const ProSheet({
    super.key,
    required this.state,
    this.reason,
    required this.onClose,
  });

  @override
  State<ProSheet> createState() => _ProSheetState();
}

class _ProSheetState extends State<ProSheet> {
  ProService get pro => widget.state.pro;
  String? _notice;
  late final bool _wasPro;

  @override
  void initState() {
    super.initState();
    _wasPro = pro.isPro; // 열 때 이미 Pro 였는지 (방금 산 경우 문구가 다름)
  }

  Future<void> _restore(L l) async {
    FcHaptics.light();
    final r = await pro.restore();
    if (!mounted) return;
    setState(
      () => _notice = switch (r) {
        RestoreResult.restored => l.proRestored,
        RestoreResult.nothingFound => l.proNothingToRestore,
        RestoreResult.failed => l.proRestoreFailed,
      },
    );
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: pro, builder: (c, _) => _build(c));

  Widget _build(BuildContext context) {
    final l = l10n(context);
    final isPro = pro.isPro;
    final films = ProGate.proFilms;
    return Container(
      decoration: const BoxDecoration(
        color: FcColors.surface1,
        border: Border(top: BorderSide(color: FcColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 8),
            Center(
              child: Container(width: 24, height: 3, color: FcColors.line2),
            ),
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Text(
                    l.brandEngrave,
                    style: FcText.engrave.copyWith(
                      color: FcColors.dim,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    header: true,
                    child: Text('Pro', style: FcText.title),
                  ),
                  const Spacer(),
                  FcIconButton(
                    FcIconData.close,
                    onTap: widget.onClose,
                    label: l.close,
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
            if (widget.reason != null && !isPro)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Row(
                  children: [
                    const FcIcon(
                      FcIconData.lock,
                      size: 14,
                      color: FcColors.signal,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        widget.reason!.text(l),
                        style: FcText.caption.copyWith(
                          color: FcColors.signal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: Text(
                isPro ? (_wasPro ? l.proOwned : l.proUnlockedNow) : l.proLead,
                style: FcText.body,
              ),
            ),
            const Divider(height: 1, thickness: 1, color: FcColors.line),
            _row(
              l.proRowLenses,
              [
                for (final mm in ProGate.proFocals)
                  '$mm ${focalAlias(l, mm).toUpperCase()}',
              ].join('  ·  '),
            ),
            _row(
              l.proRowFilms,
              '${l.proRowFilmsValue(kBuiltInPresets.length, films.length)}\n'
              '${films.map((p) => presetName(l, p)).join(' · ')}',
            ),
            _row(l.proRowEditor, l.proRowEditorValue),
            _row(l.proRowTerms, l.proRowTermsValue),
            const Divider(height: 1, thickness: 1, color: FcColors.line),
            if (!isPro) ...[
              _statusLine(l),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: _BuyButton(
                  label: switch (pro.status) {
                    ProStatus.purchasing => l.proPurchasing,
                    ProStatus.loading => l.proLoading,
                    _ =>
                      pro.price == null
                          ? l.proBuyNoPrice
                          : l.proBuy(pro.price!),
                  },
                  onTap: pro.canBuy
                      ? () {
                          FcHaptics.light();
                          pro.buy();
                        }
                      : null,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const SizedBox(width: 4),
                  Flexible(
                    child: TextButton(
                      onPressed: pro.status == ProStatus.loading
                          ? null
                          : () => _restore(l),
                      child: Text(
                        l.proRestore,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: widget.onClose,
                      child: Text(
                        l.proNotNow,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: FcColors.mute),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
              ),
            ] else
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _BuyButton(label: l.close, onTap: widget.onClose),
              ),
            if (_notice != null && !isPro)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  _notice!,
                  style: FcText.caption.copyWith(color: FcColors.ink),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: Text(
                l.proNote,
                style: FcText.micro.copyWith(color: FcColors.mute),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statusLine(L l) {
    final t = switch (pro.status) {
      ProStatus.pending => l.proPending,
      ProStatus.unavailable => l.proUnavailable,
      ProStatus.error => l.proError,
      _ => null,
    };
    if (t == null) return const SizedBox(height: 8);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(t, style: FcText.caption.copyWith(color: FcColors.mute)),
    );
  }

  Widget _row(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 72,
          child: Text(k, style: FcText.readout.copyWith(color: FcColors.mute)),
        ),
        Expanded(
          child: Text(v, style: FcText.readout.copyWith(color: FcColors.ink)),
        ),
      ],
    ),
  );
}

/// 테두리만 있는 사각 버튼 (스펙: 버튼 배경을 신호색으로 칠하지 않는다).
class _BuyButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  const _BuyButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Semantics(
      button: true,
      enabled: on,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        key: const ValueKey('pro_buy'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: on ? FcColors.ink : FcColors.line2),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Text(
            label,
            style: FcText.bodyStrong.copyWith(
              color: on ? FcColors.ink : FcColors.dim,
            ),
          ),
        ),
      ),
    );
  }
}

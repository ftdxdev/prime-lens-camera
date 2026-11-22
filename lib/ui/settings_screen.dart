import 'package:material_ui/material_ui.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import '../data/app_state.dart';
import '../data/pro_service.dart';
import '../l10n/l10n.dart';
import 'pro_sheet.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'widgets/fc_controls.dart';
import 'widgets/ruler_slider.dart';

const kAppVersion = '0.5.0';

/// 설정 (스펙 5.5): 섹션 머리, 사각 토글, 드롭다운 시트, 눈금자 슬라이더.
class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppState get state => widget.state;
  L get tr => l10n(context);
  bool _rawOpen = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        backgroundColor: FcColors.bg,
        appBar: AppBar(
          leading: FcIconButton(
            FcIconData.back,
            onTap: () => Navigator.of(context).maybePop(),
            label: tr.back,
          ),
          titleSpacing: 8,
          title: Text(tr.settings),
        ),
        body: ListView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _header(tr.secLens, first: true),
            ..._deviceSection(),
            _switchRow(
              tr.manualCal,
              tr.manualCalSub,
              state.manualOverride,
              state.setManualOverride,
            ),
            RulerSlider(
              label: tr.baseFocal,
              value: state.baseFocal,
              min: 20,
              max: 30,
              step: 1,
              hapticStep: 1,
              enabled:
                  state.manualOverride ||
                  state.calibration?.source == CalibrationSource.manual,
              format: (v) => '${v.round()}mm',
              onChanged: (v) => state.setBaseFocal(v.roundToDouble()),
            ),
            _header(tr.secAssist),
            _switchRow(tr.thirdsGrid, null, state.showGrid, state.setShowGrid),
            _switchRow(
              tr.frameCorners,
              tr.frameCornersSub,
              state.frameCornersOn,
              state.setFrameCorners,
            ),
            _switchRow(
              tr.volumeShutter,
              tr.volumeShutterSub,
              state.volumeKeyShutter,
              state.setVolumeKeyShutter,
            ),
            _header(tr.secFeedback),
            _switchRow(
              tr.haptics,
              tr.hapticsSub,
              state.hapticsOn,
              state.setHaptics,
            ),
            state.shutterEnforced
                ? _valueRow(
                    tr.shutterSound,
                    state.shutterRegion.isKorea
                        ? tr.shutterSoundSubKr
                        : tr.shutterSoundSubEnforced,
                    tr.shutterAlwaysOn,
                  )
                : _valueRow(
                    tr.shutterSound,
                    tr.shutterSoundSub,
                    tr.followsSystem,
                  ),
            _header(tr.secSave),
            _choiceRow<int?>(
              title: tr.resolution,
              subtitle: tr.resolutionSub,
              value: state.maxLongEdge,
              options: kResolutionOptions,
              label: (r) => r == null ? tr.resOriginal : tr.resLongEdge(r),
              onChanged: state.setMaxLongEdge,
            ),
            _choiceRow<int>(
              title: tr.jpegQuality,
              value: state.jpegQuality,
              options: const [80, 92, 98],
              label: (q) => '$q',
              onChanged: state.setJpegQuality,
            ),
            ..._proSection(),
            _header(tr.secInfo),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                tr.focalGuide,
                style: FcText.caption.copyWith(color: FcColors.mute),
              ),
            ),
            _tapRow(tr.licenses, tr.licensesSub, () {
              showLicensePage(
                context: context,
                applicationName: kBrand,
                applicationVersion: kAppVersion,
              );
            }),
            _valueRow(tr.appName, 'AI App Company', kAppVersion),
          ],
        ),
      ),
    );
  }

  /// Pro: 상태 · Pro 보기 · 구매 복원 (+ 디버그 빌드 전용 강제 열기).
  List<Widget> _proSection() {
    final pro = state.pro;
    return [
      _header(tr.secPro),
      if (pro.isPro)
        _valueRow('Prime Lens Pro', tr.proStatusOwnedSub, 'PRO')
      else
        _tapRow(
          tr.proStatusFree,
          tr.proStatusFreeSub,
          () => showProSheet(context, state: state),
        ),
      _tapRow(tr.proRestore, tr.proRestoreSub, () async {
        FcHaptics.light();
        final r = await pro.restore();
        if (!mounted) return;
        FcInfoBand.show(context, switch (r) {
          RestoreResult.restored => tr.proRestored,
          RestoreResult.nothingFound => tr.proNothingToRestore,
          RestoreResult.failed => tr.proRestoreFailed,
        });
      }),
      if (pro.allowDebugOverride)
        _switchRow(
          tr.debugPro,
          tr.debugProSub,
          pro.debugUnlock,
          pro.setDebugUnlock,
        ),
    ];
  }

  Widget _header(String t, {bool first = false}) => Container(
    decoration: first
        ? null
        : const BoxDecoration(
            border: Border(top: BorderSide(color: FcColors.line)),
          ),
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Semantics(
      header: true,
      child: Text(
        t,
        style: const TextStyle(
          fontFamily: FcText.sans,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: FcColors.mute,
        ),
      ),
    ),
  );

  Widget _rowShell({
    required String title,
    String? subtitle,
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: BoxConstraints(minHeight: subtitle == null ? 56 : 72),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, style: FcText.body),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitle,
                        style: FcText.caption.copyWith(color: FcColors.mute),
                      ),
                    ),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }

  Widget _switchRow(String title, String? sub, bool v, ValueChanged<bool> on) =>
      MergeSemantics(
        child: _rowShell(
          title: title,
          subtitle: sub,
          onTap: () {
            FcHaptics.light();
            on(!v);
          },
          trailing: FcSwitch(value: v, onChanged: on),
        ),
      );

  Widget _valueRow(String title, String? sub, String value) => _rowShell(
    title: title,
    subtitle: sub,
    trailing: Text(value, style: FcText.readout13),
  );

  Widget _tapRow(String title, String? sub, VoidCallback onTap) => Semantics(
    button: true,
    child: _rowShell(
      title: title,
      subtitle: sub,
      onTap: onTap,
      trailing: const FcIcon(
        FcIconData.chevronRight,
        size: 18,
        color: FcColors.mute,
      ),
    ),
  );

  Widget _choiceRow<T>({
    required String title,
    String? subtitle,
    required T value,
    required List<T> options,
    required String Function(T) label,
    required ValueChanged<T> onChanged,
  }) {
    return Semantics(
      button: true,
      value: label(value),
      child: _rowShell(
        title: title,
        subtitle: subtitle,
        onTap: () => _pickSheet<T>(title, value, options, label, onChanged),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label(value), style: FcText.readout13),
            const SizedBox(width: 4),
            const FcIcon(FcIconData.expandMore, size: 18, color: FcColors.mute),
          ],
        ),
      ),
    );
  }

  Future<void> _pickSheet<T>(
    String title,
    T value,
    List<T> options,
    String Function(T) label,
    ValueChanged<T> onChanged,
  ) {
    final d = FcMotion.of(context, FcMotion.sheet);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: FcColors.surface1,
      barrierColor: FcColors.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      sheetAnimationStyle: AnimationStyle(
        duration: d,
        reverseDuration: d,
        curve: Curves.linear,
      ),
      builder: (c) => Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: FcColors.line)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(width: 24, height: 3, color: FcColors.line2),
              Container(
                height: 48,
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(title, style: FcText.title),
              ),
              for (final o in options)
                Semantics(
                  selected: o == value,
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      FcHaptics.tick();
                      onChanged(o);
                      Navigator.of(c).pop();
                    },
                    child: SizedBox(
                      height: 48,
                      child: Row(
                        children: [
                          Container(
                            width: 2,
                            height: 16,
                            color: o == value ? FcColors.signal : null,
                          ),
                          const SizedBox(width: 14),
                          Text(
                            label(o),
                            style: FcText.body.copyWith(
                              fontWeight: o == value
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _deviceSection() {
    final c = state.calibration;
    if (c == null) {
      return [_valueRow(tr.deviceLens, tr.detecting, '')];
    }
    final rows = <(String, String)>[
      (
        tr.model,
        c.deviceLabel == koL.unknownModel ? tr.unknownModel : c.deviceLabel,
      ),
      (
        tr.modelCode,
        c.device.model == koL.unknownModel ? tr.unknownModel : c.device.model,
      ),
      (tr.calSource, sourceLabel(tr, c.source)),
      (tr.eq1x, '${c.wideEq.toStringAsFixed(1)}mm'),
    ];
    return [
      _table(tr.deviceLens, rows),
      _table(tr.lenses, [
        for (final l in c.lenses)
          (
            lensKindLabel(tr, l.kind),
            l.eqMax != null
                ? '${l.eq.round()}–${l.eqMax!.round()}mm'
                : '${l.eq.round()}mm',
          ),
      ]),
      _table(tr.lensPerFocal, [
        for (final f in kFocalLengths)
          (
            '${f}mm',
            '${_lensLabel(tr, FocalMapper.expectedLens(c.lenses, f.toDouble()))}${_digital(tr, c.lenses, f)}',
          ),
      ]),
      if (c.raw.isNotEmpty) ...[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _rawOpen = !_rawOpen),
          child: _rowShell(
            title: tr.rawDetect,
            subtitle: tr.cameraCount(c.raw.length),
            trailing: FcIcon(
              _rawOpen ? FcIconData.expandLess : FcIconData.expandMore,
              size: 18,
              color: FcColors.mute,
            ),
          ),
        ),
        if (_rawOpen)
          for (final r in c.raw)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(
                'ID ${r.id} · ${r.facing}${r.logical ? ' · ${tr.rawLogical}' : ''}\n${_rawLine(tr, r)}',
                style: FcText.readout.copyWith(fontSize: 11),
              ),
            ),
      ],
    ];
  }

  Widget _table(String title, List<(String, String)> rows) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: FcText.body),
        const SizedBox(height: 6),
        for (final (k, v) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 96,
                  child: Text(
                    k,
                    style: FcText.readout.copyWith(color: FcColors.mute),
                  ),
                ),
                Expanded(
                  child: Text(
                    v,
                    style: FcText.readout.copyWith(color: FcColors.ink),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  static String _lensLabel(L tr, LensSpec? l) =>
      l == null ? '-' : lensSpecLabel(tr, l);

  static String _digital(L tr, List<LensSpec> lenses, int f) {
    final l = FocalMapper.expectedLens(lenses, f.toDouble());
    if (l == null) return '';
    if (l.eqMax != null && f >= l.eq && f <= l.eqMax!) return ' ${tr.optical}';
    final d = f / l.eq;
    return d > 1.03 ? ' ×${d.toStringAsFixed(2)}' : ' ${tr.optical}';
  }

  static String _rawLine(L tr, CameraChars r) {
    final parts = <String>[];
    if (r.focalLengths.isNotEmpty) {
      parts.add(
        'f=${r.focalLengths.map((e) => e.toStringAsFixed(2)).join('/')}mm',
      );
    }
    if (r.sensorW != null) {
      parts.add(
        tr.rawSensor(
          '${r.sensorW!.toStringAsFixed(2)}×${r.sensorH!.toStringAsFixed(2)}',
        ),
      );
    }
    if (r.hfov != null) parts.add(tr.rawHfov(r.hfov!.toStringAsFixed(1)));
    final e = r.eq;
    if (e != null) parts.add(tr.rawEq(e.toStringAsFixed(1)));
    if (r.zoomMin != null) parts.add(tr.rawZoom('${r.zoomMin}–${r.zoomMax}'));
    for (final p in r.physicals) {
      final pe = p.eq;
      parts.add(
        '\n  └ ${tr.rawPhysical} ${p.id}: ${pe == null ? '?' : '${pe.toStringAsFixed(1)}mm'}',
      );
    }
    return parts.join(' · ');
  }
}

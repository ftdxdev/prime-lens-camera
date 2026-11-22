import 'package:material_ui/material_ui.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import '../data/app_state.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'widgets/fc_controls.dart';
import 'widgets/ruler_slider.dart';

const kAppVersion = '0.4.0';

/// 설정 (스펙 5.5): 섹션 머리, 사각 토글, 드롭다운 시트, 눈금자 슬라이더.
class SettingsScreen extends StatefulWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppState get state => widget.state;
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
            label: '뒤로',
          ),
          titleSpacing: 8,
          title: const Text('설정'),
        ),
        body: ListView(
          physics: const ClampingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _header('렌즈 보정', first: true),
            ..._deviceSection(),
            _switchRow(
              '수동 보정 사용',
              '기기 표·자동 감지 대신 아래 값을 1배 화각으로 써요',
              state.manualOverride,
              state.setManualOverride,
            ),
            RulerSlider(
              label: '기본 렌즈 환산 화각',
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
            _header('촬영 보조'),
            _switchRow('3분할 그리드', null, state.showGrid, state.setShowGrid),
            _switchRow(
              '프레임 라인 코너',
              '뷰파인더 네 모서리 표시',
              state.frameCornersOn,
              state.setFrameCorners,
            ),
            _switchRow(
              '볼륨 키로 촬영',
              '볼륨 업·다운 = 셔터',
              state.volumeKeyShutter,
              state.setVolumeKeyShutter,
            ),
            _header('피드백'),
            _switchRow('햅틱', '다이얼·셔터 진동', state.hapticsOn, state.setHaptics),
            _valueRow('셔터음', '부드러운 기계식 셔터음 · 국내 촬영음 권고에 따라 끌 수 없어요', '항상 켬'),
            _header('저장'),
            _choiceRow<int?>(
              title: '저장 해상도',
              subtitle: '원본은 현상에 몇 초 더 걸려요',
              value: state.maxLongEdge,
              options: kResolutionOptions,
              label: (r) => r == null ? '원본' : '긴 변 $r',
              onChanged: state.setMaxLongEdge,
            ),
            _choiceRow<int>(
              title: 'JPEG 품질',
              value: state.jpegQuality,
              options: const [80, 92, 98],
              label: (q) => '$q',
              onChanged: state.setJpegQuality,
            ),
            _header('정보'),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Text(
                '각 화각마다 "그 화각 이하에서 가장 긴 렌즈"를 고르고 나머지는 줌으로 맞춰요. '
                '폰이 초광각 전환을 허용하지 않으면 24·28mm는 기본 화각까지만 넓어지고, '
                '최대 줌을 넘으면 저장할 때 가운데를 잘라내요(주황 프레임). '
                '사진에는 화각·렌즈·필름 정보가 EXIF로 함께 저장돼요.',
                style: FcText.caption.copyWith(color: FcColors.mute),
              ),
            ),
            _tapRow('오픈소스 라이선스', '서체 IBM Plex (SIL OFL 1.1) 포함', () {
              showLicensePage(
                context: context,
                applicationName: '포칼캠',
                applicationVersion: kAppVersion,
              );
            }),
            _valueRow('포칼캠', 'AI App Company', kAppVersion),
          ],
        ),
      ),
    );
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
      return [_valueRow('기기 렌즈 정보', '감지 중…', '')];
    }
    final rows = <(String, String)>[
      ('기종', c.deviceLabel),
      ('모델 코드', c.device.model),
      ('보정 출처', c.source.label),
      ('1배 환산', '${c.wideEq.toStringAsFixed(1)}mm'),
    ];
    return [
      _table('기기 렌즈 정보', rows),
      _table('렌즈', [
        for (final l in c.lenses)
          (
            l.kind.label,
            l.eqMax != null
                ? '${l.eq.round()}–${l.eqMax!.round()}mm'
                : '${l.eq.round()}mm',
          ),
      ]),
      _table('화각별 사용 렌즈', [
        for (final f in kFocalLengths)
          (
            '${f}mm',
            '${FocalMapper.expectedLens(c.lenses, f.toDouble())?.label ?? '-'}${_digital(c.lenses, f)}',
          ),
      ]),
      if (c.raw.isNotEmpty) ...[
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _rawOpen = !_rawOpen),
          child: _rowShell(
            title: '자동 감지 원본값',
            subtitle: '카메라 ${c.raw.length}개',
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
                'ID ${r.id} · ${r.facing}${r.logical ? ' · 논리 멀티' : ''}\n${_rawLine(r)}',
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

  static String _digital(List<LensSpec> lenses, int f) {
    final l = FocalMapper.expectedLens(lenses, f.toDouble());
    if (l == null) return '';
    if (l.eqMax != null && f >= l.eq && f <= l.eqMax!) return ' 광학';
    final d = f / l.eq;
    return d > 1.03 ? ' ×${d.toStringAsFixed(2)}' : ' 광학';
  }

  static String _rawLine(CameraChars r) {
    final parts = <String>[];
    if (r.focalLengths.isNotEmpty) {
      parts.add(
        'f=${r.focalLengths.map((e) => e.toStringAsFixed(2)).join('/')}mm',
      );
    }
    if (r.sensorW != null) {
      parts.add(
        '센서 ${r.sensorW!.toStringAsFixed(2)}×${r.sensorH!.toStringAsFixed(2)}mm',
      );
    }
    if (r.hfov != null) parts.add('가로화각 ${r.hfov!.toStringAsFixed(1)}°');
    final e = r.eq;
    if (e != null) parts.add('환산 ${e.toStringAsFixed(1)}mm');
    if (r.zoomMin != null) parts.add('줌 ${r.zoomMin}–${r.zoomMax}');
    for (final p in r.physicals) {
      final pe = p.eq;
      parts.add(
        '\n  └ 물리 ${p.id}: ${pe == null ? '?' : '${pe.toStringAsFixed(1)}mm'}',
      );
    }
    return parts.join(' · ');
  }
}

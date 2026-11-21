import 'package:material_ui/material_ui.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import '../data/app_state.dart';

class SettingsScreen extends StatelessWidget {
  final AppState state;
  const SettingsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => Scaffold(
        appBar: AppBar(title: const Text('설정')),
        body: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            ..._deviceSection(context),
            const Divider(),
            SwitchListTile(
              title: const Text('수동 보정 사용'),
              subtitle: const Text('기기 표·자동 감지 대신 아래 값을 1배 화각으로 써요'),
              value: state.manualOverride,
              onChanged: state.setManualOverride,
            ),
            ListTile(
              enabled: state.manualOverride ||
                  state.calibration?.source == CalibrationSource.manual,
              title: const Text('기본 렌즈 환산 화각 (수동)'),
              subtitle: Text('줌 1.0배일 때의 35mm 환산 초점거리. 현재 ${state.baseFocal.round()}mm'),
            ),
            Slider(
              value: state.baseFocal,
              min: 20,
              max: 30,
              divisions: 10,
              label: '${state.baseFocal.round()}mm',
              onChanged: (v) => state.setBaseFocal(v.roundToDouble()),
            ),
            const Divider(),
            ListTile(
              title: const Text('저장 해상도'),
              subtitle: const Text('원본은 현상에 몇 초 더 걸려요'),
              trailing: DropdownButton<int?>(
                value: state.maxLongEdge,
                items: [
                  for (final r in kResolutionOptions)
                    DropdownMenuItem(
                        value: r, child: Text(r == null ? '원본' : '긴 변 ${r}px')),
                ],
                onChanged: (v) => state.setMaxLongEdge(v),
              ),
            ),
            ListTile(
              title: const Text('JPEG 품질'),
              trailing: DropdownButton<int>(
                value: state.jpegQuality,
                items: const [
                  DropdownMenuItem(value: 80, child: Text('80')),
                  DropdownMenuItem(value: 92, child: Text('92')),
                  DropdownMenuItem(value: 98, child: Text('98')),
                ],
                onChanged: (v) => state.setJpegQuality(v ?? 92),
              ),
            ),
            SwitchListTile(
              title: const Text('3분할 그리드'),
              value: state.showGrid,
              onChanged: state.setShowGrid,
            ),
            const Divider(),
            const ListTile(
              title: Text('화각 안내'),
              subtitle: Text(
                  '각 화각마다 "그 화각 이하에서 가장 긴 렌즈"를 고르고 나머지는 줌으로 맞춰요. '
                  '폰이 초광각 전환을 허용하지 않으면 24·28mm는 기본 화각까지만 넓어지고, '
                  '최대 줌을 넘으면 저장할 때 중앙을 잘라내요(노란 프레임).'),
            ),
            const ListTile(
              title: Text('포칼캠'),
              subtitle: Text('버전 0.2.0 · AI App Company'),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _deviceSection(BuildContext context) {
    final c = state.calibration;
    const sub = TextStyle(color: Colors.white60, fontSize: 12);
    if (c == null) {
      return const [
        ListTile(title: Text('기기 렌즈 정보'), subtitle: Text('감지 중…')),
      ];
    }
    return [
      ListTile(
        title: const Text('기기 렌즈 정보'),
        subtitle: Text(
            '${c.deviceLabel}  (${c.device.model})\n보정 출처: ${c.source.label} · 1배 = ${c.wideEq.toStringAsFixed(1)}mm'),
        isThreeLine: true,
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 6, runSpacing: 6, children: [
          for (final l in c.lenses) Chip(label: Text(l.label)),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('화각별 사용 렌즈 (예상)', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            for (final f in kFocalLengths)
              Text(
                  '$f mm → ${FocalMapper.expectedLens(c.lenses, f.toDouble())?.label ?? '-'}'
                  '${_digital(c.lenses, f)}',
                  style: sub),
          ],
        ),
      ),
      if (c.raw.isNotEmpty)
        ExpansionTile(
          title: const Text('자동 감지 원본값'),
          subtitle: Text('카메라 ${c.raw.length}개', style: sub),
          children: [
            for (final r in c.raw)
              ListTile(
                dense: true,
                title: Text('ID ${r.id} · ${r.facing}${r.logical ? ' · 논리 멀티' : ''}'),
                subtitle: Text(_rawLine(r), style: sub),
              ),
          ],
        ),
    ];
  }

  static String _digital(List<LensSpec> lenses, int f) {
    final l = FocalMapper.expectedLens(lenses, f.toDouble());
    if (l == null) return '';
    if (l.eqMax != null && f >= l.eq && f <= l.eqMax!) return ' (광학)';
    final d = f / l.eq;
    return d > 1.03 ? ' (디지털 ${d.toStringAsFixed(2)}×)' : ' (광학)';
  }

  static String _rawLine(CameraChars r) {
    final parts = <String>[];
    if (r.focalLengths.isNotEmpty) {
      parts.add('f=${r.focalLengths.map((e) => e.toStringAsFixed(2)).join('/')}mm');
    }
    if (r.sensorW != null) {
      parts.add('센서 ${r.sensorW!.toStringAsFixed(2)}×${r.sensorH!.toStringAsFixed(2)}mm');
    }
    if (r.hfov != null) parts.add('가로화각 ${r.hfov!.toStringAsFixed(1)}°');
    final e = r.eq;
    if (e != null) parts.add('환산 ${e.toStringAsFixed(1)}mm');
    if (r.zoomMin != null) parts.add('줌 ${r.zoomMin}–${r.zoomMax}');
    for (final p in r.physicals) {
      final pe = p.eq;
      parts.add('\n  └ 물리 ${p.id}: ${pe == null ? '?' : '${pe.toStringAsFixed(1)}mm'}');
    }
    return parts.join(' · ');
  }
}

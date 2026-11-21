import 'package:material_ui/material_ui.dart';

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
            ListTile(
              title: const Text('기본 렌즈 환산 화각'),
              subtitle: Text(
                  '줌 1.0배일 때의 35mm 환산 초점거리예요. 폰마다 23~28mm 정도로 달라요. '
                  '현재 ${state.baseFocal.round()}mm'),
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
                  '24·28mm는 폰이 초광각 전환(줌 1배 미만)을 지원할 때만 실제로 넓어져요. '
                  '35·50·75mm는 줌으로 맞추고, 최대 줌을 넘으면 저장할 때 중앙을 잘라내요(노란 프레임).'),
            ),
            const ListTile(
              title: Text('포칼캠'),
              subtitle: Text('버전 0.1.0 · AI App Company'),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('커스텀 프리셋 저장 → 재시작 후 복원 → 삭제 (Pro)', () async {
    // 내 필터는 Pro 기능 → 구매 저장값으로 Pro 상태에서 확인.
    SharedPreferences.setMockInitialValues({'pro_entitled_v1': true});
    final prefs = await SharedPreferences.getInstance();
    final s = AppState(prefs);
    final saved = await s.upsertCustom(
      const Preset(
        id: 'chrome',
        name: '내 크롬',
        params: FilmParams(contrast: 0.4),
      ),
    );
    expect(saved.id, isNot('chrome')); // 내장 id 덮어쓰기 금지
    expect(s.selectedId, saved.id);

    final s2 = AppState(prefs);
    expect(s2.customPresets.length, 1);
    expect(s2.customPresets.first.params.contrast, 0.4);
    expect(s2.selected.name, '내 크롬');

    await s2.deleteCustom(saved.id);
    expect(AppState(prefs).customPresets, isEmpty);
    expect(AppState(prefs).selectedId, 'std');
  });

  test('기본 설정값', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(await SharedPreferences.getInstance());
    expect(s.baseFocal, 26);
    expect(s.focal, 35);
    expect(s.maxLongEdge, kDefaultMaxLongEdge); // 기본 긴 변 4096
    expect(kDefaultMaxLongEdge, 4096);
    expect(s.isPro, isFalse);
  });
}

// Free vs Pro scope (1회 구매 Pro). 근거: research/market-2026-11.md "가격 제안".
// - 무료: 35mm(Story) 한 화각 + 기본 필름 4칸(스탠다드 + 크롬·네거·모노 3종).
// - Pro (1회 구매, 구독 없음, 광고 없음): 24·28·50·75mm, 나머지 필름 5종(비비드·시네·포지티브·네거티브·하드 모노),
//   필터 편집기와 '내 필터' 저장.
// 저장 해상도·JPEG 품질·볼륨 키·그리드 같은 기본 기능은 무료(성능·안전 옵션은 팔지 않는다).
import 'presets.dart';

/// 스토어에 등록할 비소모성(non-consumable) 상품 id. Play Console / App Store Connect 둘 다 같은 id.
const String kProProductId = 'primelens_pro';

/// 무료 화각 (mm).
const Set<int> kFreeFocals = {35};

/// 무료 내장 필름 id. 'std'는 보정 없는 기본값이고, 필름 3종은 크롬·네거·모노.
const Set<String> kFreeFilmIds = {'std', 'chrome', 'neg', 'mono'};

/// 잠금 판단 (순수 함수, UI·테스트 공용).
abstract final class ProGate {
  static bool focalLocked(int mm, {required bool pro}) =>
      !pro && !kFreeFocals.contains(mm);

  /// 내장 무료 필름만 열림. 내 필터(커스텀)는 편집기로 만드는 Pro 기능이라 Pro 가 없으면 잠김.
  static bool filmLocked(Preset p, {required bool pro}) =>
      !pro && !(p.builtIn && kFreeFilmIds.contains(p.id));

  static bool editorLocked({required bool pro}) => !pro;

  /// Pro 로 열리는 내장 필름 (시트 안내용, 순서 유지).
  static List<Preset> get proFilms => [
    for (final p in kBuiltInPresets)
      if (!kFreeFilmIds.contains(p.id)) p,
  ];

  static const List<int> proFocals = [24, 28, 50, 75];
}

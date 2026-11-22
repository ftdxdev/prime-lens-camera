// 필름 선택 시트의 샘플 장면 (Wikimedia Commons CC0 사진, assets/samples/SOURCES.txt).
// 내장 필름 썸네일은 tool/render_samples.dart 가 앱 파이프라인으로 미리 렌더한 WebP.
import '../core/presets.dart';
import '../l10n/l10n.dart';

enum SampleScene {
  street,
  landscape,
  food,
  people,

  /// 마지막으로 찍은 내 사진 (없으면 비활성).
  mine;

  bool get isSample => this != mine;

  /// 커스텀 필터를 실시간 렌더할 원본 (270×360).
  String get baseAsset => 'assets/samples/$name.webp';

  /// 내장 필름이면 미리 렌더한 썸네일, 아니면 null.
  String? assetFor(Preset p) =>
      isSample && p.builtIn && kSampleFilmIds.contains(p.id)
      ? 'assets/samples/${name}_${p.id}.webp'
      : null;

  String label(L l) => switch (this) {
    street => l.sceneStreet,
    landscape => l.sceneLandscape,
    food => l.sceneFood,
    people => l.scenePeople,
    mine => l.sceneMine,
  };

  static const samples = [street, landscape, food, people];
}

/// 미리 렌더해 둔 내장 필름 id.
final Set<String> kSampleFilmIds = {for (final p in kBuiltInPresets) p.id};

/// 썸네일 크기 (3:4, 긴 변 360px).
const kSampleThumbW = 270, kSampleThumbH = 360;

/// 편집기 기본 샘플 (675×900).
const kEditorSampleAsset = 'assets/samples/editor_street.webp';

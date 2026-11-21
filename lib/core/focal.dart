/// 35mm 환산 화각 ↔ 카메라 줌 배율 계산.
library;

/// 앱에서 고를 수 있는 화각 목록 (35mm 환산).
const List<int> kFocalLengths = [24, 28, 35, 50, 75];

/// 물리 렌즈 하나 (35mm 환산 초점거리 + 지원 줌 범위).
class LensInfo {
  final String id;
  final double eqFocal;
  final double minZoom;
  final double maxZoom;
  const LensInfo({
    required this.id,
    required this.eqFocal,
    this.minZoom = 1,
    this.maxZoom = 1,
  });
}

/// 목표 화각을 만들기 위한 계획.
class ZoomPlan {
  /// 카메라에 설정할 줌 배율.
  final double zoom;

  /// 줌이 최대치에 막혀 촬영 후 추가로 중앙 크롭해야 하는 배율 (1 = 크롭 없음).
  final double cropFactor;

  /// 목표보다 넓게 찍을 수 없어 화각이 좁아진 경우.
  final bool limitedWide;

  /// 실제로 얻어지는 환산 초점거리.
  final double effectiveFocal;

  const ZoomPlan({
    required this.zoom,
    required this.cropFactor,
    required this.limitedWide,
    required this.effectiveFocal,
  });

  bool get needsCrop => cropFactor > 1.001;

  @override
  String toString() =>
      'ZoomPlan(zoom: $zoom, crop: $cropFactor, limitedWide: $limitedWide, eff: $effectiveFocal)';
}

class FocalMapper {
  /// [baseEq]: 줌 1.0일 때의 환산 초점거리 (기본 26mm).
  /// [minZoom]/[maxZoom]: 컨트롤러가 보고한 줌 범위. (CameraX 논리 카메라는 minZoom<1 이면 초광각으로 자동 전환된다.)
  static ZoomPlan plan({
    required double targetEq,
    required double baseEq,
    required double minZoom,
    required double maxZoom,
  }) {
    assert(baseEq > 0 && targetEq > 0);
    final lo = minZoom <= 0 ? 1.0 : minZoom;
    final hi = maxZoom < lo ? lo : maxZoom;
    final desired = targetEq / baseEq;
    const eps = 1e-6;
    final zoom = desired.clamp(lo, hi).toDouble();
    final crop = desired > hi + eps ? desired / hi : 1.0;
    final limitedWide = desired < lo - eps;
    final effective = baseEq * zoom * crop;
    return ZoomPlan(
      zoom: zoom,
      cropFactor: crop,
      limitedWide: limitedWide,
      effectiveFocal: effective,
    );
  }

  /// 여러 물리 렌즈 중 목표 화각에 가장 적합한 렌즈를 고른다.
  /// 원칙: 목표 이하의 가장 긴 렌즈 (디지털 줌은 확대만 하도록). 없으면 가장 넓은 렌즈.
  static LensInfo chooseLens(List<LensInfo> lenses, double targetEq) {
    if (lenses.isEmpty) throw ArgumentError('no lenses');
    final sorted = [...lenses]..sort((a, b) => a.eqFocal.compareTo(b.eqFocal));
    LensInfo best = sorted.first;
    for (final l in sorted) {
      if (l.eqFocal <= targetEq + 0.5) best = l;
    }
    return best;
  }

  /// 크롭 배율이 있을 때 프리뷰에 그릴 프레임 라인 비율 (0..1, 화면 대비 크기).
  static double frameFraction(ZoomPlan p) => 1 / p.cropFactor;
}

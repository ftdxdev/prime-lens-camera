/// 35mm 환산 화각 ↔ 카메라 줌 배율 계산.
library;

import 'calibration.dart';

/// 앱에서 고를 수 있는 화각 목록 (35mm 환산).
const List<int> kFocalLengths = [24, 28, 35, 50, 75];

/// 물리 렌즈 하나 (35mm 환산 초점거리 + 지원 줌 범위).
class LensInfo {
  final String id;
  final double eqFocal;
  final double minZoom;
  final double maxZoom;

  /// 기본(논리) 후면 카메라. 줌만으로 다른 렌즈로 자동 전환될 수 있다.
  final bool primary;

  /// 논리 멀티카메라 (안드로이드 CameraX: 줌 배율에 따라 물리 렌즈 자동 전환).
  final bool logical;
  const LensInfo({
    required this.id,
    required this.eqFocal,
    this.minZoom = 1,
    this.maxZoom = 1,
    this.primary = false,
    this.logical = false,
  });

  /// 이 카메라로 만들 수 있는 가장 넓은 환산값.
  double get widestEq => eqFocal * (minZoom <= 0 ? 1 : minZoom);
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

  /// 실제로 쓰일 것으로 예상되는 물리 렌즈 (보정 정보가 있을 때).
  final LensSpec? lens;

  /// 선택 렌즈 기준 디지털 배율 (1.0 = 렌즈 그대로, 광학 품질).
  final double digital;

  const ZoomPlan({
    required this.zoom,
    required this.cropFactor,
    required this.limitedWide,
    required this.effectiveFocal,
    this.lens,
    this.digital = 1,
  });

  ZoomPlan withLens(LensSpec? l) {
    if (l == null) return this;
    double dig;
    if (l.eqMax != null &&
        effectiveFocal >= l.eq &&
        effectiveFocal <= l.eqMax!) {
      dig = 1;
    } else if (l.eqMax != null && effectiveFocal > l.eqMax!) {
      dig = effectiveFocal / l.eqMax!;
    } else {
      dig = effectiveFocal / l.eq;
    }
    return ZoomPlan(
      zoom: zoom,
      cropFactor: cropFactor,
      limitedWide: limitedWide,
      effectiveFocal: effectiveFocal,
      lens: l,
      digital: dig < 1 ? 1 : dig,
    );
  }

  /// 배지 문구: "실제 35mm · 광각 1.5×"
  String get badge {
    final mm = effectiveFocal.round();
    final parts = <String>['${mm}mm'];
    if (lens != null) {
      parts.add(lens!.kind.label);
      if (digital > 1.03) parts.add('${digital.toStringAsFixed(1)}×');
    }
    if (needsCrop) parts.add('크롭');
    return parts.join(' · ');
  }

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

  /// 렌즈(보정 표)에서 목표 화각에 쓸 렌즈: 목표 이하에서 가장 긴 렌즈.
  /// [widestReachable] 보다 넓은 렌즈(줌으로 도달 불가)는 제외한다.
  static LensSpec? expectedLens(
    List<LensSpec> lenses,
    double targetEq, {
    double widestReachable = 0,
  }) {
    final ok = lenses.where((l) => l.eq >= widestReachable * 0.97).toList()
      ..sort((a, b) => a.eq.compareTo(b.eq));
    if (ok.isEmpty) return null;
    LensSpec best = ok.first;
    for (final l in ok) {
      if (l.eq <= targetEq + 0.5) best = l;
    }
    return best;
  }

  /// 열 카메라 선택: 기본 카메라가 줌으로 목표에 도달하면 그대로,
  /// 아니면 목표 이하에서 가장 긴 다른 카메라, 그래도 없으면 가장 넓은 카메라.
  static LensInfo selectCamera(List<LensInfo> cams, double targetEq) {
    if (cams.isEmpty) throw ArgumentError('no cameras');
    final primary = cams.firstWhere((c) => c.primary, orElse: () => cams.first);
    if (targetEq >= primary.widestEq - 0.5) return primary;
    final others = cams.where((c) => c != primary).toList()
      ..sort((a, b) => a.eqFocal.compareTo(b.eqFocal));
    LensInfo? best;
    for (final c in others) {
      if (c.widestEq <= targetEq + 0.5) best = c;
    }
    if (best != null) return best;
    final all = [...cams]..sort((a, b) => a.widestEq.compareTo(b.widestEq));
    return all.first;
  }

  /// 선택 카메라 + 보정 렌즈 정보로 최종 계획.
  static ZoomPlan planWithCalibration({
    required double targetEq,
    required LensInfo camera,
    List<LensSpec> lenses = const [],
  }) {
    final p = plan(
      targetEq: targetEq,
      baseEq: camera.eqFocal,
      minZoom: camera.minZoom,
      maxZoom: camera.maxZoom,
    );
    if (lenses.isEmpty) return p;
    // 이 카메라가 논리 카메라면 줌으로 다른 물리 렌즈에 갈 수 있고, 아니면 자기 렌즈만.
    final candidates = camera.logical
        ? lenses
        : [
            lenses.reduce(
              (a, b) =>
                  (a.eq - camera.eqFocal).abs() <= (b.eq - camera.eqFocal).abs()
                  ? a
                  : b,
            ),
          ];
    return p.withLens(
      expectedLens(
        candidates,
        p.effectiveFocal,
        widestReachable: camera.logical ? camera.widestEq : 0,
      ),
    );
  }

  /// 크롭 배율이 있을 때 프리뷰에 그릴 프레임 라인 비율 (0..1, 화면 대비 크기).
  static double frameFraction(ZoomPlan p) => 1 / p.cropFactor;
}

/// 카메라 배지 문구: 실제로 얻어지는 환산 mm + 예상 렌즈 + 디지털 배율 + 필터 이름.
String focalBadgeText(int target, ZoomPlan? plan, String presetName) {
  if (plan == null) return '${target}mm · $presetName';
  final eff = plan.effectiveFocal.round();
  final head = eff == target ? plan.badge : '$target→${plan.badge}';
  final wide = plan.limitedWide ? ' (최대 광각)' : '';
  return '$head$wide · $presetName';
}

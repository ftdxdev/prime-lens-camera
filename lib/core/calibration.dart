/// 기기별 렌즈 보정: 기기 표 → 자동 감지(Camera2 / AVFoundation) → 수동 설정 순.
library;

import 'dart:convert';
import 'dart:math' as math;

/// 35mm 필름(36x24mm) 대각선 길이.
const double kFullFrameDiagonal = 43.2666;

enum LensKind {
  ultraWide('초광각'),
  wide('광각'),
  tele('망원');

  final String label;
  const LensKind(this.label);

  static LensKind parse(String? s) => switch (s) {
    'ultraWide' => LensKind.ultraWide,
    'tele' || 'telephoto' => LensKind.tele,
    _ => LensKind.wide,
  };
}

/// 렌즈 하나의 35mm 환산 정보.
class LensSpec {
  final LensKind kind;
  final double eq;

  /// 연속 광학 줌 망원(예: 75–100mm)의 최대 환산값.
  final double? eqMax;

  /// 자동 감지에서 온 경우 Camera2 카메라 ID / AVCaptureDevice uniqueID.
  final String? cameraId;
  const LensSpec(this.kind, this.eq, {this.eqMax, this.cameraId});

  String get label {
    if (kind == LensKind.tele) {
      return '${kind.label} ${eqMax != null ? '${eq.round()}–${eqMax!.round()}' : eq.round()}mm';
    }
    return '${kind.label} ${_fmt(eq)}mm';
  }

  @override
  String toString() => label;
}

String _fmt(double v) => (v - v.roundToDouble()).abs() < 0.05
    ? v.round().toString()
    : v.toStringAsFixed(1);

// ---------------------------------------------------------------------------
// 기기 프로필 표
// ---------------------------------------------------------------------------

class DeviceProfile {
  final String name;
  final String platform; // android / ios
  final List<String> prefixes;
  final List<String> models;
  final List<LensSpec> lenses;
  final List<double> crops;
  final List<double> zoomSteps;
  final List<String> sources;

  const DeviceProfile({
    required this.name,
    required this.platform,
    required this.prefixes,
    required this.models,
    required this.lenses,
    this.crops = const [],
    this.zoomSteps = const [],
    this.sources = const [],
  });

  factory DeviceProfile.fromJson(Map<String, dynamic> j) {
    List<String> strs(String k) =>
        ((j[k] as List?) ?? const []).map((e) => e.toString()).toList();
    List<double> nums(String k) => ((j[k] as List?) ?? const [])
        .map((e) => (e as num).toDouble())
        .toList();
    return DeviceProfile(
      name: j['name'] as String,
      platform: (j['platform'] as String?) ?? 'android',
      prefixes: strs('prefixes'),
      models: strs('models'),
      lenses: ((j['lenses'] as List?) ?? const []).map((e) {
        final m = (e as Map).cast<String, dynamic>();
        return LensSpec(
          LensKind.parse(m['type'] as String?),
          (m['eq'] as num).toDouble(),
          eqMax: (m['eqMax'] as num?)?.toDouble(),
        );
      }).toList()..sort((a, b) => a.eq.compareTo(b.eq)),
      crops: nums('crops'),
      zoomSteps: nums('zoomSteps'),
      sources: strs('sources'),
    );
  }

  LensSpec get wide => lenses.firstWhere(
    (l) => l.kind == LensKind.wide,
    orElse: () => lenses.first,
  );

  /// 모델 코드 일치 여부. 정확 일치 우선, 접두어는 대소문자 무시.
  bool matches(String platform, String model) {
    if (platform != this.platform) return false;
    final m = model.trim();
    if (models.any((x) => x.toLowerCase() == m.toLowerCase())) return true;
    final up = m.toUpperCase();
    return prefixes.any((p) => up.startsWith(p.toUpperCase()));
  }
}

class DeviceProfileTable {
  final List<DeviceProfile> devices;
  const DeviceProfileTable(this.devices);

  factory DeviceProfileTable.parse(String json) {
    final j = jsonDecode(json) as Map<String, dynamic>;
    return DeviceProfileTable(
      ((j['devices'] as List?) ?? const [])
          .map(
            (e) => DeviceProfile.fromJson((e as Map).cast<String, dynamic>()),
          )
          .toList(),
    );
  }

  /// 정확 일치를 접두어 일치보다 먼저 찾는다 (예: 'Pixel 11 Pro' vs 'Pixel 11 Pro XL').
  DeviceProfile? match(String platform, String model) {
    final m = model.trim().toLowerCase();
    for (final d in devices) {
      if (d.platform == platform && d.models.any((x) => x.toLowerCase() == m)) {
        return d;
      }
    }
    for (final d in devices) {
      if (d.matches(platform, model)) return d;
    }
    return null;
  }
}

// ---------------------------------------------------------------------------
// 자동 감지: 센서 크기 + 초점거리 → 35mm 환산
// ---------------------------------------------------------------------------

/// 실제 초점거리(mm)와 센서 물리 크기(mm)로 35mm 환산 초점거리를 계산 (대각선 기준).
/// [activeW]/[activeH] 와 [pixelW]/[pixelH] 가 주어지면 실제 사용 영역(active array) 비율만큼 센서를 줄인다.
double equivalentFocal({
  required double focalMm,
  required double sensorWmm,
  required double sensorHmm,
  int? pixelW,
  int? pixelH,
  int? activeW,
  int? activeH,
}) {
  var w = sensorWmm, h = sensorHmm;
  if (pixelW != null && activeW != null && pixelW > 0 && activeW > 0) {
    w = w * activeW / pixelW;
  }
  if (pixelH != null && activeH != null && pixelH > 0 && activeH > 0) {
    h = h * activeH / pixelH;
  }
  final diag = math.sqrt(w * w + h * h);
  if (diag <= 0) throw ArgumentError('sensor size must be > 0');
  return focalMm * kFullFrameDiagonal / diag;
}

/// iOS: 가로 화각(도) → 35mm 환산 (가로 36mm 기준). 4:3 포맷의 videoFieldOfView 를 넣는다.
double equivalentFromHorizontalFov(double hFovDeg) {
  final t = math.tan(hFovDeg * math.pi / 360);
  return 36 / (2 * t);
}

/// 대각 화각(도) → 35mm 환산.
double equivalentFromDiagonalFov(double dFovDeg) {
  final t = math.tan(dFovDeg * math.pi / 360);
  return kFullFrameDiagonal / (2 * t);
}

/// 플랫폼 채널이 돌려주는 카메라 하나의 원시 특성.
class CameraChars {
  final String id;
  final String facing; // back / front / external
  final List<double> focalLengths;
  final double? sensorW, sensorH;
  final int? pixelW, pixelH, activeW, activeH;
  final bool logical;
  final List<CameraChars> physicals;
  final double? zoomMin, zoomMax;

  /// iOS 전용: 4:3 포맷의 가로 화각(도), 미리 계산된 환산값, 렌즈 종류
  final double? hfov;
  final double? eqHint;
  final String? kindHint;

  const CameraChars({
    required this.id,
    this.facing = 'back',
    this.focalLengths = const [],
    this.sensorW,
    this.sensorH,
    this.pixelW,
    this.pixelH,
    this.activeW,
    this.activeH,
    this.logical = false,
    this.physicals = const [],
    this.zoomMin,
    this.zoomMax,
    this.hfov,
    this.eqHint,
    this.kindHint,
  });

  factory CameraChars.fromMap(Map<dynamic, dynamic> m) {
    double? d(String k) => (m[k] as num?)?.toDouble();
    int? i(String k) => (m[k] as num?)?.toInt();
    return CameraChars(
      id: m['id'].toString(),
      facing: (m['facing'] as String?) ?? 'back',
      focalLengths: ((m['focalLengths'] as List?) ?? const [])
          .map((e) => (e as num).toDouble())
          .toList(),
      sensorW: d('sensorW'),
      sensorH: d('sensorH'),
      pixelW: i('pixelW'),
      pixelH: i('pixelH'),
      activeW: i('activeW'),
      activeH: i('activeH'),
      logical: m['logical'] == true,
      physicals: ((m['physicals'] as List?) ?? const [])
          .map((e) => CameraChars.fromMap(e as Map))
          .toList(),
      zoomMin: d('zoomMin'),
      zoomMax: d('zoomMax'),
      hfov: d('hfov'),
      eqHint: d('eq'),
      kindHint: m['kind'] as String?,
    );
  }

  /// 이 카메라의 35mm 환산 (가장 짧은 초점거리 기준). 계산 불가하면 null.
  double? get eq {
    if (eqHint != null && eqHint! > 0) return eqHint;
    if (hfov != null && hfov! > 1 && hfov! < 179) {
      return equivalentFromHorizontalFov(hfov!);
    }
    if (focalLengths.isEmpty || sensorW == null || sensorH == null) return null;
    if (sensorW! <= 0 || sensorH! <= 0) return null;
    final f = focalLengths.reduce(math.min);
    return equivalentFocal(
      focalMm: f,
      sensorWmm: sensorW!,
      sensorHmm: sensorH!,
      pixelW: pixelW,
      pixelH: pixelH,
      activeW: activeW,
      activeH: activeH,
    );
  }

  Map<String, dynamic> toDebugMap() => {
    'id': id,
    'facing': facing,
    'focal': focalLengths,
    'sensor': sensorW == null
        ? null
        : '${sensorW!.toStringAsFixed(2)}x${sensorH!.toStringAsFixed(2)}',
    'eq': eq?.toStringAsFixed(1),
    if (logical) 'physicals': physicals.map((p) => p.id).toList(),
    if (zoomMin != null) 'zoom': '$zoomMin–$zoomMax',
  };
}

/// 후면 카메라들의 특성에서 렌즈 목록을 만든다.
/// - 논리 멀티카메라의 물리 카메라가 보이면 그 각각을 렌즈로 쓴다.
/// - 기준 광각(줌 1.0)은 첫 번째 후면 카메라(보통 논리 카메라 '0')의 환산값.
/// - 광각 대비 0.8배 미만은 초광각, 1.5배 초과는 망원으로 분류.
({double wideEq, List<LensSpec> lenses})? autoDetectLenses(
  List<CameraChars> cams,
) {
  final backs = cams.where((c) => c.facing == 'back').toList();
  if (backs.isEmpty) return null;
  final primary = backs.first;
  final wideEq = primary.eq;
  if (wideEq == null) return null;

  final seen = <String, LensSpec>{};
  void add(CameraChars c) {
    final e = c.eq;
    if (e == null) return;
    LensKind kind;
    if (c.kindHint != null) {
      kind = LensKind.parse(c.kindHint);
    } else if (e < wideEq * 0.8) {
      kind = LensKind.ultraWide;
    } else if (e > wideEq * 1.5) {
      kind = LensKind.tele;
    } else {
      kind = LensKind.wide;
    }
    // 거의 같은 환산값(±3%)은 하나로 합친다.
    final key = '${kind.name}:${(e / 2).round()}';
    seen.putIfAbsent(key, () => LensSpec(kind, e, cameraId: c.id));
  }

  for (final c in backs) {
    if (c.physicals.isNotEmpty) {
      for (final p in c.physicals) {
        add(p);
      }
    } else {
      add(c);
    }
  }
  if (!seen.values.any((l) => l.kind == LensKind.wide)) {
    seen['wide:primary'] = LensSpec(
      LensKind.wide,
      wideEq,
      cameraId: primary.id,
    );
  }
  final lenses = seen.values.toList()..sort((a, b) => a.eq.compareTo(b.eq));
  return (wideEq: wideEq, lenses: lenses);
}

// ---------------------------------------------------------------------------
// 보정 결과
// ---------------------------------------------------------------------------

enum CalibrationSource {
  table('기기 표'),
  auto('자동 감지'),
  manual('수동 설정');

  final String label;
  const CalibrationSource(this.label);
}

class DeviceInfo {
  final String platform; // android / ios / other
  final String model; // Build.MODEL 또는 iPhone19,2
  final String manufacturer;
  const DeviceInfo({
    required this.platform,
    required this.model,
    this.manufacturer = '',
  });

  static const unknown = DeviceInfo(platform: 'other', model: '알 수 없음');
}

class CameraCalibration {
  final CalibrationSource source;
  final DeviceInfo device;
  final String? profileName;

  /// 줌 1.0 의 35mm 환산 (기본 후면 카메라).
  final double wideEq;
  final List<LensSpec> lenses;
  final List<CameraChars> raw;

  const CameraCalibration({
    required this.source,
    required this.device,
    required this.wideEq,
    required this.lenses,
    this.profileName,
    this.raw = const [],
  });

  String get deviceLabel => profileName ?? device.model;

  /// Camera2 ID / uniqueID → 환산값 (자동 감지에서 얻은 값).
  double? eqForCameraId(String id) {
    for (final c in raw) {
      if (c.id == id) return c.eq;
      for (final p in c.physicals) {
        if (p.id == id) return p.eq;
      }
    }
    return null;
  }

  /// 우선순위: 수동 강제 > 기기 표 > 자동 감지 > 수동 기본값.
  static CameraCalibration resolve({
    required DeviceInfo device,
    DeviceProfileTable? table,
    List<CameraChars> chars = const [],
    required double manualWideEq,
    bool forceManual = false,
  }) {
    final auto = autoDetectLenses(chars);
    CameraCalibration manual() => CameraCalibration(
      source: CalibrationSource.manual,
      device: device,
      wideEq: manualWideEq,
      lenses: [
        if (auto != null)
          ...auto.lenses
              .where((l) => l.kind != LensKind.wide)
              .map(
                (l) => LensSpec(
                  l.kind,
                  l.eq * manualWideEq / auto.wideEq,
                  cameraId: l.cameraId,
                ),
              ),
        LensSpec(LensKind.wide, manualWideEq),
      ]..sort((a, b) => a.eq.compareTo(b.eq)),
      raw: chars,
    );
    if (forceManual) return manual();
    final p = table?.match(device.platform, device.model);
    if (p != null && p.lenses.isNotEmpty) {
      return CameraCalibration(
        source: CalibrationSource.table,
        device: device,
        profileName: p.name,
        wideEq: p.wide.eq,
        lenses: p.lenses,
        raw: chars,
      );
    }
    if (auto != null && auto.wideEq > 10 && auto.wideEq < 60) {
      return CameraCalibration(
        source: CalibrationSource.auto,
        device: device,
        wideEq: auto.wideEq,
        lenses: auto.lenses,
        raw: chars,
      );
    }
    return manual();
  }
}

/// 셔터음 지역 정책과 볼륨 키 셔터 규칙.
///
/// 법이 셔터음을 강제하는 지역·기기(한국, 일본, 또는
/// `MediaActionSound.mustPlayShutterSound()` /
/// `Camera.CameraInfo.canDisableShutterSound == false`)에서는
/// 벨소리·무음·진동과 관계없이 기본 카메라와 같은 강제 스트림 크기로 낸다
/// (TTA TTAK.KO-06.0063/R2, 대표님 결정 2026-11-23).
/// 그 밖의 지역은 무음·진동에서 소리를 내지 않고, 벨소리 모드에서는
/// 기본 카메라처럼 시스템 효과음 스트림으로 같은 크기의 음원을 재생한다.
///
/// 지역 판단 순서 (앞에서 정해지면 끝):
///   1. SIM 국가 (안드로이드 TelephonyManager.simCountryIso)
///   2. 접속 망 국가 (networkCountryIso, 로밍이면 현재 있는 나라)
///   3. 기기 시간대가 한국/일본이면 해당 국가 (SIM 없는 기기·해외 구매폰 대비)
///   4. 기기 언어 설정의 지역 (ko_KR 의 KR, ja_JP 의 JP)
/// iOS 는 iOS 16부터 통신사 국가를 알 수 없어(CTCarrier 폐기) 3·4 만 쓴다.
/// 기기 강제 플래그는 국가와 별개로 강제 모드를 켠다.
library;

/// 셔터음 재생 방식.
enum ShutterSoundMode {
  /// 벨소리 모드에서만, 시스템 효과음 스트림으로 기본 카메라와 같은 크기로.
  /// 무음·진동에서는 재생하지 않는다.
  followsSystem,

  /// 벨소리·무음·진동 모두 강제 스트림(기본 카메라와 같은 크기)으로 낸다.
  enforced,
}

/// 지역 판단에 쓴 근거 (설정 화면·디버그용).
enum RegionSource { sim, network, timeZone, locale, unknown }

/// 네이티브에서 받은 지역 단서.
class RegionHints {
  final String? simCountry;
  final String? networkCountry;
  final String? timeZone;
  final String? localeRegion;

  /// 기기가 셔터음을 끄지 못하게 하는지.
  /// API 33+: [MediaActionSound.mustPlayShutterSound].
  /// 그 전: 어떤 카메라라도 `canDisableShutterSound == false`.
  /// 모르면 null.
  final bool? deviceForcesShutter;

  const RegionHints({
    this.simCountry,
    this.networkCountry,
    this.timeZone,
    this.localeRegion,
    this.deviceForcesShutter,
  });

  factory RegionHints.fromMap(Map<dynamic, dynamic> m) => RegionHints(
    simCountry: m['simCountry'] as String?,
    networkCountry: m['networkCountry'] as String?,
    timeZone: m['timeZone'] as String?,
    localeRegion: m['localeRegion'] as String?,
    deviceForcesShutter: m['deviceForcesShutter'] as bool?,
  );
}

/// 판단 결과.
class ShutterRegion {
  /// ISO 3166-1 alpha-2 대문자 (예: 'KR'). 모르면 null.
  final String? country;
  final RegionSource source;

  /// 기기가 셔터음을 강제하는지. 모르면 null.
  final bool? deviceForcesShutter;

  const ShutterRegion(this.country, this.source, {this.deviceForcesShutter});

  static const unknown = ShutterRegion(null, RegionSource.unknown);

  bool get isKorea => country == 'KR';
  bool get isJapan => country == 'JP';

  /// 한국·일본, 또는 기기가 셔터음을 강제로 켜 둔 경우.
  bool get requiresShutterSound =>
      deviceForcesShutter == true || isKorea || isJapan;

  ShutterSoundMode get mode => requiresShutterSound
      ? ShutterSoundMode.enforced
      : ShutterSoundMode.followsSystem;

  @override
  String toString() =>
      'ShutterRegion($country, ${source.name}, deviceForces=$deviceForcesShutter)';
}

/// 'kr', ' KR ', 'KR' → 'KR'. 빈 값·'--'·두 글자 영문이 아니면 null.
String? normalizeCountry(String? raw) {
  if (raw == null) return null;
  final v = raw.trim().toUpperCase();
  if (v.length != 2) return null;
  final ok = v.codeUnits.every((c) => c >= 0x41 && c <= 0x5A);
  return ok ? v : null;
}

/// 한국 표준시 시간대 이름.
const kKoreaTimeZones = {'Asia/Seoul', 'ROK'};

/// 일본 표준시 시간대 이름.
const kJapanTimeZones = {'Asia/Tokyo', 'Japan'};

ShutterRegion resolveShutterRegion(RegionHints h) {
  final forced = h.deviceForcesShutter;
  final sim = normalizeCountry(h.simCountry);
  if (sim != null) {
    return ShutterRegion(sim, RegionSource.sim, deviceForcesShutter: forced);
  }
  final net = normalizeCountry(h.networkCountry);
  if (net != null) {
    return ShutterRegion(
      net,
      RegionSource.network,
      deviceForcesShutter: forced,
    );
  }
  final tz = h.timeZone?.trim();
  if (tz != null && kKoreaTimeZones.contains(tz)) {
    return ShutterRegion(
      'KR',
      RegionSource.timeZone,
      deviceForcesShutter: forced,
    );
  }
  if (tz != null && kJapanTimeZones.contains(tz)) {
    return ShutterRegion(
      'JP',
      RegionSource.timeZone,
      deviceForcesShutter: forced,
    );
  }
  final loc = normalizeCountry(h.localeRegion);
  if (loc != null) {
    return ShutterRegion(loc, RegionSource.locale, deviceForcesShutter: forced);
  }
  return ShutterRegion(null, RegionSource.unknown, deviceForcesShutter: forced);
}

/// 촬영 화면에서 볼륨 키를 가로채 시스템 음량이 바뀌지 않게 할지.
/// 카메라가 준비된 현재 촬영 화면(포그라운드)에서만. 설정·편집 화면은 가로채지 않는다.
bool interceptVolumeKeys({
  required bool settingEnabled,
  required bool isCurrentRoute,
  required bool foreground,
  required bool cameraReady,
}) => settingEnabled && isCurrentRoute && foreground && cameraReady;

/// 가로챈 볼륨 키 입력이 사진 한 장을 찍을지.
/// 필름·Pro 시트가 열린 동안은 무시(촬영도 음량 변경도 없음).
/// 길게 눌러 반복되는 이벤트는 한 장만 찍히게 무시한다.
bool fireVolumeShutter({
  required bool intercepting,
  required bool sheetOpen,
  required bool repeat,
}) => intercepting && !sheetOpen && !repeat;

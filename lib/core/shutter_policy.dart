/// 셔터음 지역 정책.
///
/// 한국(KR)에서는 TTA 표준 TTAK.KO-06.0063/R2 '휴대폰 카메라 촬영음'에 맞춰
/// 무음·진동 모드에서도 셔터음을 낸다 (대표님 결정, 2026-11-22 14:56 KST).
/// 그 밖의 지역은 시스템 음량·무음 모드를 따른다.
///
/// 지역 판단 순서 (앞에서 정해지면 끝):
///   1. SIM 국가 (안드로이드 TelephonyManager.simCountryIso)
///   2. 접속 망 국가 (networkCountryIso, 로밍이면 현재 있는 나라)
///   3. 기기 시간대가 Asia/Seoul 이면 KR (SIM 없는 기기·해외 구매폰 대비)
///   4. 기기 언어 설정의 지역 (ko_KR 의 KR)
/// iOS 는 iOS 16부터 통신사 국가를 알 수 없어(CTCarrier 폐기) 3·4 만 쓴다.
library;

/// 셔터음 재생 방식.
enum ShutterSoundMode {
  /// 시스템 음량·무음·진동 모드를 따른다.
  followsSystem,

  /// 무음·진동 모드에서도 표준 크기로 낸다 (한국).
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

  const RegionHints({
    this.simCountry,
    this.networkCountry,
    this.timeZone,
    this.localeRegion,
  });

  factory RegionHints.fromMap(Map<dynamic, dynamic> m) => RegionHints(
    simCountry: m['simCountry'] as String?,
    networkCountry: m['networkCountry'] as String?,
    timeZone: m['timeZone'] as String?,
    localeRegion: m['localeRegion'] as String?,
  );
}

/// 판단 결과.
class ShutterRegion {
  /// ISO 3166-1 alpha-2 대문자 (예: 'KR'). 모르면 null.
  final String? country;
  final RegionSource source;

  const ShutterRegion(this.country, this.source);

  static const unknown = ShutterRegion(null, RegionSource.unknown);

  bool get isKorea => country == 'KR';

  ShutterSoundMode get mode =>
      isKorea ? ShutterSoundMode.enforced : ShutterSoundMode.followsSystem;

  @override
  String toString() => 'ShutterRegion($country, ${source.name})';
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

ShutterRegion resolveShutterRegion(RegionHints h) {
  final sim = normalizeCountry(h.simCountry);
  if (sim != null) return ShutterRegion(sim, RegionSource.sim);
  final net = normalizeCountry(h.networkCountry);
  if (net != null) return ShutterRegion(net, RegionSource.network);
  final tz = h.timeZone?.trim();
  if (tz != null && kKoreaTimeZones.contains(tz)) {
    return const ShutterRegion('KR', RegionSource.timeZone);
  }
  final loc = normalizeCountry(h.localeRegion);
  if (loc != null) return ShutterRegion(loc, RegionSource.locale);
  return ShutterRegion.unknown;
}

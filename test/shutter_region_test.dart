import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/shutter_policy.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/settings_screen.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget home, {Locale locale = const Locale('ko')}) => MaterialApp(
  theme: fcTheme(),
  locale: locale,
  localizationsDelegates: const [
    L.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: kSupportedLocales,
  home: home,
);

ShutterRegion r({String? sim, String? net, String? tz, String? loc}) =>
    resolveShutterRegion(
      RegionHints(
        simCountry: sim,
        networkCountry: net,
        timeZone: tz,
        localeRegion: loc,
      ),
    );

void main() {
  group('normalizeCountry', () {
    test('대소문자·공백 정리, 잘못된 값은 null', () {
      expect(normalizeCountry('kr'), 'KR');
      expect(normalizeCountry(' Kr '), 'KR');
      expect(normalizeCountry(''), isNull);
      expect(normalizeCountry(null), isNull);
      expect(normalizeCountry('--'), isNull); // iOS CTCarrier 폐기 후 값
      expect(normalizeCountry('KOR'), isNull);
      expect(normalizeCountry('1A'), isNull);
    });
  });

  group('resolveShutterRegion 우선순위', () {
    test('SIM 이 KR 이면 KR (다른 단서 무시)', () {
      final x = r(sim: 'kr', net: 'us', tz: 'America/New_York', loc: 'US');
      expect(x.country, 'KR');
      expect(x.source, RegionSource.sim);
      expect(x.mode, ShutterSoundMode.enforced);
    });

    test('한국 SIM 이 아니면 언어가 한국어여도 시스템을 따름 (해외 거주 한국인)', () {
      final x = r(sim: 'us', tz: 'America/New_York', loc: 'KR');
      expect(x.country, 'US');
      expect(x.mode, ShutterSoundMode.followsSystem);
    });

    test('SIM 없음 → 접속 망 국가 (한국 로밍 중인 외국 폰은 망이 KR)', () {
      final x = r(sim: '', net: 'kr', loc: 'US');
      expect(x.country, 'KR');
      expect(x.source, RegionSource.network);
    });

    test('SIM·망 없음(와이파이 전용) + 시간대 Asia/Seoul → KR', () {
      final x = r(tz: 'Asia/Seoul', loc: 'US');
      expect(x.isKorea, isTrue);
      expect(x.source, RegionSource.timeZone);
    });

    test('SIM·망 없음 + 다른 시간대 → 지역 설정', () {
      expect(r(tz: 'America/New_York', loc: 'KR').isKorea, isTrue);
      expect(r(tz: 'America/New_York', loc: 'KR').source, RegionSource.locale);
      expect(r(tz: 'Europe/Paris', loc: 'FR').isKorea, isFalse);
    });

    test('일본: SIM·시간대·지역 설정으로 JP, 강제 모드', () {
      expect(r(sim: 'jp').country, 'JP');
      expect(r(sim: 'jp').isJapan, isTrue);
      expect(r(sim: 'jp').mode, ShutterSoundMode.enforced);
      expect(r(tz: 'Asia/Tokyo').country, 'JP');
      expect(r(tz: 'Asia/Tokyo').source, RegionSource.timeZone);
      expect(r(loc: 'JP').isJapan, isTrue);
    });

    test('기기가 셔터음을 강제하면 국가가 US 여도 강제 모드', () {
      final x = resolveShutterRegion(
        const RegionHints(simCountry: 'us', deviceForcesShutter: true),
      );
      expect(x.country, 'US');
      expect(x.isKorea, isFalse);
      expect(x.deviceForcesShutter, isTrue);
      expect(x.requiresShutterSound, isTrue);
      expect(x.mode, ShutterSoundMode.enforced);
    });

    test('iOS 처럼 SIM/망 단서가 없을 때: 시간대·지역만으로 판단', () {
      expect(r(tz: 'Asia/Seoul').isKorea, isTrue);
      expect(r(loc: 'KR').isKorea, isTrue);
      expect(r(tz: 'America/Los_Angeles', loc: 'US').isKorea, isFalse);
    });

    test('단서가 하나도 없으면 unknown → 시스템을 따름', () {
      final x = r();
      expect(x.country, isNull);
      expect(x.source, RegionSource.unknown);
      expect(x.mode, ShutterSoundMode.followsSystem);
    });

    test('RegionHints.fromMap: 네이티브 맵 키', () {
      final h = RegionHints.fromMap({
        'simCountry': 'kr',
        'networkCountry': null,
        'timeZone': 'Asia/Seoul',
        'localeRegion': 'KR',
        'deviceForcesShutter': true,
      });
      expect(h.simCountry, 'kr');
      expect(h.timeZone, 'Asia/Seoul');
      expect(h.deviceForcesShutter, isTrue);
      expect(resolveShutterRegion(h).isKorea, isTrue);
      expect(resolveShutterRegion(h).mode, ShutterSoundMode.enforced);
    });
  });

  group('AppState 셔터 지역', () {
    Future<AppState> state() async {
      SharedPreferences.setMockInitialValues({});
      return AppState(await SharedPreferences.getInstance());
    }

    test('기본은 unknown → 시스템을 따름', () async {
      final s = await state();
      expect(s.shutterEnforced, isFalse);
    });

    test('refreshShutterRegion: 네이티브 단서로 KR → enforced, 알림', () async {
      final s = await state();
      var n = 0;
      s.addListener(() => n++);
      await s.refreshShutterRegion(
        () async => const RegionHints(simCountry: 'kr'),
      );
      expect(s.shutterEnforced, isTrue);
      expect(n, 1);
    });

    test('네이티브 단서가 비어 있으면 언어 기반 추정을 유지', () async {
      final s = await state();
      s.setShutterRegion(
        resolveShutterRegion(const RegionHints(localeRegion: 'KR')),
      );
      await s.refreshShutterRegion(() async => const RegionHints());
      expect(s.shutterEnforced, isTrue);
      expect(s.shutterRegion.source, RegionSource.locale);
    });

    test('국가 단서 없이 기기 강제만 있어도 강제 모드로 갱신', () async {
      final s = await state();
      await s.refreshShutterRegion(
        () async => const RegionHints(deviceForcesShutter: true),
      );
      expect(s.shutterEnforced, isTrue);
      expect(s.shutterRegion.deviceForcesShutter, isTrue);
    });
  });

  group('설정 문구 = 지역별 동작', () {
    Future<AppState> state(String country) async {
      SharedPreferences.setMockInitialValues({});
      final s = AppState(await SharedPreferences.getInstance());
      s.setShutterRegion(
        resolveShutterRegion(RegionHints(simCountry: country)),
      );
      return s;
    }

    testWidgets('한국: 항상 켬 + 무음·진동 모드에서도', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 2400));
      final s = await state('kr');
      await t.pumpWidget(_app(SettingsScreen(state: s)));
      expect(find.text('항상 켬'), findsOneWidget);
      expect(find.textContaining('무음·진동 모드에서도'), findsOneWidget);
      expect(find.text('시스템 설정'), findsNothing);
    });

    testWidgets('한국 밖(영어): System + follows silent mode', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 2400));
      final s = await state('us');
      await t.pumpWidget(
        _app(SettingsScreen(state: s), locale: const Locale('en')),
      );
      expect(find.text('System'), findsOneWidget);
      expect(
        find.textContaining(
          'Same level as the stock camera when the ringer is on',
        ),
        findsOneWidget,
      );
      expect(find.text('Always on'), findsNothing);
    });

    testWidgets('일본: 항상 켬 + 기본 카메라와 같은 크기', (t) async {
      await t.binding.setSurfaceSize(const Size(360, 2400));
      final s = await state('jp');
      await t.pumpWidget(_app(SettingsScreen(state: s)));
      expect(find.text('항상 켬'), findsOneWidget);
      expect(find.textContaining('기본 카메라와 같은 크기'), findsOneWidget);
      expect(find.textContaining('무음·진동 모드에서도'), findsOneWidget);
      expect(find.text('시스템 설정'), findsNothing);
    });

    test('ko/en 문구: 한국은 무음에서도, 밖은 시스템을 따름', () {
      final ko =
          jsonDecode(File('lib/l10n/app_ko.arb').readAsStringSync()) as Map;
      final en =
          jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map;
      expect(ko['shutterSoundSubKr'], contains('무음·진동 모드에서도'));
      expect(ko['shutterSoundSubKr'], contains('TTA'));
      expect(ko['shutterSoundSubKr'], contains('기본 카메라와 같은 크기'));
      expect(ko['shutterSoundSubEnforced'], contains('기본 카메라와 같은 크기'));
      expect(en['shutterSoundSubKr'], contains('silent'));
      expect(en['shutterSoundSubEnforced'], contains('stock camera'));
      expect(en['shutterAlwaysOn'], 'Always on');
    });
  });

  group('네이티브 구현 = 정책', () {
    final kt = File(
      'android/app/src/main/kotlin/com/aac/primelens/MainActivity.kt',
    ).readAsStringSync();
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();

    test('안드로이드: 강제는 벨소리와 관계없이 강제 스트림, 비강제의 무음은 무음, 단서는 SIM·망·시간대·지역', () {
      expect(kt, contains('FLAG_AUDIBILITY_ENFORCED'));
      expect(kt, contains('USAGE_ALARM'));
      expect(kt, contains('mustPlayShutterSound'));
      expect(kt, contains('canDisableShutterSound'));
      expect(kt, contains('RINGER_MODE_NORMAL'));
      expect(kt, contains('벨소리·무음과 관계없이 강제 스트림'));
      expect(kt, isNot(contains('벨소리 모드에서는 강제 스트림을 쓰지 않는다')));
      expect(kt, contains('simCountryIso'));
      expect(kt, contains('networkCountryIso'));
      expect(kt, contains('shutter_kr.wav'));
      expect(kt, contains('USAGE_ASSISTANCE_SONIFICATION'));
      expect(kt, contains('무음·진동이면 재생하지 않는다'));
      // 사용자 음량 설정을 앱이 바꾸지 않는다
      expect(kt, isNot(contains('setStreamVolume')));
    });

    test('iOS: 한국은 .playback(무음 스위치 무시), 밖은 .ambient', () {
      expect(swift, contains('.playback'));
      expect(swift, contains('.ambient'));
      expect(swift, contains('shutter_kr.wav'));
      expect(swift, contains('getRegionHints'));
    });
  });
}

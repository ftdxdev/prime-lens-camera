import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/shutter_policy.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/camera_screen.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/widgets/film_plate.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_store.dart';

Widget _app(Widget home) => MaterialApp(
  theme: fcTheme(),
  locale: const Locale('ko'),
  navigatorObservers: [cameraRouteObserver],
  localizationsDelegates: const [
    L.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: kSupportedLocales,
  home: home,
);

Future<AppState> _state({bool volumeKey = true}) async {
  SharedPreferences.setMockInitialValues({
    'focal': 35,
    'selected_preset': 'std',
    'volume_key_shutter': volumeKey,
  });
  return AppState(
    await SharedPreferences.getInstance(),
    store: FakeStore(),
    allowDebugPro: false,
  );
}

void main() {
  setUp(() => FcHaptics.enabled = false);

  group('볼륨 키 정책', () {
    test('촬영 화면 + 카메라 준비일 때만 가로채기', () {
      expect(
        interceptVolumeKeys(
          settingEnabled: true,
          isCurrentRoute: true,
          foreground: true,
          cameraReady: true,
        ),
        isTrue,
      );
      expect(
        interceptVolumeKeys(
          settingEnabled: true,
          isCurrentRoute: true,
          foreground: true,
          cameraReady: false,
        ),
        isFalse,
      );
      expect(
        interceptVolumeKeys(
          settingEnabled: true,
          isCurrentRoute: false, // 설정·편집
          foreground: true,
          cameraReady: true,
        ),
        isFalse,
      );
      expect(
        interceptVolumeKeys(
          settingEnabled: false,
          isCurrentRoute: true,
          foreground: true,
          cameraReady: true,
        ),
        isFalse,
      );
      expect(
        interceptVolumeKeys(
          settingEnabled: true,
          isCurrentRoute: true,
          foreground: false,
          cameraReady: true,
        ),
        isFalse,
      );
    });

    test('시트 열림·길게 누르기 반복은 촬영하지 않음', () {
      expect(
        fireVolumeShutter(intercepting: true, sheetOpen: false, repeat: false),
        isTrue,
      );
      expect(
        fireVolumeShutter(intercepting: true, sheetOpen: true, repeat: false),
        isFalse,
      );
      expect(
        fireVolumeShutter(intercepting: true, sheetOpen: false, repeat: true),
        isFalse,
      );
      expect(
        fireVolumeShutter(intercepting: false, sheetOpen: false, repeat: false),
        isFalse,
      );
    });
  });

  group('네이티브 볼륨 키 처리', () {
    test('안드로이드: 업/다운을 가로채고 반복은 한 장만, 음량 API 는 쓰지 않음', () {
      final kt = File(
        'android/app/src/main/kotlin/com/aac/primelens/MainActivity.kt',
      ).readAsStringSync();
      expect(kt, contains('KEYCODE_VOLUME_UP'));
      expect(kt, contains('KEYCODE_VOLUME_DOWN'));
      expect(kt, contains('repeatCount == 0'));
      expect(kt, contains('volumeShutterEnabled'));
      expect(kt, contains('com.aac.primelens/volume'));
      expect(kt, isNot(contains('setStreamVolume')));
      expect(kt, isNot(contains('adjustStreamVolume')));
    });
  });

  group('촬영 화면 위젯', () {
    late List<String> plays;

    setUp(() {
      plays = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.aac.primelens/device'),
            (call) async {
              if (call.method == 'playShutterSound') {
                plays.add(call.method);
                return true;
              }
              return null;
            },
          );
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.aac.primelens/device'),
            null,
          );
    });

    Future<void> pumpCam(WidgetTester t, AppState s) async {
      t.view.physicalSize = const Size(1080, 2400);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      const preview = ColoredBox(
        key: Key('demo-preview'),
        color: Color(0xFF336699),
      );
      await t.pumpWidget(_app(CameraScreen(state: s, demoPreview: preview)));
      await t.pump();
    }

    testWidgets('볼륨 다운 한 번 = 셔터 한 번, 길게 눌러 반복돼도 한 장', (t) async {
      await pumpCam(t, await _state());
      await t.sendKeyDownEvent(LogicalKeyboardKey.audioVolumeDown);
      await t.pump();
      await t.sendKeyRepeatEvent(LogicalKeyboardKey.audioVolumeDown);
      await t.pump();
      await t.sendKeyUpEvent(LogicalKeyboardKey.audioVolumeDown);
      await t.pump();
      await t.pump(FcMotion.blackout);
      await t.idle();
      expect(plays, hasLength(1));
    });

    testWidgets('볼륨 업도 셔터 한 번', (t) async {
      await pumpCam(t, await _state());
      await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeUp);
      await t.pump();
      await t.pump(FcMotion.blackout);
      await t.idle();
      expect(plays, hasLength(1));
    });

    testWidgets('필름 시트가 열려 있으면 볼륨 키는 무시', (t) async {
      await pumpCam(t, await _state());
      await t.tapAt(t.getCenter(find.byType(FilmPlate).first));
      await t.pumpAndSettle();
      expect(find.byType(FilmSheet), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown);
      await t.pump();
      await t.idle();
      expect(plays, isEmpty);
    });

    testWidgets('설정을 끄면 볼륨 키는 셔터가 아님', (t) async {
      await pumpCam(t, await _state(volumeKey: false));
      await t.sendKeyEvent(LogicalKeyboardKey.audioVolumeDown);
      await t.pump();
      await t.idle();
      expect(plays, isEmpty);
    });
  });
}

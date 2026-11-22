// ignore_for_file: invalid_use_of_visible_for_testing_member
// 에뮬레이터 없이 실제 위젯 트리를 렌더링해 PNG 스크린샷을 만든다 (v0.3 "기계식 바디").
// 실행: flutter test screenshot_test/  (기본 `flutter test`에는 포함되지 않음)
// 미리보기 사진은 디자인 목업과 같은 CC0 사진(design/source/img/teakle_alley_cc0.jpg).
// 필름 시트는 번들 샘플(assets/samples, CC0), 편집기는 번들 편집기 샘플을 쓴다.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/calibration.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/data/pro_service.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/camera_screen.dart';
import 'package:focal_cam/ui/editor_screen.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/pro_sheet.dart';
import 'package:focal_cam/ui/widgets/focal_ring.dart';
import 'package:focal_cam/ui/samples.dart';
import 'package:focal_cam/ui/settings_screen.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/thumbs.dart';
import 'package:focal_cam/ui/widgets/film_plate.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support/fake_store.dart';

const _nanum = '/usr/share/fonts/truetype/sand-box/google/Nanum Gothic';

Future<void> _loadFonts() async {
  Future<ByteData> f(String p) async =>
      ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('FcSans')
        ..addFont(f('assets/fonts/IBMPlexSansKR-Regular.ttf'))
        ..addFont(f('assets/fonts/IBMPlexSansKR-SemiBold.ttf')))
      .load();
  await (FontLoader('FcMono')
        ..addFont(f('assets/fonts/IBMPlexMono-Regular.ttf'))
        ..addFont(f('assets/fonts/IBMPlexMono-SemiBold.ttf')))
      .load();
  await (FontLoader('Roboto')
        ..addFont(f('$_nanum/NanumGothic-Regular.ttf'))
        ..addFont(f('$_nanum/NanumGothic-Bold.ttf')))
      .load();
}

final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  final ro = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final im = await ro.toImage(
      pixelRatio: 3,
    ); // 360×800dp @3x = 1080×2400 (목업과 같은 배율)
    final bd = await im.toByteData(format: ui.ImageByteFormat.png);
    await File('screenshots/$name.png').writeAsBytes(bd!.buffer.asUint8List());
  });
}

/// 상태바 24dp 를 흉내 (목업 좌표계와 맞춤).
Widget _wrap(Widget child, {Locale locale = const Locale('ko')}) =>
    RepaintBoundary(
      key: _key,
      child: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          devicePixelRatio: 3,
          padding: EdgeInsets.only(top: 24, bottom: 16),
          viewPadding: EdgeInsets.only(top: 24, bottom: 16),
        ),
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: fcTheme(),
          locale: locale,
          localizationsDelegates: const [
            L.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: kSupportedLocales,
          home: child,
        ),
      ),
    );

void main() {
  setUpAll(_loadFonts);

  /// 기존 화면 스크린샷은 Pro(구매 저장값) 상태로, 무료 화면은 pro: false 로.
  /// 디버그 강제 열기 행은 릴리스처럼 숨긴다.
  Future<AppState> state(
    Map<String, Object> init, {
    bool pro = true,
    ProStore store = const UnavailableProStore(),
  }) async {
    SharedPreferences.setMockInitialValues({
      ...init,
      if (pro) ProService.kEntitledKey: true,
    });
    return AppState(
      await SharedPreferences.getInstance(),
      store: store,
      allowDebugPro: false,
    );
  }

  // 3:4 세로 목업 사진
  final alley = img.decodeJpg(
    File('design/source/img/teakle_alley_cc0.jpg').readAsBytesSync(),
  )!;
  final preview34 = img.copyResize(alley, width: 900);
  final previewPng = Uint8List.fromList(img.encodeJpg(preview34, quality: 90));
  final thumbPng = Uint8List.fromList(
    img.encodeJpg(img.copyResize(alley, width: 160), quality: 85),
  );
  Rgba rgba(int longEdge) {
    final im = img
        .copyResize(alley, height: longEdge)
        .convert(format: img.Format.uint8, numChannels: 4, alpha: 255);
    return Rgba(Uint8List.fromList(im.toUint8List()), im.width, im.height);
  }

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
  }

  final table = DeviceProfileTable.parse(
    File('assets/device_profiles.json').readAsStringSync(),
  );
  CameraCalibration cal(String platform, String model) =>
      CameraCalibration.resolve(
        device: DeviceInfo(platform: platform, model: model),
        table: table,
        manualWideEq: 26,
      );

  final today = AppState.dateKey(DateTime.now());
  const myNeg = Preset(
    id: 'c1',
    name: '내 네거',
    params: FilmParams(
      contrast: 0.1,
      saturation: -0.15,
      warmth: 0.18,
      fade: 0.08,
      grain: 0.2,
    ),
  );

  Future<void> pumpCamera(
    WidgetTester t,
    AppState s, {
    double minZ = 0.6,
    double maxZ = 100,
    Offset? focus,
    Locale locale = const Locale('ko'),
  }) async {
    final preview = Image.memory(
      previewPng,
      fit: BoxFit.cover,
      gaplessPlayback: true,
    );
    await t.pumpWidget(
      _wrap(
        CameraScreen(
          state: s,
          demoPreview: preview,
          demoMinZoom: minZ,
          demoMaxZoom: maxZ,
          demoFocus: focus,
          demoThumbnail: Image.memory(
            thumbPng,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
        ),
        locale: locale,
      ),
    );
    await t.runAsync(() async {
      await precacheImage(MemoryImage(previewPng), _key.currentContext!);
      await precacheImage(MemoryImage(thumbPng), _key.currentContext!);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await t.pump(const Duration(milliseconds: 300));
  }

  // (파일명, 화각, 프리셋, 기기, 최소줌, 최대줌, 오늘 장수, 초점)
  for (final c in [
    (
      'main_35mm_chrome_s26ultra',
      35,
      'chrome',
      'SM-S948N',
      0.6,
      100.0,
      7,
      const Offset(246, 330),
    ),
    (
      'main_75mm_hardmono_flip8_crop',
      75,
      'hardmono',
      'SM-F776N',
      0.5,
      2.0,
      12,
      null,
    ),
    (
      'main_75mm_hardmono_s26ultra',
      75,
      'hardmono',
      'SM-S948N',
      0.6,
      100.0,
      12,
      null,
    ),
    (
      'main_24mm_positive_unknown_limited',
      24,
      'positive',
      'UNKNOWN-1',
      1.0,
      8.0,
      3,
      null,
    ),
    (
      'main_50mm_vivid_s26ultra_en',
      50,
      'vivid',
      'SM-S948N',
      0.6,
      100.0,
      4,
      null,
    ),
  ]) {
    testWidgets('카메라 화면 ${c.$1}', (t) async {
      phone(t);
      final s = await state({
        'focal': c.$2,
        'selected_preset': c.$3,
        'shots_today': c.$7,
        'shots_date': today,
      });
      s.setCalibration(cal('android', c.$4));
      await pumpCamera(
        t,
        s,
        minZ: c.$5,
        maxZ: c.$6,
        focus: c.$8,
        locale: c.$1.endsWith('_en') ? const Locale('en') : const Locale('ko'),
      );
      await _shot(t, c.$1);
    });
  }

  // (파일명, 장면, 언어)
  for (final c in [
    ('film_select_sheet', SampleScene.street, const Locale('ko')),
    ('film_select_sheet_food', SampleScene.food, const Locale('ko')),
    (
      'film_select_sheet_landscape_en',
      SampleScene.landscape,
      const Locale('en'),
    ),
    ('film_select_sheet_mine', SampleScene.mine, const Locale('ko')),
  ]) {
    testWidgets('필름 선택 시트 ${c.$1}', (t) async {
      phone(t);
      final s = await state({
        'focal': 35,
        'selected_preset': 'chrome',
        'shots_today': 7,
        'shots_date': today,
      });
      await s.upsertCustom(myNeg);
      await s.select('chrome');
      s.setCalibration(cal('android', 'SM-S948N'));
      ThumbCache.instance.reset();
      FilmSheet.lastScene = c.$2;
      await t.runAsync(() async {
        // 내 사진 = 목업 골목 사진 (최근 사진 대신)
        ThumbCache.instance.demoSource = rgba(280);
        if (c.$2.isSample) {
          await ThumbCache.instance.ensure(null, [myNeg], scene: c.$2);
        } else {
          await ThumbCache.instance.renderSync(s.allPresets);
        }
      });
      await pumpCamera(t, s, locale: c.$3);
      await t.tap(find.byType(FilmPlate).first, warnIfMissed: false);
      await t.tapAt(t.getCenter(find.byType(FilmPlate).first));
      await t.pumpAndSettle();
      for (var i = 0; i < 10; i++) {
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await t.pump(const Duration(milliseconds: 50));
      }
      await _shot(t, c.$1);
      ThumbCache.instance.reset();
      FilmSheet.lastScene = SampleScene.street;
    });
  }

  testWidgets('편집기', (t) async {
    phone(t);
    final s = await state({});
    late Rgba src;
    await t.runAsync(
      () async => src = loadRgba(
        File(kEditorSampleAsset).readAsBytesSync(),
        longEdge: 900,
      ),
    );
    await t.pumpWidget(
      _wrap(
        EditorScreen(
          state: s,
          demoSource: src,
          initial: kBuiltInPresets.firstWhere((p) => p.id == 'positive'),
        ),
      ),
    );
    for (var i = 0; i < 20; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    await _shot(t, 'editor_positive');
  });

  // ---- v0.5.0 무료 / Pro ----
  Future<AppState> freeCamera(WidgetTester t, {FakeStore? store}) async {
    phone(t);
    final s = await state(
      {
        'focal': 35,
        'selected_preset': 'chrome',
        'shots_today': 3,
        'shots_date': today,
      },
      pro: false,
      store: store ?? FakeStore(),
    );
    await s.pro.init();
    s.setCalibration(cal('android', 'SM-S948N'));
    return s;
  }

  testWidgets('무료 촬영 화면 (잠긴 렌즈 표시)', (t) async {
    final s = await freeCamera(t);
    await pumpCamera(t, s, minZ: 0.6, maxZ: 100, focus: const Offset(246, 330));
    await _shot(t, 'main_35mm_free_locked');
  });

  testWidgets('Pro 시트: 잠긴 50mm 를 눌렀을 때 (ko)', (t) async {
    final s = await freeCamera(t);
    await pumpCamera(t, s, minZ: 0.6, maxZ: 100);
    final ring = t.getCenter(find.byType(FocalRing));
    await t.tapAt(ring + const Offset(64, -4));
    await t.pumpAndSettle();
    expect(find.byType(ProSheet), findsOneWidget);
    await _shot(t, 'pro_sheet_lens50_ko');
  });

  testWidgets('Pro 시트: 잠긴 필름을 눌렀을 때 (en)', (t) async {
    final s = await freeCamera(
      t,
      store: FakeStore(price: r'$2.99', currency: 'USD'),
    );
    ThumbCache.instance.reset();
    FilmSheet.lastScene = SampleScene.street;
    await pumpCamera(t, s, locale: const Locale('en'));
    await t.tapAt(t.getCenter(find.byType(FilmPlate).first));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('film_positive')));
    await t.pumpAndSettle();
    expect(find.byType(ProSheet), findsOneWidget);
    await _shot(t, 'pro_sheet_film_en');
  });

  testWidgets('무료 필름 선택 시트 (자물쇠)', (t) async {
    final s = await freeCamera(t);
    ThumbCache.instance.reset();
    FilmSheet.lastScene = SampleScene.street;
    await pumpCamera(t, s);
    await t.tapAt(t.getCenter(find.byType(FilmPlate).first));
    await t.pumpAndSettle();
    for (var i = 0; i < 5; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    await _shot(t, 'film_select_sheet_free');
  });

  testWidgets('설정: Pro 섹션 (무료)', (t) async {
    phone(t);
    final s = await state({}, pro: false);
    s.setCalibration(cal('android', 'SM-S948N'));
    await t.pumpWidget(_wrap(SettingsScreen(state: s)));
    await t.pump();
    await t.scrollUntilVisible(
      find.text('구매 복원'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.drag(find.byType(Scrollable).first, const Offset(0, -260));
    await t.pump();
    await _shot(t, 'settings_pro_section');
  });

  testWidgets('설정', (t) async {
    phone(t);
    final s = await state({});
    s.setCalibration(
      CameraCalibration.resolve(
        device: const DeviceInfo(platform: 'android', model: 'SM-S948N'),
        table: table,
        manualWideEq: 26,
        chars: [
          CameraChars.fromMap({
            'id': '0',
            'facing': 'back',
            'focalLengths': [6.3],
            'sensorW': 9.8,
            'sensorH': 7.35,
            'logical': true,
            'zoomMin': 0.6,
            'zoomMax': 100.0,
            'physicals': [
              {
                'id': '2',
                'focalLengths': [6.3],
                'sensorW': 9.8,
                'sensorH': 7.35,
              },
              {
                'id': '3',
                'focalLengths': [2.2],
                'sensorW': 5.6,
                'sensorH': 4.2,
              },
            ],
          }),
        ],
      ),
    );
    await t.pumpWidget(_wrap(SettingsScreen(state: s)));
    await t.pump();
    await _shot(t, 'settings');
  });
}

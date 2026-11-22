import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/calibration.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/focal.dart';
import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/widgets/info_strip.dart';
import 'package:focal_cam/ui/widgets/ruler_slider.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

ShotMeta _meta(DateTime at) => ShotMeta(
  focal: 75,
  effectiveFocal: 75,
  lens: '망원',
  digital: 1.47,
  crop: 1.0,
  presetId: 'hardmono',
  presetName: '하드 모노',
  takenAt: at,
);

void main() {
  tearDown(() => AppState.clock = DateTime.now);

  test('오늘 장수: 촬영마다 +1, 자정 지나면 0부터', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    var now = DateTime(2026, 11, 22, 23, 59);
    AppState.clock = () => now;
    final s = AppState(prefs);
    expect(s.shotsToday, 0);
    await s.addRecent('/tmp/a.jpg', meta: _meta(now));
    await s.addRecent('/tmp/b.jpg', meta: _meta(now));
    expect(s.shotsToday, 2);
    expect(AppState(prefs).shotsToday, 2); // 저장됨
    now = DateTime(2026, 11, 23, 0, 1);
    expect(s.shotsToday, 0); // 자정에 초기화
    await s.addRecent('/tmp/c.jpg');
    expect(s.shotsToday, 1);
  });

  test('카운터 표기: 두 자리, 100 이상 99+', () {
    expect(AppState.counterText(0), '00');
    expect(AppState.counterText(7), '07');
    expect(AppState.counterText(99), '99');
    expect(AppState.counterText(100), '99+');
  });

  test('사진 색인(JSON): 저장·복원·삭제', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dir = await Directory.systemTemp.createTemp('fc');
    final f = File('${dir.path}/FC_x.jpg')..writeAsBytesSync([1]);
    final s = AppState(prefs);
    await s.addRecent(f.path, meta: _meta(DateTime(2026, 11, 22, 14, 3)));
    final s2 = AppState(prefs);
    final m = s2.shotIndex[f.path]!;
    expect(m.presetName, '하드 모노');
    expect(m.lens, '망원');
    expect(m.takenAt, DateTime(2026, 11, 22, 14, 3));
    expect(m.exifDescription, contains('lens=tele'));
    await s2.removeRecent(f.path);
    expect(AppState(prefs).shotIndex, isEmpty);
  });

  test('새 설정 기본값: 햅틱·코너·볼륨 키 켬, 셔터음 끄기 옵션 없음(시스템 음량·무음 모드를 따름)', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(await SharedPreferences.getInstance());
    expect(s.hapticsOn, isTrue);
    expect(s.frameCornersOn, isTrue);
    expect(s.volumeKeyShutter, isTrue);
    expect(s.shutterSoundOn, isTrue);
    await s.setVolumeKeyShutter(false);
    expect(
      AppState(await SharedPreferences.getInstance()).volumeKeyShutter,
      isFalse,
    );
  });

  test('EXIF: 35mm 환산 화각, 설명, UserComment, 크기 기록 / 방향 태그 제거', () {
    final src = img.Image(width: 120, height: 90);
    src.exif.imageIfd['Make'] = img.IfdValueAscii('TestMake');
    src.exif.imageIfd.orientation = 1;
    final jpg = Uint8List.fromList(img.encodeJpg(src));
    final out = processJpeg(
      jpg,
      const ProcessOptions(
        params: FilmParams(),
        cropFactor: 1.5,
        description:
            'Prime Lens Camera 75mm (target 75mm) lens=tele film=hardmono',
        focal35: 75,
      ),
    );
    final d = img.decodeJpgExif(out)!;
    expect(d.exifIfd[0xA405]!.toInt(), 75);
    expect(d.imageIfd[0x010E].toString(), contains('lens=tele'));
    expect(d.imageIfd['Make'].toString(), 'TestMake'); // 원본 EXIF 유지
    expect(d.imageIfd.hasOrientation, isFalse);
    final uc = d.exifIfd[0x9286]!.toData();
    expect(String.fromCharCodes(uc.sublist(0, 5)), 'ASCII');
    expect(String.fromCharCodes(uc.sublist(8)), contains('film=hardmono'));
    expect(d.exifIfd[0xA002]!.toInt(), 80);
    expect(d.exifIfd[0xA003]!.toInt(), 60);
  });

  test('정보 스트립 렌즈 표기', () {
    const tele = LensSpec(LensKind.tele, 72);
    const wide = LensSpec(LensKind.wide, 24);
    expect(
      InfoStrip.lensText(
        const ZoomPlan(
          zoom: 1.5,
          cropFactor: 1,
          limitedWide: false,
          effectiveFocal: 35,
          lens: wide,
          digital: 1.46,
        ),
      ),
      '광각 ×1.5',
    );
    expect(
      InfoStrip.lensText(
        const ZoomPlan(
          zoom: 3,
          cropFactor: 1,
          limitedWide: false,
          effectiveFocal: 72,
          lens: tele,
          digital: 1,
        ),
      ),
      '망원 광학',
    );
    expect(
      InfoStrip.semanticsText(
        75,
        const ZoomPlan(
          zoom: 2,
          cropFactor: 1.47,
          limitedWide: false,
          effectiveFocal: 75,
          lens: wide,
          digital: 3.1,
        ),
        false,
      ),
      '75밀리미터 Portrait, 광각 렌즈 3.1배, 크롭 1.47배',
    );
  });

  testWidgets('정보 스트립: 목표와 실제가 다르면 24→26, 최대 광각, 카운터', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: InfoStrip(
            target: 24,
            plan: ZoomPlan(
              zoom: 1,
              cropFactor: 1,
              limitedWide: true,
              effectiveFocal: 26,
            ),
            shotsToday: 7,
          ),
        ),
      ),
    );
    expect(find.text('24'), findsOneWidget);
    expect(find.text('→26'), findsOneWidget);
    expect(find.text('최대 광각'), findsOneWidget);
    expect(find.text('07'), findsOneWidget);
  });

  testWidgets('눈금자 슬라이더: 가로 드래그 상대 이동, 0.01 반올림, 더블탭 초기화', (t) async {
    FcHaptics.enabled = false;
    var v = 0.0;
    await t.binding.setSurfaceSize(const Size(360, 200));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (c, set) => RulerSlider(
              label: '대비',
              value: v,
              resetValue: 0.15,
              onChanged: (n) => set(() => v = n),
            ),
          ),
        ),
      ),
    );
    expect(find.text('0.00'), findsOneWidget);
    // 탭으로는 점프하지 않음
    await t.tapAt(const Offset(340, 40));
    await t.pump(const Duration(milliseconds: 400));
    expect(v, 0);
    // 1dp = 범위(2)/328 → 82dp 오른쪽 = +0.50
    await t.dragFrom(
      const Offset(100, 40),
      const Offset(82 + 18, 0),
    ); // 18 = 터치 슬롭
    await t.pump();
    expect(v, greaterThan(0.3));
    expect((v * 100).roundToDouble() / 100, v);
    expect(find.textContaining('+'), findsOneWidget);
    // 더블탭 → 시작점 값
    await t.tapAt(const Offset(180, 40));
    await t.pump(const Duration(milliseconds: 50));
    await t.tapAt(const Offset(180, 40));
    await t.pumpAndSettle();
    expect(v, 0.15);
    expect(find.text('+0.15'), findsOneWidget);
  });
}

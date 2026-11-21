import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/calibration.dart';
import 'package:focal_cam/core/focal.dart';

final table = DeviceProfileTable.parse(
  File('assets/device_profiles.json').readAsStringSync(),
);

DeviceProfile profile(String platform, String model) {
  final p = table.match(platform, model);
  expect(p, isNotNull, reason: model);
  return p!;
}

/// 안드로이드 논리 카메라 하나로 쓰는 경우의 계획.
ZoomPlan androidPlan(
  String model,
  int target, {
  double minZoom = 0.6,
  double maxZoom = 100,
}) {
  final p = profile('android', model);
  return FocalMapper.planWithCalibration(
    targetEq: target.toDouble(),
    camera: LensInfo(
      id: '0',
      eqFocal: p.wide.eq,
      minZoom: minZoom,
      maxZoom: maxZoom,
      primary: true,
      logical: true,
    ),
    lenses: p.lenses,
  );
}

/// iOS: 물리 렌즈마다 별도 카메라.
ZoomPlan iosPlan(String id, int target) {
  final p = profile('ios', id);
  final cams = [
    for (final l in p.lenses)
      LensInfo(
        id: l.kind.name,
        eqFocal: l.eq,
        minZoom: 1,
        maxZoom: 10,
        primary: l.kind == LensKind.wide,
      ),
  ];
  final cam = FocalMapper.selectCamera(cams, target.toDouble());
  return FocalMapper.planWithCalibration(
    targetEq: target.toDouble(),
    camera: cam,
    lenses: p.lenses,
  );
}

void main() {
  group('35mm 환산 계산', () {
    test('풀프레임 36x24 센서의 50mm 는 50mm', () {
      expect(
        equivalentFocal(focalMm: 50, sensorWmm: 36, sensorHmm: 24),
        closeTo(50, 0.01),
      );
    });

    test('1/1.3" 급 센서(9.8x7.35mm) f=6.3mm ≈ 22mm', () {
      final eq = equivalentFocal(focalMm: 6.3, sensorWmm: 9.8, sensorHmm: 7.35);
      expect(eq, closeTo(22.25, 0.1));
    });

    test('active array 가 픽셀 배열보다 작으면 환산값이 길어진다', () {
      final full = equivalentFocal(focalMm: 5, sensorWmm: 8, sensorHmm: 6);
      final cropped = equivalentFocal(
        focalMm: 5,
        sensorWmm: 8,
        sensorHmm: 6,
        pixelW: 4000,
        pixelH: 3000,
        activeW: 3600,
        activeH: 2700,
      );
      expect(cropped, closeTo(full / 0.9, 1e-9));
    });

    test('잘못된 센서 크기는 예외', () {
      expect(
        () => equivalentFocal(focalMm: 5, sensorWmm: 0, sensorHmm: 0),
        throwsArgumentError,
      );
    });

    test('화각 → 환산 (대각/가로)', () {
      expect(equivalentFromDiagonalFov(85), closeTo(23.6, 0.1));
      expect(equivalentFromDiagonalFov(120), closeTo(12.5, 0.1));
      expect(equivalentFromDiagonalFov(23), closeTo(106.3, 0.2));
      // 가로 화각 73.7° ≈ 24mm (iOS videoFieldOfView 방식)
      expect(equivalentFromHorizontalFov(73.7), closeTo(24, 0.1));
    });
  });

  group('기기 표 (assets/device_profiles.json)', () {
    test('20개 기종: 안드로이드 10 + iOS 10, 모두 광각 렌즈와 출처 포함', () {
      expect(table.devices.length, 20);
      expect(table.devices.where((d) => d.platform == 'android').length, 10);
      expect(table.devices.where((d) => d.platform == 'ios').length, 10);
      for (final d in table.devices) {
        expect(
          d.lenses.where((l) => l.kind == LensKind.wide).length,
          1,
          reason: d.name,
        );
        expect(d.sources, isNotEmpty, reason: d.name);
        expect(
          d.prefixes.isNotEmpty || d.models.isNotEmpty,
          isTrue,
          reason: d.name,
        );
        for (final l in d.lenses) {
          expect(l.eq, inInclusiveRange(10, 130), reason: d.name);
        }
      }
    });

    test('공개 화각(FOV)과 환산값이 12% 이내로 일치', () {
      final raw = File('assets/device_profiles.json').readAsStringSync();
      final j = DeviceProfileTable.parse(raw); // 파싱 확인
      expect(j.devices, isNotEmpty);
      // fov 가 있는 렌즈만 원본 JSON 에서 직접 검사
      final re = RegExp(r'"eq": ([\d.]+), "fov": ([\d.]+)');
      var n = 0;
      for (final m in re.allMatches(raw)) {
        final eq = double.parse(m.group(1)!);
        final fov = double.parse(m.group(2)!);
        final fromFov = equivalentFromDiagonalFov(fov);
        expect(
          (eq - fromFov).abs() / fromFov,
          lessThan(0.12),
          reason: 'eq $eq vs fov $fov (${fromFov.toStringAsFixed(1)})',
        );
        n++;
      }
      expect(n, greaterThan(20));
    });

    test('모델 코드 매칭', () {
      expect(profile('android', 'SM-S948N').name, 'Galaxy S26 Ultra');
      expect(profile('android', 'SM-S9480').name, 'Galaxy S26 Ultra');
      expect(profile('android', 'sm-s948u1').name, 'Galaxy S26 Ultra');
      expect(profile('android', 'SM-S942B').name, 'Galaxy S26');
      expect(profile('android', 'SCG38').name, 'Galaxy S26+');
      expect(profile('android', 'SM-F976B').name, 'Galaxy Z Fold8 Ultra');
      expect(profile('android', 'SM-F971N').name, 'Galaxy Z Fold8');
      expect(profile('android', 'SM-F776N').name, 'Galaxy Z Flip8');
      expect(profile('android', 'Pixel 11 Pro').name, 'Pixel 11 Pro');
      expect(profile('android', 'Pixel 11 Pro XL').name, 'Pixel 11 Pro XL');
      expect(profile('android', 'Pixel 11').name, 'Pixel 11');
      expect(profile('android', '25128PNA1G').name, 'Xiaomi 17 Ultra');
      expect(profile('ios', 'iPhone19,2').name, 'iPhone 18 Pro');
      expect(profile('ios', 'iPhone19,7').name, 'iPhone 18 Pro Max');
      expect(profile('ios', 'iPhone18,5').name, 'iPhone 17e');
      expect(table.match('android', 'SM-A566B'), isNull);
      expect(table.match('android', 'iPhone19,2'), isNull);
      expect(table.match('ios', 'SM-S948N'), isNull);
    });
  });

  group('실제 기기 프로필로 화각 매핑', () {
    test('Galaxy S26 Ultra (논리 카메라 0.6–100배)', () {
      final p24 = androidPlan('SM-S948N', 24);
      expect(p24.lens!.kind, LensKind.wide);
      expect(p24.zoom, closeTo(24 / 23.6, 1e-9));
      expect(p24.effectiveFocal, closeTo(24, 1e-9));

      final p35 = androidPlan('SM-S948N', 35);
      expect(p35.lens!.kind, LensKind.wide);
      expect(p35.digital, closeTo(35 / 23.6, 1e-9));

      final p75 = androidPlan('SM-S948N', 75);
      expect(p75.lens!.eq, 67);
      expect(p75.digital, closeTo(75 / 67, 1e-9));
      expect(p75.needsCrop, isFalse);
    });

    test('Galaxy S26 Ultra 에서 초광각 줌이 막힌 경우 24mm 는 최대 광각으로 제한', () {
      final p = androidPlan('SM-S948N', 24, minZoom: 1, maxZoom: 10);
      expect(p.zoom, closeTo(24 / 23.6, 1e-9));
      expect(p.limitedWide, isFalse); // 23.6 ≤ 24 이므로 광각으로 충분
      final p13 = androidPlan('SM-S948N', 24, minZoom: 1.1, maxZoom: 10);
      expect(p13.limitedWide, isTrue);
    });

    test('최대 줌이 낮으면 75mm 는 크롭', () {
      final p = androidPlan('SM-F971N', 75, minZoom: 0.6, maxZoom: 2);
      expect(p.needsCrop, isTrue);
      expect(p.cropFactor, closeTo(75 / 23 / 2, 1e-9));
      expect(p.effectiveFocal, closeTo(75, 1e-9));
    });

    test('Pixel 11 Pro: 75mm 는 망원(106mm)보다 짧아 광각 3배 디지털', () {
      final p = androidPlan('Pixel 11 Pro', 75);
      expect(p.lens!.kind, LensKind.wide);
      expect(p.digital, closeTo(3, 1e-9));
    });

    test('Xiaomi 17 Ultra: 75mm 는 연속 광학 망원(75–100mm) → 광학', () {
      final p = androidPlan('25128PNA1G', 75);
      expect(p.lens!.kind, LensKind.tele);
      expect(p.digital, 1);
    });

    test('iPhone 17: 24mm 는 초광각 카메라로 전환해 1.85배', () {
      final p = iosPlan('iPhone18,3', 24);
      expect(p.lens!.kind, LensKind.ultraWide);
      expect(p.zoom, closeTo(24 / 13, 1e-9));
      expect(p.effectiveFocal, closeTo(24, 1e-9));
      final p50 = iosPlan('iPhone18,3', 50);
      expect(p50.lens!.kind, LensKind.wide);
      expect(p50.zoom, closeTo(50 / 26, 1e-9));
    });

    test('iPhone 18 Pro: 24mm 는 광각 그대로, 75mm 는 광각 3.1배(망원 100mm 미만)', () {
      final p24 = iosPlan('iPhone19,2', 24);
      expect(p24.lens!.kind, LensKind.wide);
      expect(p24.zoom, closeTo(1, 1e-9));
      final p75 = iosPlan('iPhone19,2', 75);
      expect(p75.lens!.kind, LensKind.wide);
      expect(p75.zoom, closeTo(75 / 24, 1e-9));
    });

    test('iPhone Air (단일 26mm): 24mm 불가 → 26mm 로 제한, 배지에 표시', () {
      final p = iosPlan('iPhone18,4', 24);
      expect(p.limitedWide, isTrue);
      expect(p.effectiveFocal, 26);
      expect(focalBadgeText(24, p, '크롬'), '24→26mm · 광각 (최대 광각) · 크롬');
    });

    test('배지: 목표와 실제가 같으면 mm 한 번만', () {
      final p = androidPlan('SM-S948N', 35);
      expect(focalBadgeText(35, p, '네거'), '35mm · 광각 · 1.5× · 네거');
    });

    test('20개 기종 × 5개 화각 모두 계획이 유효', () {
      for (final d in table.devices) {
        for (final f in kFocalLengths) {
          final p = d.platform == 'ios'
              ? iosPlan(d.models.first, f)
              : androidPlan(
                  d.prefixes.isNotEmpty
                      ? '${d.prefixes.first}N'
                      : d.models.first,
                  f,
                );
          expect(p.lens, isNotNull, reason: '${d.name} $f');
          expect(p.digital, greaterThanOrEqualTo(1), reason: '${d.name} $f');
          if (!p.limitedWide) {
            expect(p.effectiveFocal, closeTo(f, 1e-6), reason: '${d.name} $f');
          }
        }
      }
    });
  });

  group('자동 감지 + 우선순위', () {
    // S26 Ultra 와 비슷한 가짜 Camera2 특성 (논리 카메라 0 + 물리 2,3,4)
    final chars = [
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
            'facing': 'back',
            'focalLengths': [6.3],
            'sensorW': 9.8,
            'sensorH': 7.35,
          },
          {
            'id': '3',
            'facing': 'back',
            'focalLengths': [2.2],
            'sensorW': 5.6,
            'sensorH': 4.2,
          },
          {
            'id': '4',
            'facing': 'back',
            'focalLengths': [6.7],
            'sensorW': 3.6,
            'sensorH': 2.7,
          },
        ],
      }),
      CameraChars.fromMap({
        'id': '1',
        'facing': 'front',
        'focalLengths': [3.0],
        'sensorW': 4.0,
        'sensorH': 3.0,
      }),
    ];

    test('물리 카메라별 환산 + 분류', () {
      final a = autoDetectLenses(chars)!;
      expect(a.wideEq, closeTo(22.25, 0.1));
      expect(a.lenses.map((l) => l.kind).toList(), [
        LensKind.ultraWide,
        LensKind.wide,
        LensKind.tele,
      ]);
      expect(a.lenses.first.eq, closeTo(2.2 * 43.2666 / 7.0, 0.05));
      expect(a.lenses.last.eq, closeTo(6.7 * 43.2666 / 4.5, 0.05));
      expect(a.lenses.last.cameraId, '4');
    });

    test('iOS 가로 화각 입력도 처리', () {
      final c = CameraChars.fromMap({
        'id': 'x',
        'facing': 'back',
        'hfov': 73.7,
        'kind': 'wide',
      });
      expect(c.eq, closeTo(24, 0.1));
    });

    test('표에 있는 기기는 표가 우선', () {
      final c = CameraCalibration.resolve(
        device: const DeviceInfo(platform: 'android', model: 'SM-S948N'),
        table: table,
        chars: chars,
        manualWideEq: 26,
      );
      expect(c.source, CalibrationSource.table);
      expect(c.wideEq, 23.6);
      expect(c.lenses.length, 4);
      expect(c.eqForCameraId('4'), closeTo(64.3, 0.2));
    });

    test('표에 없으면 자동 감지', () {
      final c = CameraCalibration.resolve(
        device: const DeviceInfo(platform: 'android', model: 'SM-A566B'),
        table: table,
        chars: chars,
        manualWideEq: 26,
      );
      expect(c.source, CalibrationSource.auto);
      expect(c.wideEq, closeTo(22.25, 0.1));
    });

    test('자동 감지도 실패하면 수동값', () {
      final c = CameraCalibration.resolve(
        device: const DeviceInfo(platform: 'android', model: 'X'),
        table: table,
        manualWideEq: 25,
      );
      expect(c.source, CalibrationSource.manual);
      expect(c.wideEq, 25);
      expect(c.lenses.single.kind, LensKind.wide);
    });

    test('수동 강제는 표보다 우선하고, 감지된 다른 렌즈는 비율로 맞춘다', () {
      final c = CameraCalibration.resolve(
        device: const DeviceInfo(platform: 'android', model: 'SM-S948N'),
        table: table,
        chars: chars,
        manualWideEq: 24,
        forceManual: true,
      );
      expect(c.source, CalibrationSource.manual);
      expect(c.wideEq, 24);
      final uw = c.lenses.firstWhere((l) => l.kind == LensKind.ultraWide);
      expect(uw.eq, closeTo((2.2 * 43.2666 / 7.0) * 24 / 22.25, 0.1));
    });

    test('selectCamera: 기본 카메라가 도달 못하면 다른 카메라', () {
      const cams = [
        LensInfo(id: '0', eqFocal: 24, minZoom: 1, maxZoom: 10, primary: true),
        LensInfo(id: '2', eqFocal: 13, minZoom: 1, maxZoom: 1),
      ];
      expect(FocalMapper.selectCamera(cams, 24).id, '0');
      expect(FocalMapper.selectCamera(cams, 20).id, '2');
      const logical = [
        LensInfo(
          id: '0',
          eqFocal: 24,
          minZoom: 0.6,
          maxZoom: 10,
          primary: true,
        ),
        LensInfo(id: '2', eqFocal: 13, minZoom: 1, maxZoom: 1),
      ];
      expect(FocalMapper.selectCamera(logical, 20).id, '0');
    });
  });
}

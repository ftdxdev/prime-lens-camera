import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/focal.dart';

void main() {
  group('FocalMapper.plan', () {
    test('범위 안이면 target/base 줌, 크롭 없음', () {
      final p = FocalMapper.plan(
        targetEq: 52,
        baseEq: 26,
        minZoom: 1,
        maxZoom: 10,
      );
      expect(p.zoom, closeTo(2, 1e-9));
      expect(p.needsCrop, isFalse);
      expect(p.limitedWide, isFalse);
      expect(p.effectiveFocal, closeTo(52, 1e-9));
    });

    test('최대 줌 초과 시 줌 고정 + 촬영 후 크롭', () {
      final p = FocalMapper.plan(
        targetEq: 75,
        baseEq: 25,
        minZoom: 1,
        maxZoom: 2,
      );
      expect(p.zoom, 2);
      expect(p.cropFactor, closeTo(1.5, 1e-9));
      expect(p.effectiveFocal, closeTo(75, 1e-9));
      expect(FocalMapper.frameFraction(p), closeTo(1 / 1.5, 1e-9));
    });

    test('초광각 줌(minZoom<1)이 있으면 24mm 가능', () {
      final p = FocalMapper.plan(
        targetEq: 24,
        baseEq: 26,
        minZoom: 0.5,
        maxZoom: 8,
      );
      expect(p.zoom, closeTo(24 / 26, 1e-9));
      expect(p.limitedWide, isFalse);
    });

    test('초광각이 없으면 24mm는 기본 화각으로 제한', () {
      final p = FocalMapper.plan(
        targetEq: 24,
        baseEq: 26,
        minZoom: 1,
        maxZoom: 8,
      );
      expect(p.zoom, 1);
      expect(p.limitedWide, isTrue);
      expect(p.effectiveFocal, 26);
      expect(p.needsCrop, isFalse);
    });

    test('잘못된 줌 범위도 안전하게 처리', () {
      final p = FocalMapper.plan(
        targetEq: 50,
        baseEq: 26,
        minZoom: 0,
        maxZoom: 0,
      );
      expect(p.zoom, 1);
      expect(p.cropFactor, closeTo(50 / 26, 1e-9));
    });
  });

  group('FocalMapper.chooseLens', () {
    const lenses = [
      LensInfo(id: 'uw', eqFocal: 13),
      LensInfo(id: 'w', eqFocal: 26),
      LensInfo(id: 't', eqFocal: 77),
    ];
    test('목표 이하 가장 긴 렌즈', () {
      expect(FocalMapper.chooseLens(lenses, 24).id, 'uw');
      expect(FocalMapper.chooseLens(lenses, 28).id, 'w');
      expect(FocalMapper.chooseLens(lenses, 50).id, 'w');
      expect(FocalMapper.chooseLens(lenses, 75).id, 'w');
      expect(FocalMapper.chooseLens(lenses, 77).id, 't');
    });
    test('모두 목표보다 길면 가장 넓은 렌즈', () {
      expect(FocalMapper.chooseLens([lenses[2]], 24).id, 't');
    });
  });
}

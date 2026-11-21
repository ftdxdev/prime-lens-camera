import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/color_matrix.dart';
import 'package:focal_cam/core/film_params.dart';

void expectRgb(List<double> got, List<double> want, {double eps = 1e-9}) {
  for (var i = 0; i < 3; i++) {
    expect(got[i], closeTo(want[i], eps), reason: 'channel $i');
  }
}

void main() {
  group('ColorMatrix 합성', () {
    test('identity ∘ identity = identity', () {
      expect(
        ColorMatrix.identity.then(ColorMatrix.identity).m,
        ColorMatrix.identity.m,
      );
    });

    test('합성 결과는 순차 적용과 같다', () {
      final a = ColorMatrix.saturation(1.4);
      final b = ColorMatrix.contrast(0.3);
      final c = ColorMatrix.whiteBalance(0.5, -0.2);
      final composed = a.then(b).then(c);
      const px = [0.2, 0.55, 0.8];
      var seq = a.applyRgb(px[0], px[1], px[2]);
      seq = b.applyRgb(seq[0], seq[1], seq[2]);
      seq = c.applyRgb(seq[0], seq[1], seq[2]);
      expectRgb(composed.applyRgb(px[0], px[1], px[2]), seq, eps: 1e-12);
    });

    test('합성은 순서에 의존한다 (오프셋이 있는 경우)', () {
      final a = ColorMatrix.contrast(0.5);
      final b = ColorMatrix.exposure(1);
      expect(a.then(b).m, isNot(equals(b.then(a).m)));
    });

    test('채도 0 은 회색(휘도)을 만든다', () {
      final out = ColorMatrix.saturation(0).applyRgb(1, 0, 0);
      expect(out[0], closeTo(out[1], 1e-12));
      expect(out[1], closeTo(out[2], 1e-12));
      expect(out[0], closeTo(0.2126, 1e-9));
    });

    test('채도 변화는 회색을 바꾸지 않는다', () {
      expectRgb(ColorMatrix.saturation(1.8).applyRgb(0.4, 0.4, 0.4), [
        0.4,
        0.4,
        0.4,
      ]);
    });

    test('대비는 0.5 를 고정점으로 한다', () {
      expectRgb(ColorMatrix.contrast(0.7).applyRgb(0.5, 0.5, 0.5), [
        0.5,
        0.5,
        0.5,
      ]);
      final hi = ColorMatrix.contrast(0.5).applyRgb(0.8, 0.8, 0.8);
      expect(hi[0], greaterThan(0.8));
    });

    test('노출 +1EV 는 2배', () {
      expectRgb(ColorMatrix.exposure(1).applyRgb(0.1, 0.2, 0.3), [
        0.2,
        0.4,
        0.6,
      ]);
    });

    test('따뜻하게 하면 R 증가 B 감소', () {
      final o = ColorMatrix.whiteBalance(1, 0).applyRgb(0.5, 0.5, 0.5);
      expect(o[0], greaterThan(0.5));
      expect(o[2], lessThan(0.5));
    });

    test('흑백 행렬은 세 채널이 같다', () {
      for (final f in MonoFilter.values) {
        final o = ColorMatrix.mono(f).applyRgb(0.9, 0.3, 0.1);
        expect(o[0], closeTo(o[1], 1e-12));
        expect(o[1], closeTo(o[2], 1e-12));
        final w = ColorMatrix.monoWeights(f);
        expect(w.reduce((a, b) => a + b), closeTo(1, 1e-9));
      }
    });

    test('스플릿 톤: 검정엔 섀도색, 흰색엔 하이라이트색 오프셋', () {
      final m = ColorMatrix.splitTone(0, 1, 240, 1); // 섀도 레드, 하이라이트 블루
      final black = m.applyRgb(0, 0, 0);
      expect(black[0], greaterThan(0));
      final white = m.applyRgb(1, 1, 1);
      expect(white[2], greaterThan(1));
    });

    test('중립 파라미터는 항등 행렬', () {
      final m = ColorMatrix.fromParams(FilmParams.neutral);
      for (var i = 0; i < 20; i++) {
        expect(m.m[i], closeTo(ColorMatrix.identity.m[i], 1e-12));
      }
    });

    test('Flutter 변환은 오프셋에 255를 곱한다', () {
      final f = ColorMatrix.contrast(0.5).toFlutter();
      expect(f.length, 20);
      expect(f[4], closeTo(0.5 * (1 - 1.5) * 255, 1e-9));
      expect(f[0], 1.5);
    });
  });

  group('FilmParams JSON', () {
    test('왕복 변환', () {
      const p = FilmParams(
        contrast: 0.3,
        mono: true,
        monoFilter: MonoFilter.red,
        grain: 0.4,
        shadowHue: 180,
        shadowTintAmount: 0.2,
      );
      expect(FilmParams.fromJson(p.toJson()), p);
    });

    test('누락/잘못된 필드는 기본값', () {
      final p = FilmParams.fromJson({'contrast': 'x', 'monoFilter': 'nope'});
      expect(p, FilmParams.neutral);
    });
  });
}

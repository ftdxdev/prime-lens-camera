import 'dart:math' as math;

import 'film_params.dart';

/// 4x5 RGBA 색 행렬 (Flutter ColorFilter.matrix와 같은 행 우선 배치).
/// 오프셋(5번째 열)은 0..1 정규화 단위로 보관하고, Flutter용으로 변환할 때 255를 곱한다.
class ColorMatrix {
  final List<double> m; // length 20

  ColorMatrix(List<double> values)
    : assert(values.length == 20),
      m = List<double>.unmodifiable(values);

  static final ColorMatrix identity = ColorMatrix(const [
    1, 0, 0, 0, 0, //
    0, 1, 0, 0, 0, //
    0, 0, 1, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  double at(int row, int col) => m[row * 5 + col];

  /// `this` 를 먼저 적용하고 그 다음 [next] 를 적용하는 합성 행렬 (next ∘ this).
  ColorMatrix then(ColorMatrix next) {
    final out = List<double>.filled(20, 0);
    for (var r = 0; r < 4; r++) {
      for (var c = 0; c < 5; c++) {
        var v = 0.0;
        for (var k = 0; k < 4; k++) {
          v += next.at(r, k) * at(k, c);
        }
        if (c == 4) v += next.at(r, 4);
        out[r * 5 + c] = v;
      }
    }
    return ColorMatrix(out);
  }

  /// RGB(0..1) 한 픽셀에 적용. 클램프하지 않음.
  List<double> applyRgb(double r, double g, double b) {
    return [
      m[0] * r + m[1] * g + m[2] * b + m[4],
      m[5] * r + m[6] * g + m[7] * b + m[9],
      m[10] * r + m[11] * g + m[12] * b + m[14],
    ];
  }

  /// Flutter `ColorFilter.matrix` 용 값 (오프셋 0..255 단위).
  List<double> toFlutter() {
    final out = List<double>.of(m);
    for (final i in [4, 9, 14, 19]) {
      out[i] = out[i] * 255.0;
    }
    return out;
  }

  // ---- 기본 행렬들 ----

  static const _lr = 0.2126, _lg = 0.7152, _lb = 0.0722;

  static ColorMatrix scale(double r, double g, double b) => ColorMatrix([
    r, 0, 0, 0, 0, //
    0, g, 0, 0, 0, //
    0, 0, b, 0, 0, //
    0, 0, 0, 1, 0, //
  ]);

  static ColorMatrix exposure(double ev) {
    final s = math.pow(2.0, ev).toDouble();
    return scale(s, s, s);
  }

  /// 대비: 0.5 기준 피벗. amount -1..1 → 배율 0..2 (지수형 곡선).
  static ColorMatrix contrast(double amount) {
    final c = amount >= 0 ? 1 + amount : 1 + amount * 0.7;
    final o = 0.5 * (1 - c);
    return ColorMatrix([
      c, 0, 0, 0, o, //
      0, c, 0, 0, o, //
      0, 0, c, 0, o, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// 채도: s=0 흑백, s=1 원본, s>1 강조.
  static ColorMatrix saturation(double s) {
    final ir = (1 - s) * _lr, ig = (1 - s) * _lg, ib = (1 - s) * _lb;
    return ColorMatrix([
      ir + s, ig, ib, 0, 0, //
      ir, ig + s, ib, 0, 0, //
      ir, ig, ib + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// 색온도/틴트를 RGB 게인으로 근사.
  static ColorMatrix whiteBalance(double warmth, double tint) {
    final r = 1 + 0.12 * warmth + 0.04 * tint;
    final g = 1 - 0.08 * tint;
    final b = 1 - 0.12 * warmth + 0.04 * tint;
    return scale(r, g, b);
  }

  /// 흑백 변환 (컬러 필터에 따른 채널 가중치).
  static ColorMatrix mono(MonoFilter f) {
    final w = monoWeights(f);
    return ColorMatrix([
      w[0], w[1], w[2], 0, 0, //
      w[0], w[1], w[2], 0, 0, //
      w[0], w[1], w[2], 0, 0, //
      0, 0, 0, 1, 0, //
    ]);
  }

  static List<double> monoWeights(MonoFilter f) {
    switch (f) {
      case MonoFilter.none:
        return const [_lr, _lg, _lb];
      case MonoFilter.yellow:
        return const [0.35, 0.60, 0.05];
      case MonoFilter.red:
        return const [0.60, 0.35, 0.05];
      case MonoFilter.green:
        return const [0.15, 0.75, 0.10];
    }
  }

  /// 블랙 페이드: out = x*(1-f*0.25) + f*0.12 (블랙을 들어올리고 화이트는 거의 유지)
  static ColorMatrix fade(double f) {
    final k = 1 - f * 0.15;
    final o = f * 0.12;
    return ColorMatrix([
      k, 0, 0, 0, o, //
      0, k, 0, 0, o, //
      0, 0, k, 0, o, //
      0, 0, 0, 1, 0, //
    ]);
  }

  /// 스플릿 톤: out = rgb + tS*(1-L) + tH*L. L이 선형이므로 정확히 행렬로 표현된다.
  static ColorMatrix splitTone(
    double shadowHue,
    double shadowAmt,
    double hiHue,
    double hiAmt,
  ) {
    final ts = hueToOffset(shadowHue, shadowAmt * 0.12);
    final th = hueToOffset(hiHue, hiAmt * 0.12);
    final d = [th[0] - ts[0], th[1] - ts[1], th[2] - ts[2]];
    const l = [_lr, _lg, _lb];
    final out = <double>[];
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        out.add((r == c ? 1.0 : 0.0) + d[r] * l[c]);
      }
      out.add(0);
      out.add(ts[r]);
    }
    out.addAll([0, 0, 0, 1, 0]);
    return ColorMatrix(out);
  }

  /// 색상환 hue 를 평균 0인 RGB 오프셋으로 변환 (밝기 변화 최소화).
  static List<double> hueToOffset(double hueDeg, double amount) {
    final h = hueDeg * math.pi / 180;
    final r = math.cos(h);
    final g = math.cos(h - 2 * math.pi / 3);
    final b = math.cos(h + 2 * math.pi / 3);
    return [r * amount, g * amount, b * amount];
  }

  /// 파라미터 전체의 선형 부분을 하나의 행렬로 합성.
  /// 적용 순서: 노출 → 화이트밸런스 → 채도/흑백 → 스플릿톤 → 대비 → 페이드
  static ColorMatrix fromParams(FilmParams p) {
    var m = exposure(p.exposure).then(whiteBalance(p.warmth, p.tint));
    if (p.mono) {
      m = m.then(mono(p.monoFilter));
    } else {
      m = m.then(saturation(1 + p.saturation));
    }
    if (p.shadowTintAmount > 0 || p.highlightTintAmount > 0) {
      m = m.then(
        splitTone(
          p.shadowHue,
          p.shadowTintAmount,
          p.highlightHue,
          p.highlightTintAmount,
        ),
      );
    }
    m = m.then(contrast(p.contrast));
    if (p.fade > 0) m = m.then(fade(p.fade));
    return m;
  }

  /// 라이브 프리뷰용: 선형 행렬 + 하이라이트/섀도를 밝기·대비로 대충 근사.
  static ColorMatrix previewFromParams(FilmParams p) {
    final approxContrast = (p.highlights - p.shadows) * 0.15 + p.clarity * 0.08;
    final approxBright = (p.highlights + p.shadows) * 0.04;
    var m = fromParams(p).then(contrast(approxContrast));
    if (approxBright != 0) {
      m = m.then(
        ColorMatrix([
          1, 0, 0, 0, approxBright, //
          0, 1, 0, 0, approxBright, //
          0, 0, 1, 0, approxBright, //
          0, 0, 0, 1, 0, //
        ]),
      );
    }
    return m;
  }
}

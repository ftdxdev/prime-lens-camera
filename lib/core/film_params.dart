/// 필름 룩 파라미터. 모든 값은 정규화된 범위(-1..1 또는 0..1)를 사용한다.
class FilmParams {
  /// 노출 보정 (EV, -2..2)
  final double exposure;

  /// 대비 (-1..1)
  final double contrast;

  /// 채도 (-1..1, -1 = 흑백)
  final double saturation;

  /// 색온도 (-1 차갑게 .. 1 따뜻하게)
  final double warmth;

  /// 틴트 (-1 그린 .. 1 마젠타)
  final double tint;

  /// 하이라이트 톤 (-1 눌러줌 .. 1 밝게)
  final double highlights;

  /// 섀도 톤 (-1 깊게 .. 1 들어올림)
  final double shadows;

  /// 블랙 페이드(물빠진 블랙) 0..1
  final double fade;

  /// 클래리티(국부 대비) -1..1
  final double clarity;

  /// 그레인 0..1
  final double grain;

  /// 그레인 입자 크기 1..3
  final double grainSize;

  /// 비네팅 0..1
  final double vignette;

  /// 흑백 모드
  final bool mono;

  /// 흑백 컬러 필터 (none/yellow/red/green)
  final MonoFilter monoFilter;

  /// 섀도 색조 (hue 0..360, 양 0..1)
  final double shadowHue;
  final double shadowTintAmount;

  /// 하이라이트 색조
  final double highlightHue;
  final double highlightTintAmount;

  const FilmParams({
    this.exposure = 0,
    this.contrast = 0,
    this.saturation = 0,
    this.warmth = 0,
    this.tint = 0,
    this.highlights = 0,
    this.shadows = 0,
    this.fade = 0,
    this.clarity = 0,
    this.grain = 0,
    this.grainSize = 1.5,
    this.vignette = 0,
    this.mono = false,
    this.monoFilter = MonoFilter.none,
    this.shadowHue = 200,
    this.shadowTintAmount = 0,
    this.highlightHue = 40,
    this.highlightTintAmount = 0,
  });

  static const neutral = FilmParams();

  FilmParams copyWith({
    double? exposure,
    double? contrast,
    double? saturation,
    double? warmth,
    double? tint,
    double? highlights,
    double? shadows,
    double? fade,
    double? clarity,
    double? grain,
    double? grainSize,
    double? vignette,
    bool? mono,
    MonoFilter? monoFilter,
    double? shadowHue,
    double? shadowTintAmount,
    double? highlightHue,
    double? highlightTintAmount,
  }) {
    return FilmParams(
      exposure: exposure ?? this.exposure,
      contrast: contrast ?? this.contrast,
      saturation: saturation ?? this.saturation,
      warmth: warmth ?? this.warmth,
      tint: tint ?? this.tint,
      highlights: highlights ?? this.highlights,
      shadows: shadows ?? this.shadows,
      fade: fade ?? this.fade,
      clarity: clarity ?? this.clarity,
      grain: grain ?? this.grain,
      grainSize: grainSize ?? this.grainSize,
      vignette: vignette ?? this.vignette,
      mono: mono ?? this.mono,
      monoFilter: monoFilter ?? this.monoFilter,
      shadowHue: shadowHue ?? this.shadowHue,
      shadowTintAmount: shadowTintAmount ?? this.shadowTintAmount,
      highlightHue: highlightHue ?? this.highlightHue,
      highlightTintAmount: highlightTintAmount ?? this.highlightTintAmount,
    );
  }

  Map<String, dynamic> toJson() => {
        'exposure': exposure,
        'contrast': contrast,
        'saturation': saturation,
        'warmth': warmth,
        'tint': tint,
        'highlights': highlights,
        'shadows': shadows,
        'fade': fade,
        'clarity': clarity,
        'grain': grain,
        'grainSize': grainSize,
        'vignette': vignette,
        'mono': mono,
        'monoFilter': monoFilter.name,
        'shadowHue': shadowHue,
        'shadowTintAmount': shadowTintAmount,
        'highlightHue': highlightHue,
        'highlightTintAmount': highlightTintAmount,
      };

  factory FilmParams.fromJson(Map<String, dynamic> j) {
    double d(String k, double def) {
      final v = j[k];
      return v is num ? v.toDouble() : def;
    }

    return FilmParams(
      exposure: d('exposure', 0),
      contrast: d('contrast', 0),
      saturation: d('saturation', 0),
      warmth: d('warmth', 0),
      tint: d('tint', 0),
      highlights: d('highlights', 0),
      shadows: d('shadows', 0),
      fade: d('fade', 0),
      clarity: d('clarity', 0),
      grain: d('grain', 0),
      grainSize: d('grainSize', 1.5),
      vignette: d('vignette', 0),
      mono: j['mono'] == true,
      monoFilter: MonoFilter.values.firstWhere(
        (m) => m.name == j['monoFilter'],
        orElse: () => MonoFilter.none,
      ),
      shadowHue: d('shadowHue', 200),
      shadowTintAmount: d('shadowTintAmount', 0),
      highlightHue: d('highlightHue', 40),
      highlightTintAmount: d('highlightTintAmount', 0),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is FilmParams && _mapEq(toJson(), other.toJson());

  @override
  int get hashCode => Object.hashAll(toJson().values);

  static bool _mapEq(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (a.length != b.length) return false;
    for (final k in a.keys) {
      if (a[k] != b[k]) return false;
    }
    return true;
  }
}

enum MonoFilter {
  none('없음'),
  yellow('옐로'),
  red('레드'),
  green('그린');

  final String label;
  const MonoFilter(this.label);
}

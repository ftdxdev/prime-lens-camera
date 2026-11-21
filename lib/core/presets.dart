import 'film_params.dart';

class Preset {
  final String id;
  final String name;
  final String description;
  final FilmParams params;
  final bool builtIn;

  const Preset({
    required this.id,
    required this.name,
    this.description = '',
    required this.params,
    this.builtIn = false,
  });

  Preset copyWith({String? id, String? name, String? description, FilmParams? params, bool? builtIn}) =>
      Preset(
        id: id ?? this.id,
        name: name ?? this.name,
        description: description ?? this.description,
        params: params ?? this.params,
        builtIn: builtIn ?? this.builtIn,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'params': params.toJson(),
      };

  factory Preset.fromJson(Map<String, dynamic> j) => Preset(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? '내 필터',
        description: (j['description'] as String?) ?? '',
        params: FilmParams.fromJson(
            (j['params'] as Map?)?.cast<String, dynamic>() ?? const {}),
      );
}

/// 기본 제공 필름 룩. 특정 브랜드 시뮬레이션의 "느낌"을 참고한 독자적인 근사치이며 상표명을 쓰지 않는다.
const List<Preset> kBuiltInPresets = [
  Preset(
    id: 'std',
    name: '스탠다드',
    description: '보정 없는 기본',
    builtIn: true,
    params: FilmParams(),
  ),
  Preset(
    id: 'chrome',
    name: '크롬',
    description: '차분한 채도, 단단한 섀도의 다큐 톤',
    builtIn: true,
    params: FilmParams(
      saturation: -0.32,
      contrast: 0.15,
      highlights: -0.2,
      shadows: -0.2,
      warmth: -0.04,
      shadowHue: 190,
      shadowTintAmount: 0.25,
      highlightHue: 45,
      highlightTintAmount: 0.1,
      fade: 0.04,
    ),
  ),
  Preset(
    id: 'vivid',
    name: '비비드',
    description: '진한 채도와 깊은 대비의 풍경용',
    builtIn: true,
    params: FilmParams(
      saturation: 0.45,
      contrast: 0.25,
      shadows: -0.2,
      highlights: -0.05,
      warmth: 0.04,
      tint: 0.03,
      clarity: 0.1,
    ),
  ),
  Preset(
    id: 'neg',
    name: '네거',
    description: '청록 섀도·따뜻한 하이라이트의 네거티브 필름 톤',
    builtIn: true,
    params: FilmParams(
      saturation: -0.12,
      contrast: 0.22,
      highlights: -0.25,
      shadows: -0.25,
      warmth: -0.04,
      tint: 0.06,
      shadowHue: 175,
      shadowTintAmount: 0.4,
      highlightHue: 30,
      highlightTintAmount: 0.25,
      fade: 0.08,
      grain: 0.15,
    ),
  ),
  Preset(
    id: 'cine',
    name: '시네',
    description: '낮은 대비·낮은 채도의 영화 톤',
    builtIn: true,
    params: FilmParams(
      saturation: -0.35,
      contrast: -0.22,
      shadows: 0.2,
      highlights: -0.25,
      shadowHue: 190,
      shadowTintAmount: 0.2,
      fade: 0.05,
    ),
  ),
  Preset(
    id: 'mono',
    name: '모노',
    description: '고운 입자의 섬세한 흑백',
    builtIn: true,
    params: FilmParams(
      mono: true,
      monoFilter: MonoFilter.yellow,
      contrast: 0.2,
      shadows: -0.1,
      highlights: -0.05,
      clarity: 0.15,
      grain: 0.3,
      grainSize: 1.2,
    ),
  ),
  Preset(
    id: 'positive',
    name: '포지티브',
    description: '선명하고 따뜻한 슬라이드 필름 느낌',
    builtIn: true,
    params: FilmParams(
      saturation: 0.25,
      contrast: 0.15,
      warmth: 0.1,
      tint: 0.05,
      highlights: -0.1,
      highlightHue: 35,
      highlightTintAmount: 0.2,
      shadowHue: 215,
      shadowTintAmount: 0.15,
      vignette: 0.2,
    ),
  ),
  Preset(
    id: 'negative',
    name: '네거티브',
    description: '부드러운 대비, 물빠진 컬러',
    builtIn: true,
    params: FilmParams(
      saturation: -0.25,
      contrast: -0.15,
      fade: 0.15,
      warmth: 0.2,
      tint: -0.06,
      shadows: 0.15,
      highlights: -0.2,
      shadowHue: 160,
      shadowTintAmount: 0.25,
      highlightHue: 50,
      highlightTintAmount: 0.3,
      grain: 0.1,
    ),
  ),
  Preset(
    id: 'hardmono',
    name: '하드 모노',
    description: '강한 대비·거친 입자의 스트리트 흑백',
    builtIn: true,
    params: FilmParams(
      mono: true,
      monoFilter: MonoFilter.red,
      contrast: 0.8,
      shadows: -0.3,
      highlights: 0.2,
      clarity: 0.3,
      grain: 0.55,
      grainSize: 2.2,
      vignette: 0.45,
    ),
  ),
];

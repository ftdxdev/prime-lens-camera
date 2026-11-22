// 다국어 도우미: 기기 언어가 한국어면 한국어, 아니면 영어.
import 'package:flutter/widgets.dart';

import '../core/calibration.dart';
import '../core/film_params.dart';
import '../core/presets.dart';
import 'app_localizations.dart';

export 'app_localizations.dart' show L;

const kBrand = 'Prime Lens Camera';
const kAlbum = 'Prime Lens';

/// 위젯 트리에 L 이 없으면(테스트 등) 한국어로.
L l10n(BuildContext context) => L.of(context) ?? lookupL(const Locale('ko'));

L get koL => lookupL(const Locale('ko'));

/// 기기 언어 목록의 첫 번째가 한국어면 ko, 아니면 en.
Locale resolveAppLocale(List<Locale>? device) {
  final first = (device == null || device.isEmpty) ? null : device.first;
  return first?.languageCode == 'ko' ? const Locale('ko') : const Locale('en');
}

const kSupportedLocales = [Locale('ko'), Locale('en')];

/// 화각 별칭: 24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait.
String focalAlias(L l, int mm) => switch (mm) {
  24 => l.alias24,
  28 => l.alias28,
  35 => l.alias35,
  50 => l.alias50,
  75 => l.alias75,
  _ => '',
};

String presetName(L l, Preset p) {
  if (!p.builtIn) return p.name;
  return switch (p.id) {
    'std' => l.film_std,
    'chrome' => l.film_chrome,
    'vivid' => l.film_vivid,
    'neg' => l.film_neg,
    'cine' => l.film_cine,
    'mono' => l.film_mono,
    'positive' => l.film_positive,
    'negative' => l.film_negative,
    'hardmono' => l.film_hardmono,
    _ => p.name,
  };
}

String presetDescription(L l, Preset p) {
  if (!p.builtIn) return p.description;
  return switch (p.id) {
    'std' => l.film_std_d,
    'chrome' => l.film_chrome_d,
    'vivid' => l.film_vivid_d,
    'neg' => l.film_neg_d,
    'cine' => l.film_cine_d,
    'mono' => l.film_mono_d,
    'positive' => l.film_positive_d,
    'negative' => l.film_negative_d,
    'hardmono' => l.film_hardmono_d,
    _ => p.description,
  };
}

String lensKindLabel(L l, LensKind k) => switch (k) {
  LensKind.ultraWide => l.lensUltraWide,
  LensKind.wide => l.lensWide,
  LensKind.tele => l.lensTele,
};

/// LensSpec 표기: `광각 24mm`, `망원 67–111mm`.
String lensSpecLabel(L l, LensSpec s) {
  String f(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  final mm = s.kind == LensKind.tele
      ? (s.eqMax != null
            ? '${s.eq.round()}–${s.eqMax!.round()}mm'
            : '${s.eq.round()}mm')
      : '${f(s.eq)}mm';
  return '${lensKindLabel(l, s.kind)} $mm';
}

String sourceLabel(L l, CalibrationSource s) => switch (s) {
  CalibrationSource.table => l.srcTable,
  CalibrationSource.auto => l.srcAuto,
  CalibrationSource.manual => l.srcManual,
};

String monoLabel(L l, MonoFilter f) => switch (f) {
  MonoFilter.none => l.monoNone,
  MonoFilter.yellow => l.monoYellow,
  MonoFilter.red => l.monoRed,
  MonoFilter.green => l.monoGreen,
};

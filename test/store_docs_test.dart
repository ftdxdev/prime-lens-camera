import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/pro.dart';

/// 상표 금지어 (스토어 문구·앱 문자열). 대소문자 무시, 영문은 단어 경계.
const _banned = [
  'fujifilm',
  'fuji',
  'velvia',
  'provia',
  'acros',
  'classic chrome',
  'ricoh',
  'gr',
  'kodak',
  'portra',
  'ektar',
  'leica',
  'hasselblad',
  'polaroid',
  'instax',
  'ilford',
  'lomo',
  'contax',
  'nikon',
  'canon',
  'lumix',
  'olympus',
  'pentax',
  'cinestill',
  '후지',
  '벨비아',
  '프로비아',
  '아크로스',
  '클래식 크롬',
  '리코',
  '코닥',
  '포트라',
  '라이카',
  '핫셀',
  '폴라로이드',
  '인스탁스',
  '일포드',
  '니콘',
  '캐논',
];

List<String> _hits(String text) {
  final low = text.toLowerCase();
  return [
    for (final w in _banned)
      if (RegExp(r'[a-z]').hasMatch(w)
          ? RegExp('\\b${RegExp.escape(w)}\\b').hasMatch(low)
          : low.contains(w))
        w,
  ];
}

/// '## 제목' 다음 첫 코드 블록 내용.
List<String> _blocks(String md) =>
    RegExp(r'```\n([\s\S]*?)\n```')
        .allMatches(md)
        .map((m) => m.group(1)!)
        .toList();

(int, int, int) _pngIhdr(String path) {
  final b = File(path).readAsBytesSync();
  expect(b.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10], reason: path);
  final w = (b[16] << 24) | (b[17] << 16) | (b[18] << 8) | b[19];
  final h = (b[20] << 24) | (b[21] << 16) | (b[22] << 8) | b[23];
  expect(b[24], 8, reason: path);
  return (w, h, b[25]); // color type: 2=RGB, 6=RGBA
}

void main() {
  for (final lang in ['ko', 'en']) {
    test('스토어 등록정보 $lang: 제목 ≤30, 간단 설명 ≤80, 자세한 설명 ≤4000, 상표 없음', () {
      final md = File('store/listing-$lang.md').readAsStringSync();
      final b = _blocks(md);
      expect(b.length, greaterThanOrEqualTo(3));
      final (title, short, full) = (b[0], b[1], b[2]);
      expect(title.runes.length, lessThanOrEqualTo(30), reason: title);
      expect(short.runes.length, lessThanOrEqualTo(80), reason: short);
      expect(full.runes.length, lessThanOrEqualTo(4000));
      expect(title, startsWith('Prime Lens Camera'));
      expect(_hits(md), isEmpty);
      // 무료/Pro 범위가 문구에 맞게 들어가 있는지
      expect(full, contains('35mm'));
      expect(full, contains(lang == 'ko' ? '1회 구매' : 'one-time purchase'));
    });
  }

  test('앱 문자열(ko/en ARB)에 상표 없음', () {
    for (final f in ['lib/l10n/app_ko.arb', 'lib/l10n/app_en.arb']) {
      expect(_hits(File(f).readAsStringSync()), isEmpty, reason: f);
    }
  });

  test('개인정보처리방침: 한/영, 수집 없음, 결제는 스토어, 연락처 TODO 표시', () {
    final md = File('store/privacy-policy.md').readAsStringSync();
    expect(md, contains('## 한국어'));
    expect(md, contains('## English'));
    expect(md, contains('수집하지 않습니다'));
    expect(md, contains('does not collect'));
    expect(md, contains('Google Play'));
    expect(md, contains('App Store'));
    expect(md, contains('ftdxdev@gmail.com'));
    expect(md, isNot(contains('TODO-CONTACT')));
    expect(_hits(md), isEmpty);
  });

  test('출시 문서: 상품 id 가 코드와 같고, 키·비밀은 저장소에 없음', () {
    final release = File('store/RELEASE.md').readAsStringSync();
    expect(release, contains('`$kProProductId`'));
    for (final f in ['store/data-safety.md', 'store/content-rating.md']) {
      expect(File(f).existsSync(), isTrue, reason: f);
    }
    // 서명 키 파일이 추적되지 않아야 함
    final tracked = Process.runSync('git', ['ls-files']).stdout as String;
    for (final line in tracked.split('\n')) {
      expect(
        line.endsWith('.jks') ||
            line.endsWith('.keystore') ||
            line.endsWith('key.properties'),
        isFalse,
        reason: line,
      );
    }
  });

  test('Play Console 설정 가이드: 핵심 규칙·상품·가격·출처', () {
    final md = File('store/PLAY_CONSOLE_SETUP.md').readAsStringSync();
    expect(md, contains('`$kProProductId`'));
    for (final k in [
      '₩3,900',
      r'$2.99',
      r'US$25',
      'D-U-N-S',
      '12명',
      '14일',
      'Play 앱 서명',
      '라이선스 테스터',
      'store/privacy-policy.md',
      'store/data-safety.md',
      'store/content-rating.md',
    ]) {
      expect(md, contains(k), reason: k);
    }
    final sources = RegExp(
      r'https://(support\.google\.com|developer\.android\.com)/\S+',
    ).allMatches(md);
    expect(sources.length, greaterThanOrEqualTo(10));
    expect(_hits(md), isEmpty);
  });

  test('출시 문서에 비밀번호 값이 없음 (경로·지문만)', () {
    final pw = RegExp(r'(storePassword|keyPassword)\s*=\s*[^<\s`]');
    for (final f in ['store/RELEASE.md', 'store/PLAY_CONSOLE_SETUP.md']) {
      expect(pw.hasMatch(File(f).readAsStringSync()), isFalse, reason: f);
    }
  });

  test('개인정보처리방침 공개 사이트(legal-site/) = 원본 md, 이메일·시행일 포함', () {
    final md = File('store/privacy-policy.md').readAsStringSync();
    final ko = File('legal-site/privacy.html').readAsStringSync();
    final en = File('legal-site/privacy/en.html').readAsStringSync();
    final index = File('legal-site/index.html').readAsStringSync();
    for (final page in [ko, en, index]) {
      expect(page, contains('mailto:ftdxdev@gmail.com'));
      expect(page, isNot(contains('TODO')));
    }
    expect(ko, contains('<html lang="ko">'));
    expect(en, contains('<html lang="en">'));
    expect(ko, contains('2026년 11월 22일'));
    expect(md, contains('2026년 11월 22일'));
    expect(en, contains('November 22, 2026'));
    // md 의 각 절 제목이 사이트에도 있어야 함 (재생성 누락 방지)
    for (final m in RegExp(r'^### (.+)$', multiLine: true).allMatches(md)) {
      final title = m.group(1)!.replaceAll('&', '&amp;');
      expect(ko.contains(title) || en.contains(title), isTrue, reason: title);
    }
    final url = 'https://primelens-legal.vercel.app/privacy';
    for (final f in [
      'store/RELEASE.md',
      'store/PLAY_CONSOLE_SETUP.md',
      'store/listing-ko.md',
      'store/privacy-policy.md',
    ]) {
      expect(File(f).readAsStringSync(), contains(url), reason: f);
    }
  });

  test('Play 스토어 그래픽: 아이콘 512 RGBA, 피처 1024×500 RGB, 스크린샷 1080×2160 RGB', () {
    expect(_pngIhdr('store/graphics/icon-512.png'), (512, 512, 6));
    expect(_pngIhdr('store/graphics/feature-graphic-1024x500.png'), (
      1024,
      500,
      2,
    ));
    const shots = [
      'store/graphics/screenshots/01_main_35mm_chrome.png',
      'store/graphics/screenshots/02_film_select.png',
      'store/graphics/screenshots/03_editor.png',
      'store/graphics/screenshots/04_75mm_crop.png',
    ];
    for (final f in shots) {
      expect(_pngIhdr(f), (1080, 2160, 2), reason: f);
    }
  });
}

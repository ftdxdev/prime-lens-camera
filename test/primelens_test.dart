// v0.4.0: Prime Lens Camera 이름·다국어, 화각 별칭, 필름 선택 샘플 사진 에셋.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/calibration.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/focal.dart';
import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/l10n/app_localizations.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/gallery_screen.dart';
import 'package:focal_cam/ui/thumbs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:focal_cam/ui/samples.dart';
import 'package:focal_cam/ui/widgets/info_strip.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

void main() {
  final ko = lookupL(const Locale('ko'));
  final en = lookupL(const Locale('en'));

  group('화각 별칭', () {
    test(
      '24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait (ko/en 동일)',
      () {
        for (final l in [ko, en]) {
          expect(
            [for (final f in kFocalLengths) focalAlias(l, f)],
            ['Street', 'Snap', 'Story', 'Eye', 'Portrait'],
          );
        }
        expect(kFocalLengths, [24, 28, 35, 50, 75]);
        expect(focalAlias(ko, 85), '');
      },
    );

    testWidgets('LCD 정보 스트립: mm 뒤에 각인 스타일 별칭', (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: InfoStrip(
              target: 35,
              plan: ZoomPlan(
                zoom: 1.5,
                cropFactor: 1,
                limitedWide: false,
                effectiveFocal: 35,
                lens: LensSpec(LensKind.wide, 24),
                digital: 1.46,
              ),
            ),
          ),
        ),
      );
      expect(find.text('35'), findsOneWidget);
      expect(find.text('STORY'), findsOneWidget);
      final style = t.widget<Text>(find.text('STORY')).style!;
      expect(style.fontFamily, 'FcMono');
      expect(style.fontSize, 10);
    });

    test('TalkBack 문구에 별칭 포함', () {
      expect(
        InfoStrip.semanticsText(50, null, false, en),
        '50 millimeters Eye',
      );
    });
  });

  group('이름·다국어', () {
    test('기기 언어가 ko 면 한국어, 아니면 영어', () {
      expect(resolveAppLocale(const [Locale('ko', 'KR')]), const Locale('ko'));
      expect(resolveAppLocale(const [Locale('en', 'US')]), const Locale('en'));
      expect(resolveAppLocale(const [Locale('ja')]), const Locale('en'));
      expect(resolveAppLocale(null), const Locale('en'));
    });

    test('ko/en arb 키 동일, 앱 이름 Prime Lens Camera', () {
      Iterable<String> keys(String f) =>
          RegExp(r'^  "([A-Za-z_0-9]+)":', multiLine: true)
              .allMatches(File('lib/l10n/$f').readAsStringSync())
              .map((m) => m.group(1)!);
      expect(keys('app_en.arb').toSet(), keys('app_ko.arb').toSet());
      expect(ko.appName, 'Prime Lens Camera');
      expect(en.appName, 'Prime Lens Camera');
      expect(kAlbum, 'Prime Lens');
      expect(en.filmSelect, 'Choose film');
      final chrome = kBuiltInPresets.firstWhere((p) => p.id == 'chrome');
      expect(presetName(en, chrome), 'Chrome');
      expect(presetName(ko, chrome), '크롬');
    });

    testWidgets('영어 기기: 필름 시트가 영어로', (t) async {
      SharedPreferences.setMockInitialValues({});
      final s = AppState(await SharedPreferences.getInstance());
      await s.select('chrome');
      await t.binding.setSurfaceSize(const Size(360, 800));
      await t.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            L.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: kSupportedLocales,
          home: Scaffold(
            body: SizedBox(
              height: 532,
              child: FilmSheet(
                state: s,
                cache: ThumbCache.test(),
                initialScene: SampleScene.street,
                onSelect: (_) {},
                onEdit: (_) {},
                onNew: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Choose film'), findsOneWidget);
      expect(find.text('Built-in 9 · Mine 0'), findsOneWidget);
      expect(find.text('Hard Mono'), findsOneWidget);
      expect(find.text('Landscape'), findsOneWidget);
      expect(find.text('+ New filter'), findsOneWidget);
    });

    test('상표명 미사용 (arb·패키지 설정)', () {
      final banned = RegExp(
        r'fujifilm|velvia|acros|ricoh|\bGR\b',
        caseSensitive: false,
      );
      for (final f in [
        'lib/l10n/app_ko.arb',
        'lib/l10n/app_en.arb',
        'android/app/build.gradle.kts',
        'android/app/src/main/AndroidManifest.xml',
        'ios/Runner/Info.plist',
        'pubspec.yaml',
      ]) {
        expect(banned.hasMatch(File(f).readAsStringSync()), isFalse, reason: f);
      }
    });

    test('패키지 id·표시 이름', () {
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('applicationId = "com.aac.primelens"'));
      expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        contains('android:label="Prime Lens Camera"'),
      );
      final plist = File('ios/Runner/Info.plist').readAsStringSync();
      expect(plist, contains('<string>Prime Lens Camera</string>'));
      expect(
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
        contains('PRODUCT_BUNDLE_IDENTIFIER = com.aac.primelens;'),
      );
    });

    test('EXIF Software = Prime Lens Camera, 설명도 새 이름', () {
      final src = img.Image(width: 40, height: 30);
      final out = processJpeg(
        Uint8List.fromList(img.encodeJpg(src)),
        const ProcessOptions(
          params: FilmParams(),
          description: 'x',
          focal35: 35,
        ),
      );
      expect(
        img.decodeJpgExif(out)!.imageIfd[0x0131].toString(),
        'Prime Lens Camera',
      );
      final m = ShotMeta(
        focal: 35,
        effectiveFocal: 35,
        lens: '광각',
        digital: 1.46,
        crop: 1,
        presetId: 'chrome',
        presetName: '크롬',
        takenAt: DateTime(2026, 11, 22),
      );
      expect(m.exifDescription, startsWith('Prime Lens Camera 35mm'));
    });

    test('공유 문구: 앱 이름 · mm 별칭 · 필름', () {
      final m = ShotMeta(
        focal: 75,
        effectiveFocal: 75,
        lens: '망원',
        digital: 1,
        crop: 1,
        presetId: 'hardmono',
        presetName: 'Hard Mono',
        takenAt: DateTime(2026, 11, 22),
      );
      expect(
        GalleryScreen.shareText(en, m),
        'Prime Lens Camera · 75mm Portrait · Hard Mono',
      );
      expect(
        GalleryScreen.dataLine(null, '/x/PL_20261122_140301_std.jpg'),
        '2026.11.22  14:03',
      );
      expect(
        GalleryScreen.dataLine(null, '/x/FC_20261122_140301_std.jpg'),
        '2026.11.22  14:03',
      );
    });
  });

  group('필름 선택 샘플 사진', () {
    const dir = 'assets/samples';

    test('장면 4개 × (원본 + 내장 필름 9종) WebP, 270×360, 합계 < 3MB', () {
      var total = 0;
      for (final sc in SampleScene.samples) {
        final names = [
          sc.baseAsset,
          for (final p in kBuiltInPresets) sc.assetFor(p)!,
        ];
        for (final n in names) {
          final f = File(n);
          expect(f.existsSync(), isTrue, reason: n);
          total += f.lengthSync();
          final im = img.decodeWebP(f.readAsBytesSync())!;
          expect(
            (im.width, im.height),
            (kSampleThumbW, kSampleThumbH),
            reason: n,
          );
        }
      }
      final ed = File(kEditorSampleAsset);
      total += ed.lengthSync();
      final e = img.decodeWebP(ed.readAsBytesSync())!;
      expect((e.width, e.height), (675, 900));
      expect(total, lessThan(3 * 1024 * 1024));
      // 커스텀 필터는 미리 렌더 없음
      const custom = Preset(id: 'c1', name: 'x', params: FilmParams());
      expect(SampleScene.street.assetFor(custom), isNull);
      expect(SampleScene.mine.assetFor(kBuiltInPresets.first), isNull);
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('- assets/samples/'),
      );
    });

    test('미리 렌더 썸네일 = 앱 파이프라인 출력 (원본 사진에서 다시 렌더해 비교)', () {
      double mad(Uint8List a, Uint8List b) {
        var s = 0;
        for (var i = 0; i < a.length; i++) {
          if (i % 4 == 3) continue;
          s += (a[i] - b[i]).abs();
        }
        return s / (a.length * 3 / 4);
      }

      Uint8List rgba(img.Image im) => Uint8List.fromList(
        im
            .convert(format: img.Format.uint8, numChannels: 4, alpha: 255)
            .toUint8List(),
      );

      for (final sc in SampleScene.samples) {
        final src = img.decodeJpg(
          File('design/samples_src/${sc.name}.jpg').readAsBytesSync(),
        )!;
        final base = limitLongEdge(coverCrop34(img.bakeOrientation(src)), 360);
        final px = rgba(base);
        final wants = {
          for (final p in kBuiltInPresets)
            p.id: processPreviewRgba(px, base.width, base.height, p.params),
        };
        for (final p in kBuiltInPresets) {
          final got = rgba(
            img.decodeWebP(File(sc.assetFor(p)!).readAsBytesSync())!,
          );
          final d = mad(wants[p.id]!, got);
          // WebP(품질 80) 손실분만 남는다 (평균 채널 오차 8/255 미만)
          expect(d, lessThan(8.0), reason: '${sc.name}_${p.id} mad=$d');
          // 9종 필름 중 자기 필름의 파이프라인 출력과 가장 가깝다
          for (final o in kBuiltInPresets) {
            if (o.id == p.id) continue;
            expect(
              mad(wants[o.id]!, got),
              greaterThan(d),
              reason: '${sc.name}_${p.id} vs ${o.id}',
            );
          }
        }
      }
    });

    test('출처·라이선스 기록: CREDITS.md + 앱 라이선스 페이지(SOURCES.txt)', () {
      final credits = File('CREDITS.md').readAsStringSync();
      final sources = File('$dir/SOURCES.txt').readAsStringSync();
      for (final url in [
        'https://commons.wikimedia.org/wiki/File:Teakle_Alley_Baltimore.jpg',
        'https://commons.wikimedia.org/wiki/File:Bear_Lake,_August_2024.jpg',
        'https://commons.wikimedia.org/wiki/File:Healthy_Breakfast_1_(Unsplash).jpg',
        'https://commons.wikimedia.org/wiki/File:Vegetable_Seller_3.jpg',
      ]) {
        expect(credits, contains(url));
        expect(sources, contains(url));
      }
      expect(sources, contains('CC0'));
      expect(
        File('lib/main.dart').readAsStringSync(),
        contains('assets/samples/SOURCES.txt'),
      );
    });
  });
}

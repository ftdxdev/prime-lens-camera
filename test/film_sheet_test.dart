import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/samples.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/thumbs.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppState s;
  late ThumbCache cache;

  setUp(() async {
    FcHaptics.enabled = false;
    // 전체 시트 동작(내 필터 포함)은 Pro 상태에서 확인. 무료 잠금은 pro_ui_test.dart.
    SharedPreferences.setMockInitialValues({'pro_entitled_v1': true});
    s = AppState(await SharedPreferences.getInstance());
    await s.upsertCustom(
      const Preset(
        id: 'c1',
        name: '내 네거',
        params: FilmParams(contrast: 0.2, warmth: 0.1),
      ),
    );
    await s.select('chrome');
    cache = ThumbCache.test();
  });

  Future<Map<String, Object>> pump(
    WidgetTester t, {
    SampleScene scene = SampleScene.mine,
  }) async {
    final events = <String, Object>{};
    await t.binding.setSurfaceSize(const Size(360, 800));
    // 썸네일은 실제 현상 파이프라인으로 미리 만든다 (작은 샘플).
    await t.runAsync(() async {
      cache.demoSource = loadRgba(null, longEdge: 64, portrait34: true);
      await cache.ensure(
        null,
        scene.isSample ? [s.allPresets.last] : s.allPresets,
        scene: scene,
      );
    });
    await t.pumpWidget(
      MaterialApp(
        theme: fcTheme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: 532,
              child: FilmSheet(
                state: s,
                cache: cache,
                initialScene: scene,
                onSelect: (p) {
                  events['select'] = p.id;
                  s.select(p.id);
                },
                onEdit: (p) => events['edit'] = p.id,
                onNew: () => events['new'] = true,
                onClose: () => events['close'] = true,
              ),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    return events;
  }

  testWidgets('제목·개수·선택 필름 설명', (t) async {
    await pump(t);
    expect(find.text('필름 선택'), findsOneWidget);
    expect(find.text('기본 9 · 내 필터 1'), findsOneWidget);
    final chrome = kBuiltInPresets.firstWhere((p) => p.id == 'chrome');
    expect(find.textContaining(chrome.description), findsOneWidget);
  });

  testWidgets('밀착 칸: 기본 9 + 내 필터 + 새 필터, 프레임 번호와 내 태그', (t) async {
    await pump(t);
    for (final p in s.allPresets) {
      expect(find.byKey(ValueKey('film_${p.id}')), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('film_new')), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    expect(find.text('내'), findsOneWidget); // 내 필터 태그 1개
    expect(find.text('+ 새 필터'), findsOneWidget);
  });

  testWidgets('4열 3:4 썸네일, 실제 현상 이미지가 채워짐', (t) async {
    await pump(t);
    final a = t.getRect(find.byKey(const ValueKey('film_std')));
    final b = t.getRect(find.byKey(const ValueKey('film_chrome')));
    final e = t.getRect(find.byKey(const ValueKey('film_cine'))); // 5번째 = 2행 1열
    expect(b.left - a.right, closeTo(6, 0.01)); // 칸 간격 6dp
    expect(a.width, closeTo((360 - 32 - 18) / 4, 0.01));
    expect(e.left, closeTo(a.left, 0.01));
    expect(e.top, greaterThan(a.bottom - 1));
    expect(find.byType(RawImage), findsNWidgets(10)); // 내 사진: 10칸 모두 실시간 현상
  });

  testWidgets('샘플 장면: 내장 필름은 미리 렌더한 실제 사진, 커스텀은 샘플에서 실시간', (t) async {
    // 커스텀(c1) 칸은 거리 샘플 원본(번들 WebP)에서 계산
    await pump(t, scene: SampleScene.street);
    final assets = t
        .widgetList<Image>(find.byType(Image))
        .map((w) => (w.image as AssetImage).assetName)
        .toList();
    expect(assets, [
      for (final p in kBuiltInPresets) 'assets/samples/street_${p.id}.webp',
    ]);
    // c1 칸: 에셋이 아니라 실시간 현상 RawImage
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('film_c1')),
        matching: find.byType(Image),
      ),
      findsNothing,
    );
    final c1 = t.widget<RawImage>(
      find.descendant(
        of: find.byKey(const ValueKey('film_c1')),
        matching: find.byType(RawImage),
      ),
    );
    expect(c1.image!.width, kSampleThumbW);
    expect(c1.image!.height, kSampleThumbH);
    expect(cache.sourceKey, 'asset:street');

    // 장면 칩 탭 → 풍경
    await t.tap(find.byKey(const ValueKey('scene_landscape')));
    await t.pump();
    final first = t.widget<Image>(
      find.descendant(
        of: find.byKey(const ValueKey('film_std')),
        matching: find.byType(Image),
      ),
    );
    expect(
      (first.image as AssetImage).assetName,
      'assets/samples/landscape_std.webp',
    );

    // 썸네일을 왼쪽으로 밀면 다음 장면(음식)
    await t.fling(
      find.byKey(const ValueKey('film_vivid')),
      const Offset(-200, 0),
      1000,
    );
    await t.pumpAndSettle();
    final f2 = t.widget<Image>(
      find.descendant(
        of: find.byKey(const ValueKey('film_std')),
        matching: find.byType(Image),
      ),
    );
    expect((f2.image as AssetImage).assetName, 'assets/samples/food_std.webp');
    expect(FilmSheet.lastScene, SampleScene.food);
    FilmSheet.lastScene = SampleScene.street;
  });

  testWidgets('내 사진 칩: 최근 사진이 없으면 비활성', (t) async {
    cache.reset(); // demoSource 없음 + 최근 사진 없음
    await t.binding.setSurfaceSize(const Size(360, 800));
    await t.pumpWidget(
      MaterialApp(
        theme: fcTheme(),
        home: Scaffold(
          body: SizedBox(
            height: 532,
            child: FilmSheet(
              state: s,
              cache: cache,
              initialScene: SampleScene.mine,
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
    // 내 사진이 없으니 거리 샘플로 시작
    final first = t.widget<Image>(
      find.descendant(
        of: find.byKey(const ValueKey('film_std')),
        matching: find.byType(Image),
      ),
    );
    expect(
      (first.image as AssetImage).assetName,
      'assets/samples/street_std.webp',
    );
    await t.tap(find.byKey(const ValueKey('scene_mine')));
    await t.pump();
    expect(find.byType(Image), findsNWidgets(9)); // 그대로
    expect(find.text('내 사진'), findsOneWidget);
  });

  testWidgets('선택 칸: signal 2dp 테두리 + 선택 semantics', (t) async {
    await pump(t);
    final border = find.descendant(
      of: find.byKey(const ValueKey('film_chrome')),
      matching: find.byWidgetPredicate(
        (w) =>
            w is Container &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).border is Border &&
            ((w.decoration as BoxDecoration).border as Border).top.color ==
                FcColors.signal,
      ),
    );
    expect(border, findsOneWidget);
    final handle = t.ensureSemantics();
    expect(
      t.getSemantics(find.byKey(const ValueKey('film_chrome')).first),
      matchesSemantics(
        label: '02 크롬',
        hint: '두 번 탭하여 선택, 길게 눌러 편집',
        isButton: true,
        isSelected: true,
        hasSelectedState: true,
        hasTapAction: true,
        hasLongPressAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('탭 → 선택, 길게 → 편집, 새 필터, 닫기', (t) async {
    final ev = await pump(t);
    await t.tap(find.byKey(const ValueKey('film_mono')));
    await t.pump();
    expect(ev['select'], 'mono');
    expect(s.selectedId, 'mono');
    expect(
      find.textContaining(
        kBuiltInPresets.firstWhere((p) => p.id == 'mono').description,
      ),
      findsOneWidget,
    );

    await t.longPress(find.byKey(const ValueKey('film_c1')));
    expect(ev['edit'], 'c1');

    await t.tap(find.byKey(const ValueKey('film_new')));
    expect(ev['new'], true);

    await t.tap(find.bySemanticsLabel('닫기'));
    expect(ev['close'], true);
  });

  testWidgets('showFilmSheet: 화면 높이의 66.5%, 탭하면 선택 후 닫힘', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.runAsync(() async {
      ThumbCache.instance.reset();
      ThumbCache.instance.demoSource = loadRgba(
        null,
        longEdge: 64,
        portrait34: true,
      );
      await ThumbCache.instance.ensure(null, s.allPresets);
    });
    await t.pumpWidget(
      MaterialApp(
        theme: fcTheme(),
        home: Builder(
          builder: (c) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () =>
                    showFilmSheet(c, state: s, onEdit: (_) {}, onNew: () {}),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();
    final sheet = t.getRect(find.byType(FilmSheet));
    expect(sheet.height, closeTo(800 * 0.665, 0.5));
    await t.tap(find.byKey(const ValueKey('film_vivid')));
    await t.pumpAndSettle();
    expect(s.selectedId, 'vivid');
    expect(find.byType(FilmSheet), findsNothing);
    ThumbCache.instance.reset();
  });
}

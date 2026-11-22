import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/focal.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/data/pro_service.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/camera_screen.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/pro_sheet.dart';
import 'package:focal_cam/ui/samples.dart';
import 'package:focal_cam/ui/settings_screen.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/thumbs.dart';
import 'package:focal_cam/ui/widgets/focal_ring.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_store.dart';

Widget _app(Widget home, {Locale locale = const Locale('ko')}) => MaterialApp(
  theme: fcTheme(),
  locale: locale,
  localizationsDelegates: const [
    L.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: kSupportedLocales,
  home: home,
);

void main() {
  setUp(() => FcHaptics.enabled = false);

  Future<AppState> freeState({
    ProStore store = const UnavailableProStore(),
    bool debug = false,
  }) async {
    SharedPreferences.setMockInitialValues({});
    return AppState(
      await SharedPreferences.getInstance(),
      store: store,
      allowDebugPro: debug,
    );
  }

  testWidgets('화각 링: 잠긴 50mm 를 누르면 선택 대신 onLocked, 링은 35 로 복귀', (t) async {
    final changes = <int>[], locked = <int>[];
    await t.binding.setSurfaceSize(const Size(360, 200));
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              height: FocalRing.height,
              child: FocalRing(
                values: kFocalLengths,
                selected: 35,
                onChanged: changes.add,
                lockedValues: const {24, 28, 50, 75},
                onLocked: locked.add,
              ),
            ),
          ),
        ),
      ),
    );
    // 가운데(180) 오른쪽 한 칸(64dp) = 50mm
    await t.tapAt(const Offset(180 + 64, 30));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    expect(locked, [50]);
    expect(
      t.state<FocalRingState>(find.byType(FocalRing)).position,
      closeTo(2, 1e-9),
    );
    // 드래그로 잠긴 칸에 멈춰도 같음
    await t.dragFrom(const Offset(180, 30), const Offset(-40, 0));
    await t.pumpAndSettle();
    expect(changes, isEmpty);
    expect(locked, [50, 50]);
  });

  testWidgets('필름 시트(무료): Pro 필름엔 자물쇠, 누르면 onLocked · 무료 필름은 선택', (t) async {
    final s = await freeState();
    final cache = ThumbCache.test();
    final events = <String>[];
    await t.binding.setSurfaceSize(const Size(360, 800));
    await t.pumpWidget(
      _app(
        Scaffold(
          body: SizedBox(
            height: 532,
            child: FilmSheet(
              state: s,
              cache: cache,
              initialScene: SampleScene.street,
              onSelect: (p) => events.add('select:${p.id}'),
              onEdit: (p) => events.add('edit:${p.id}'),
              onNew: () => events.add('new'),
              onClose: () {},
              onLocked: (p) => events.add('locked:${p.id}'),
            ),
          ),
        ),
      ),
    );
    await t.pump();
    for (final id in ['vivid', 'cine', 'positive', 'negative', 'hardmono']) {
      expect(find.byKey(ValueKey('lock_$id')), findsOneWidget, reason: id);
    }
    for (final id in ['std', 'chrome', 'neg', 'mono']) {
      expect(find.byKey(ValueKey('lock_$id')), findsNothing, reason: id);
    }
    await t.tap(find.byKey(const ValueKey('film_vivid')));
    await t.longPress(find.byKey(const ValueKey('film_cine')));
    await t.tap(find.byKey(const ValueKey('film_mono')));
    expect(events, ['locked:vivid', 'locked:cine', 'select:mono']);
  });

  testWidgets('Pro 시트: 스토어 가격으로 구매 → 결제 진행 → 열림 안내', (t) async {
    final store = FakeStore();
    final s = await freeState(store: store);
    await s.pro.init();
    await t.binding.setSurfaceSize(const Size(360, 800));
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ProSheet(
              state: s,
              reason: const ProReasonLens(50),
              onClose: () {},
            ),
          ),
        ),
      ),
    );
    expect(find.text('50mm Eye · Pro 렌즈'), findsOneWidget);
    expect(find.text('₩3,900 구매'), findsOneWidget);
    expect(find.text('1회 구매 · 구독·광고 없음'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pro_buy')));
    await t.pump();
    expect(store.buyCalls, 1);
    expect(find.text('결제 진행 중…'), findsOneWidget);
    store.ctrl.add([purchase(PurchaseStatus.purchased, pending: true)]);
    await t.pump();
    await t.pump();
    expect(s.isPro, isTrue);
    expect(find.text('모든 렌즈와 필름이 열렸어요'), findsOneWidget);
    expect(find.text('50mm Eye · Pro 렌즈'), findsNothing);
  });

  testWidgets('Pro 시트: 스토어 없음 → 안내 + 구매 버튼 비활성 (영어)', (t) async {
    final s = await freeState();
    await s.pro.init();
    await t.binding.setSurfaceSize(const Size(360, 800));
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ProSheet(state: s, onClose: () {}),
          ),
        ),
        locale: const Locale('en'),
      ),
    );
    expect(find.textContaining("Can't reach the store"), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('pro_buy')));
    await t.pump();
    expect(s.pro.status, ProStatus.unavailable);
    expect(find.text('Restore purchase'), findsOneWidget);
  });

  testWidgets('설정: Pro 섹션 + 디버그 강제 열기 (디버그 허용일 때만)', (t) async {
    final s = await freeState(debug: true);
    await t.binding.setSurfaceSize(const Size(360, 2400));
    await t.pumpWidget(_app(SettingsScreen(state: s)));
    expect(find.text('무료 버전'), findsOneWidget);
    expect(find.text('구매 복원'), findsOneWidget);
    expect(find.text('[디버그] Pro 강제 열기'), findsOneWidget);
    await t.tap(find.text('[디버그] Pro 강제 열기'));
    await t.pump();
    expect(s.isPro, isTrue);
    expect(find.text('무료 버전'), findsNothing);

    final rel = await freeState(debug: false);
    await t.pumpWidget(_app(SettingsScreen(state: rel)));
    expect(find.text('[디버그] Pro 강제 열기'), findsNothing);
  });

  testWidgets('촬영 화면(무료): 편집 버튼 → 편집기 대신 Pro 시트, 화각은 35 그대로', (t) async {
    final s = await freeState();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      _app(
        CameraScreen(
          state: s,
          demoPreview: const ColoredBox(color: FcColors.bg),
        ),
      ),
    );
    await t.pump();
    await t.tap(find.bySemanticsLabel('필터 편집'));
    await t.pumpAndSettle();
    expect(find.byType(ProSheet), findsOneWidget);
    expect(find.text('필터 편집기 · Pro 기능'), findsOneWidget);
    expect(s.focal, 35);
  });
}

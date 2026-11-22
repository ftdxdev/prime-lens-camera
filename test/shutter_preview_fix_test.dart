import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/l10n/l10n.dart';
import 'package:focal_cam/ui/camera_screen.dart';
import 'package:focal_cam/ui/film_sheet.dart';
import 'package:focal_cam/ui/theme/fc_tokens.dart';
import 'package:focal_cam/ui/widgets/film_overlay.dart';
import 'package:focal_cam/ui/widgets/film_plate.dart';
import 'package:focal_cam/ui/widgets/in_route_sheet.dart';
import 'package:focal_cam/ui/widgets/shutter_button.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/fake_store.dart';

Widget _app(Widget home) => MaterialApp(
  theme: fcTheme(),
  locale: const Locale('ko'),
  localizationsDelegates: const [
    L.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  supportedLocales: kSupportedLocales,
  home: home,
);

Future<AppState> _state() async {
  SharedPreferences.setMockInitialValues({
    'focal': 35,
    'selected_preset': 'std',
  });
  return AppState(
    await SharedPreferences.getInstance(),
    store: FakeStore(),
    allowDebugPro: false,
  );
}

void main() {
  setUp(() => FcHaptics.enabled = false);

  testWidgets('셔터 버튼: 한 번 누르면 onFire 는 한 번만', (t) async {
    var n = 0;
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Center(child: ShutterButton(onFire: () => n++)),
        ),
      ),
    );
    await t.tap(find.byType(ShutterButton));
    await t.pump();
    expect(n, 1);
  });

  testWidgets('필름 시트는 같은 라우트에 열리고, 뒤 프리뷰(필름 룩)가 남아 있다', (t) async {
    final s = await _state();
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    const preview = ColoredBox(
      key: Key('demo-preview'),
      color: Color(0xFF336699),
    );
    await t.pumpWidget(_app(CameraScreen(state: s, demoPreview: preview)));
    await t.pump();
    expect(find.byKey(const Key('demo-preview')), findsOneWidget);
    expect(find.byType(FilmLook), findsOneWidget);
    expect(find.byType(FilmSheet), findsNothing);

    await t.tapAt(t.getCenter(find.byType(FilmPlate).first));
    await t.pumpAndSettle();
    expect(find.byType(FilmSheet), findsOneWidget);
    expect(find.byType(InRouteBottomSheet), findsOneWidget);
    // 모달 라우트가 아니라 같은 화면 트리에 있음 → 프리뷰가 사라지지 않음
    expect(find.byKey(const Key('demo-preview')), findsOneWidget);
    expect(find.byType(FilmLook), findsOneWidget);
    expect(find.byType(CameraScreen), findsOneWidget);
  });
}

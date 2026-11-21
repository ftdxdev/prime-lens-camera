// ignore_for_file: invalid_use_of_visible_for_testing_member
// 에뮬레이터 없이 실제 위젯 트리를 렌더링해 PNG 스크린샷을 만든다.
// 실행: flutter test screenshot_test/  (기본 `flutter test`에는 포함되지 않음)
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:focal_cam/data/app_state.dart';
import 'package:focal_cam/ui/camera_screen.dart';
import 'package:focal_cam/ui/editor_screen.dart';
import 'package:focal_cam/ui/settings_screen.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _nanum = '/usr/share/fonts/truetype/sand-box/google/Nanum Gothic';
const _icons =
    '/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';

Future<void> _loadFonts() async {
  Future<ByteData> f(String p) async =>
      ByteData.sublistView(await File(p).readAsBytes());
  final roboto = FontLoader('Roboto')
    ..addFont(f('$_nanum/NanumGothic-Regular.ttf'))
    ..addFont(f('$_nanum/NanumGothic-Bold.ttf'));
  await roboto.load();
  final icons = FontLoader('MaterialIcons')..addFont(f(_icons));
  await icons.load();
}

final _key = GlobalKey();

Future<void> _shot(WidgetTester t, String name) async {
  final ro = _key.currentContext!.findRenderObject() as RenderRepaintBoundary;
  await t.runAsync(() async {
    final im = await ro.toImage(pixelRatio: 2.625);
    final bd = await im.toByteData(format: ui.ImageByteFormat.png);
    await File('screenshots/$name.png').writeAsBytes(bd!.buffer.asUint8List());
  });
}

Widget _wrap(Widget child) => RepaintBoundary(
      key: _key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          brightness: Brightness.dark,
          colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFFFD54F), brightness: Brightness.dark),
          scaffoldBackgroundColor: Colors.black,
        ),
        home: child,
      ),
    );

void main() {
  setUpAll(_loadFonts);

  Future<AppState> state(Map<String, Object> init) async {
    SharedPreferences.setMockInitialValues(init);
    return AppState(await SharedPreferences.getInstance());
  }

  // 세로 3:4 샘플 장면
  final sample = img.encodePng(generateSampleImage(width: 600, height: 800));

  void phone(WidgetTester t) {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.625;
  }

  for (final c in [
    ('main_35mm_chrome', 35, 'chrome'),
    ('main_75mm_hardmono_crop', 75, 'hardmono'),
    ('main_50mm_neg', 50, 'neg'),
  ]) {
    testWidgets('카메라 화면 ${c.$1}', (t) async {
      phone(t);
      final s = await state({'focal': c.$2, 'selected_preset': c.$3});
      final preview = Image.memory(sample, fit: BoxFit.cover, gaplessPlayback: true);
      await t.pumpWidget(_wrap(CameraScreen(state: s, demoPreview: preview)));
      await t.runAsync(() async {
        await precacheImage(MemoryImage(sample), _key.currentContext!);
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await t.pump(const Duration(milliseconds: 300));
      await _shot(t, c.$1);
    });
  }

  testWidgets('편집기', (t) async {
    phone(t);
    final s = await state({});
    await t.pumpWidget(_wrap(EditorScreen(
        state: s,
        initial: kBuiltInPresets.firstWhere((p) => p.id == 'positive'))));
    for (var i = 0; i < 20; i++) {
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 200)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await _shot(t, 'editor_positive');
  });

  testWidgets('설정', (t) async {
    phone(t);
    final s = await state({});
    await t.pumpWidget(_wrap(SettingsScreen(state: s)));
    await t.pump();
    await _shot(t, 'settings');
  });
}

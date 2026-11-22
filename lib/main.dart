import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/shutter_policy.dart';
import 'data/app_state.dart';
import 'data/device_service.dart';
import 'data/iap_store.dart';
import 'l10n/l10n.dart';
import 'ui/camera_screen.dart';
import 'ui/theme/fc_tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: FcColors.bg,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: FcColors.bg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  final prefs = await SharedPreferences.getInstance();
  final state = AppState(prefs, store: IapProStore());
  // 셔터음 지역: 먼저 기기 언어 설정으로 추정 → 네이티브 단서(SIM·망·시간대)로 다시 판단.
  state.setShutterRegion(
    resolveShutterRegion(
      RegionHints(localeRegion: PlatformDispatcher.instance.locale.countryCode),
    ),
  );
  runApp(PrimeLensApp(state: state));
  // 스토어 확인은 첫 화면을 막지 않는다 (저장된 Pro 상태로 먼저 그림).
  unawaited(state.pro.init());
  unawaited(
    state
        .refreshShutterRegion(DeviceService.regionHints)
        .then(
          (_) => DeviceService.prepareShutter(enforced: state.shutterEnforced),
        ),
  );
}

/// 번들 서체(IBM Plex Sans KR / Mono, SIL OFL 1.1)·샘플 사진(CC0) 라이선스를 "오픈소스 라이선스"에 표시.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (pkg, file) in [
      ('IBM Plex Sans KR', 'assets/fonts/OFL-IBMPlexSansKR.txt'),
      ('IBM Plex Mono', 'assets/fonts/OFL-IBMPlexMono.txt'),
      ('Sample photos (CC0)', 'assets/samples/SOURCES.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        pkg,
      ], await rootBundle.loadString(file));
    }
  });
}

class PrimeLensApp extends StatefulWidget {
  final AppState state;
  const PrimeLensApp({super.key, required this.state});

  @override
  State<PrimeLensApp> createState() => _PrimeLensAppState();
}

class _PrimeLensAppState extends State<PrimeLensApp> {
  void _sync() => FcHaptics.enabled = widget.state.hapticsOn;

  @override
  void initState() {
    super.initState();
    _sync();
    widget.state.addListener(_sync);
  }

  @override
  void dispose() {
    widget.state.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kBrand,
      onGenerateTitle: (c) => l10n(c).appName,
      debugShowCheckedModeBanner: false,
      theme: fcTheme(),
      localizationsDelegates: const [
        L.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: kSupportedLocales,
      localeListResolutionCallback: (locales, _) => resolveAppLocale(locales),
      navigatorObservers: [cameraRouteObserver],
      home: CameraScreen(state: widget.state),
    );
  }
}

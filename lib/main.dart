import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/app_state.dart';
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
  runApp(FocalCamApp(state: AppState(prefs)));
}

/// 번들 서체(IBM Plex Sans KR / Mono, SIL OFL 1.1) 라이선스를 "오픈소스 라이선스"에 표시.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (pkg, file) in [
      ('IBM Plex Sans KR', 'assets/fonts/OFL-IBMPlexSansKR.txt'),
      ('IBM Plex Mono', 'assets/fonts/OFL-IBMPlexMono.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        pkg,
      ], await rootBundle.loadString(file));
    }
  });
}

class FocalCamApp extends StatefulWidget {
  final AppState state;
  const FocalCamApp({super.key, required this.state});

  @override
  State<FocalCamApp> createState() => _FocalCamAppState();
}

class _FocalCamAppState extends State<FocalCamApp> {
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
      title: '포칼캠',
      debugShowCheckedModeBanner: false,
      theme: fcTheme(),
      home: CameraScreen(state: widget.state),
    );
  }
}

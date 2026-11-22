// Prime Lens Camera 디자인 토큰 — design/DESIGN_SPEC.md 2~3장, 7~8장.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

abstract final class FcColors {
  static const bg = Color(0xFF0E0E0D);
  static const surface1 = Color(0xFF171716);
  static const surface2 = Color(0xFF22211F);
  static const line = Color(0xFF34322E);
  static const line2 = Color(0xFF4A4843);
  static const dim = Color(0xFF6B6862);
  static const mute = Color(0xFF9A968E);
  static const ink = Color(0xFFEDEAE3);
  static const machined = Color(0xFFCFCBC2);
  static const signal = Color(0xFFFF6A2B);
  static const scrim = Color(0x9E000000); // 62%
  static const readoutPlate = Color(0xB80E0E0D); // 72%
}

abstract final class FcText {
  static const sans = 'FcSans';
  static const mono = 'FcMono';
  // Plex Mono 에는 한글이 없으므로 한글은 FcSans 로
  static const _monoFallback = [sans];

  static const title = TextStyle(
    fontFamily: sans,
    fontSize: 17,
    fontWeight: FontWeight.w600,
    height: 24 / 17,
    color: FcColors.ink,
  );
  static const body = TextStyle(
    fontFamily: sans,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 20 / 14,
    color: FcColors.ink,
  );
  static const bodyStrong = TextStyle(
    fontFamily: sans,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    color: FcColors.ink,
  );
  static const input = TextStyle(
    fontFamily: sans,
    fontSize: 16,
    fontWeight: FontWeight.w500,
    height: 22 / 16,
    color: FcColors.ink,
  );
  static const caption = TextStyle(
    fontFamily: sans,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    color: FcColors.ink,
  );
  static const micro = TextStyle(
    fontFamily: sans,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 14 / 11,
    color: FcColors.ink,
  );
  static const dialValue = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 24 / 20,
    color: FcColors.ink,
  );
  static const dialTick = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 15,
    fontWeight: FontWeight.w400,
    height: 20 / 15,
    color: FcColors.mute,
  );
  static const readoutL = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    height: 20 / 15,
    color: FcColors.ink,
  );
  static const readout = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 16 / 12,
    color: FcColors.mute,
  );
  static const readout13 = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    height: 16 / 13,
    color: FcColors.ink,
  );
  static const engrave = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 10,
    fontWeight: FontWeight.w400,
    height: 12 / 10,
    letterSpacing: 1.5,
    color: FcColors.dim,
  );
  static const unit = TextStyle(
    fontFamily: mono,
    fontFamilyFallback: _monoFallback,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    height: 14 / 11,
    color: FcColors.mute,
  );
}

abstract final class FcMotion {
  static const shutterDown = Duration(milliseconds: 40);
  static const shutterUp = Duration(milliseconds: 60);
  static const blackout = Duration(milliseconds: 60);
  static const ringSnap = Duration(milliseconds: 100);
  static const focusIn = Duration(milliseconds: 80);
  static const sheet = Duration(milliseconds: 120);
  static const toggle = Duration(milliseconds: 80);
  static const page = Duration(milliseconds: 120);

  /// disableAnimations 이면 0.
  static Duration of(BuildContext context, Duration d) =>
      MediaQuery.maybeDisableAnimationsOf(context) == true ? Duration.zero : d;
}

/// 설정의 "햅틱"을 반영하는 래퍼 (7.1). 칸 단위 클릭은 최소 40ms 간격.
abstract final class FcHaptics {
  static bool enabled = true;
  static DateTime _lastTick = DateTime.fromMillisecondsSinceEpoch(0);

  static void tick() {
    if (!enabled) return;
    final now = DateTime.now();
    if (now.difference(_lastTick).inMilliseconds < 40) return;
    _lastTick = now;
    HapticFeedback.selectionClick();
  }

  static void light() {
    if (enabled) HapticFeedback.lightImpact();
  }

  static void medium() {
    if (enabled) HapticFeedback.mediumImpact();
  }

  static void heavy() {
    if (enabled) HapticFeedback.heavyImpact();
  }

  static void error() {
    if (enabled) HapticFeedback.vibrate();
  }
}

/// 120ms 오른쪽에서 밀려오는 단순 슬라이드 (8장).
class FcPageRoute<T> extends PageRouteBuilder<T> {
  FcPageRoute({required WidgetBuilder builder})
    : super(
        transitionDuration: FcMotion.page,
        reverseTransitionDuration: FcMotion.page,
        pageBuilder: (c, _, _) => builder(c),
        transitionsBuilder: (c, a, _, child) {
          if (MediaQuery.maybeDisableAnimationsOf(c) == true) return child;
          return SlideTransition(
            position: Tween(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: a, curve: Curves.linear)),
            child: child,
          );
        },
      );
}

ThemeData fcTheme() {
  const scheme = ColorScheme.dark(
    primary: FcColors.signal,
    onPrimary: FcColors.bg,
    secondary: FcColors.signal,
    surface: FcColors.bg,
    onSurface: FcColors.ink,
    surfaceContainerHighest: FcColors.surface2,
    outline: FcColors.line2,
    outlineVariant: FcColors.line,
    error: FcColors.signal,
  );
  const shape2 = RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(2)),
    side: BorderSide(color: FcColors.line),
  );
  return ThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    fontFamily: FcText.sans,
    scaffoldBackgroundColor: FcColors.bg,
    canvasColor: FcColors.bg,
    splashFactory: NoSplash.splashFactory,
    highlightColor: FcColors.surface2,
    hoverColor: Colors.transparent,
    dividerColor: FcColors.line,
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: FcColors.signal,
      selectionHandleColor: FcColors.signal,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: FcColors.bg,
      foregroundColor: FcColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: FcText.title,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: FcColors.bg,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: FcColors.bg,
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: FcColors.surface1,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: shape2,
      titleTextStyle: FcText.title,
      contentTextStyle: TextStyle(
        fontFamily: FcText.sans,
        fontSize: 14,
        color: FcColors.mute,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: FcColors.surface1,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      modalElevation: 0,
      shape: RoundedRectangleBorder(),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: FcColors.ink,
        shape: const RoundedRectangleBorder(),
        minimumSize: const Size(48, 48),
        textStyle: FcText.body,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: _FcTransitions(),
        TargetPlatform.iOS: _FcTransitions(),
        TargetPlatform.linux: _FcTransitions(),
      },
    ),
  );
}

class _FcTransitions extends PageTransitionsBuilder {
  const _FcTransitions();
  @override
  Duration get transitionDuration => FcMotion.page;
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.maybeDisableAnimationsOf(context) == true) return child;
    return SlideTransition(
      position: Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.linear)),
      child: child,
    );
  }
}

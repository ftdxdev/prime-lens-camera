import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of L
/// returned by `L.of(context)`.
///
/// Applications need to include `L.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: L.localizationsDelegates,
///   supportedLocales: L.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the L.supportedLocales
/// property.
abstract class L {
  L(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static L? of(BuildContext context) {
    return Localizations.of<L>(context, L);
  }

  static const LocalizationsDelegate<L> delegate = _LDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko'),
  ];

  /// No description provided for @appName.
  ///
  /// In ko, this message translates to:
  /// **'Prime Lens Camera'**
  String get appName;

  /// No description provided for @brandEngrave.
  ///
  /// In ko, this message translates to:
  /// **'PRIME LENS'**
  String get brandEngrave;

  /// No description provided for @back.
  ///
  /// In ko, this message translates to:
  /// **'뒤로'**
  String get back;

  /// No description provided for @close.
  ///
  /// In ko, this message translates to:
  /// **'닫기'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get save;

  /// No description provided for @reset.
  ///
  /// In ko, this message translates to:
  /// **'초기화'**
  String get reset;

  /// No description provided for @delete.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get delete;

  /// No description provided for @share.
  ///
  /// In ko, this message translates to:
  /// **'공유'**
  String get share;

  /// No description provided for @settings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings;

  /// No description provided for @editFilter.
  ///
  /// In ko, this message translates to:
  /// **'필터 편집'**
  String get editFilter;

  /// No description provided for @myFilterDefault.
  ///
  /// In ko, this message translates to:
  /// **'내 필터'**
  String get myFilterDefault;

  /// No description provided for @myPrefix.
  ///
  /// In ko, this message translates to:
  /// **'내 {name}'**
  String myPrefix(String name);

  /// No description provided for @mineTag.
  ///
  /// In ko, this message translates to:
  /// **'내'**
  String get mineTag;

  /// No description provided for @cropMode.
  ///
  /// In ko, this message translates to:
  /// **'크롭 촬영'**
  String get cropMode;

  /// No description provided for @editThisFilm.
  ///
  /// In ko, this message translates to:
  /// **'이 필름 편집'**
  String get editThisFilm;

  /// No description provided for @alias24.
  ///
  /// In ko, this message translates to:
  /// **'Street'**
  String get alias24;

  /// No description provided for @alias28.
  ///
  /// In ko, this message translates to:
  /// **'Snap'**
  String get alias28;

  /// No description provided for @alias35.
  ///
  /// In ko, this message translates to:
  /// **'Story'**
  String get alias35;

  /// No description provided for @alias50.
  ///
  /// In ko, this message translates to:
  /// **'Eye'**
  String get alias50;

  /// No description provided for @alias75.
  ///
  /// In ko, this message translates to:
  /// **'Portrait'**
  String get alias75;

  /// No description provided for @flash.
  ///
  /// In ko, this message translates to:
  /// **'플래시'**
  String get flash;

  /// No description provided for @flashOff.
  ///
  /// In ko, this message translates to:
  /// **'꺼짐'**
  String get flashOff;

  /// No description provided for @flashAuto.
  ///
  /// In ko, this message translates to:
  /// **'자동'**
  String get flashAuto;

  /// No description provided for @flashOn.
  ///
  /// In ko, this message translates to:
  /// **'켜짐'**
  String get flashOn;

  /// No description provided for @tapToChange.
  ///
  /// In ko, this message translates to:
  /// **'두 번 탭하여 변경'**
  String get tapToChange;

  /// No description provided for @grid.
  ///
  /// In ko, this message translates to:
  /// **'격자'**
  String get grid;

  /// No description provided for @viewfinder.
  ///
  /// In ko, this message translates to:
  /// **'뷰파인더'**
  String get viewfinder;

  /// No description provided for @viewfinderHint.
  ///
  /// In ko, this message translates to:
  /// **'두 번 탭하여 초점 맞추기, 좌우로 밀어 필름 바꾸기'**
  String get viewfinderHint;

  /// No description provided for @preparing.
  ///
  /// In ko, this message translates to:
  /// **'준비 중'**
  String get preparing;

  /// No description provided for @retry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get retry;

  /// No description provided for @errNoCamera.
  ///
  /// In ko, this message translates to:
  /// **'카메라를 찾을 수 없어요 ({code})'**
  String errNoCamera(String code);

  /// No description provided for @errNoCameras.
  ///
  /// In ko, this message translates to:
  /// **'사용 가능한 카메라가 없어요'**
  String get errNoCameras;

  /// No description provided for @errPermission.
  ///
  /// In ko, this message translates to:
  /// **'카메라 권한이 필요해요. 설정에서 권한을 허용해 주세요.'**
  String get errPermission;

  /// No description provided for @errOpen.
  ///
  /// In ko, this message translates to:
  /// **'카메라를 열 수 없어요 ({code})'**
  String errOpen(String code);

  /// No description provided for @saved.
  ///
  /// In ko, this message translates to:
  /// **'저장됨'**
  String get saved;

  /// No description provided for @gallerySaveFailed.
  ///
  /// In ko, this message translates to:
  /// **'갤러리 저장 실패 (앱 안에는 저장됨)'**
  String get gallerySaveFailed;

  /// No description provided for @recentPhotos.
  ///
  /// In ko, this message translates to:
  /// **'최근 사진 보기'**
  String get recentPhotos;

  /// No description provided for @noRecentPhotos.
  ///
  /// In ko, this message translates to:
  /// **'최근 사진 없음'**
  String get noRecentPhotos;

  /// No description provided for @switchCamera.
  ///
  /// In ko, this message translates to:
  /// **'카메라 전환'**
  String get switchCamera;

  /// No description provided for @front.
  ///
  /// In ko, this message translates to:
  /// **'전면'**
  String get front;

  /// No description provided for @back_.
  ///
  /// In ko, this message translates to:
  /// **'후면'**
  String get back_;

  /// No description provided for @shutter.
  ///
  /// In ko, this message translates to:
  /// **'촬영'**
  String get shutter;

  /// No description provided for @prevFilm.
  ///
  /// In ko, this message translates to:
  /// **'이전 필름'**
  String get prevFilm;

  /// No description provided for @nextFilm.
  ///
  /// In ko, this message translates to:
  /// **'다음 필름'**
  String get nextFilm;

  /// No description provided for @filmLabel.
  ///
  /// In ko, this message translates to:
  /// **'필름 {name}'**
  String filmLabel(String name);

  /// No description provided for @filmPlateHint.
  ///
  /// In ko, this message translates to:
  /// **'두 번 탭하여 필름 목록 열기, 길게 눌러 편집'**
  String get filmPlateHint;

  /// No description provided for @optical.
  ///
  /// In ko, this message translates to:
  /// **'광학'**
  String get optical;

  /// No description provided for @zoomX.
  ///
  /// In ko, this message translates to:
  /// **'줌 ×{x}'**
  String zoomX(String x);

  /// No description provided for @maxWide.
  ///
  /// In ko, this message translates to:
  /// **'최대 광각'**
  String get maxWide;

  /// No description provided for @cropX.
  ///
  /// In ko, this message translates to:
  /// **'크롭 ×{x}'**
  String cropX(String x);

  /// No description provided for @saveFailed.
  ///
  /// In ko, this message translates to:
  /// **'저장 실패'**
  String get saveFailed;

  /// No description provided for @developing.
  ///
  /// In ko, this message translates to:
  /// **'현상 중 {n}'**
  String developing(int n);

  /// No description provided for @shotsTodaySem.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {n}장 촬영'**
  String shotsTodaySem(int n);

  /// No description provided for @frontCameraSem.
  ///
  /// In ko, this message translates to:
  /// **'전면 카메라'**
  String get frontCameraSem;

  /// No description provided for @mmSem.
  ///
  /// In ko, this message translates to:
  /// **'{n}밀리미터'**
  String mmSem(int n);

  /// No description provided for @lensOpticalSem.
  ///
  /// In ko, this message translates to:
  /// **'{lens} 렌즈 광학'**
  String lensOpticalSem(String lens);

  /// No description provided for @lensDigitalSem.
  ///
  /// In ko, this message translates to:
  /// **'{lens} 렌즈 {x}배'**
  String lensDigitalSem(String lens, String x);

  /// No description provided for @cropSem.
  ///
  /// In ko, this message translates to:
  /// **'크롭 {x}배'**
  String cropSem(String x);

  /// No description provided for @focalRing.
  ///
  /// In ko, this message translates to:
  /// **'화각'**
  String get focalRing;

  /// No description provided for @saveArea.
  ///
  /// In ko, this message translates to:
  /// **'저장 영역 ×{x}'**
  String saveArea(String x);

  /// No description provided for @lensUltraWide.
  ///
  /// In ko, this message translates to:
  /// **'초광각'**
  String get lensUltraWide;

  /// No description provided for @lensWide.
  ///
  /// In ko, this message translates to:
  /// **'광각'**
  String get lensWide;

  /// No description provided for @lensTele.
  ///
  /// In ko, this message translates to:
  /// **'망원'**
  String get lensTele;

  /// No description provided for @srcTable.
  ///
  /// In ko, this message translates to:
  /// **'기기 표'**
  String get srcTable;

  /// No description provided for @srcAuto.
  ///
  /// In ko, this message translates to:
  /// **'자동 감지'**
  String get srcAuto;

  /// No description provided for @srcManual.
  ///
  /// In ko, this message translates to:
  /// **'수동 설정'**
  String get srcManual;

  /// No description provided for @filmSelect.
  ///
  /// In ko, this message translates to:
  /// **'필름 선택'**
  String get filmSelect;

  /// No description provided for @filmCounts.
  ///
  /// In ko, this message translates to:
  /// **'기본 {a} · 내 필터 {b}'**
  String filmCounts(int a, int b);

  /// No description provided for @filmCellHint.
  ///
  /// In ko, this message translates to:
  /// **'두 번 탭하여 선택, 길게 눌러 편집'**
  String get filmCellHint;

  /// No description provided for @newFilter.
  ///
  /// In ko, this message translates to:
  /// **'새 필터'**
  String get newFilter;

  /// No description provided for @newFilterCell.
  ///
  /// In ko, this message translates to:
  /// **'+ 새 필터'**
  String get newFilterCell;

  /// No description provided for @sceneStreet.
  ///
  /// In ko, this message translates to:
  /// **'거리'**
  String get sceneStreet;

  /// No description provided for @sceneLandscape.
  ///
  /// In ko, this message translates to:
  /// **'풍경'**
  String get sceneLandscape;

  /// No description provided for @sceneFood.
  ///
  /// In ko, this message translates to:
  /// **'음식'**
  String get sceneFood;

  /// No description provided for @scenePeople.
  ///
  /// In ko, this message translates to:
  /// **'사람'**
  String get scenePeople;

  /// No description provided for @sceneMine.
  ///
  /// In ko, this message translates to:
  /// **'내 사진'**
  String get sceneMine;

  /// No description provided for @sampleLabel.
  ///
  /// In ko, this message translates to:
  /// **'샘플'**
  String get sampleLabel;

  /// No description provided for @sceneSem.
  ///
  /// In ko, this message translates to:
  /// **'샘플 장면 {name}'**
  String sceneSem(String name);

  /// No description provided for @sceneHint.
  ///
  /// In ko, this message translates to:
  /// **'썸네일을 좌우로 밀어도 장면이 바뀌어요'**
  String get sceneHint;

  /// No description provided for @film_std.
  ///
  /// In ko, this message translates to:
  /// **'스탠다드'**
  String get film_std;

  /// No description provided for @film_std_d.
  ///
  /// In ko, this message translates to:
  /// **'보정 없는 기본'**
  String get film_std_d;

  /// No description provided for @film_chrome.
  ///
  /// In ko, this message translates to:
  /// **'크롬'**
  String get film_chrome;

  /// No description provided for @film_chrome_d.
  ///
  /// In ko, this message translates to:
  /// **'차분한 채도, 단단한 섀도의 다큐 톤'**
  String get film_chrome_d;

  /// No description provided for @film_vivid.
  ///
  /// In ko, this message translates to:
  /// **'비비드'**
  String get film_vivid;

  /// No description provided for @film_vivid_d.
  ///
  /// In ko, this message translates to:
  /// **'진한 채도와 깊은 대비의 풍경용'**
  String get film_vivid_d;

  /// No description provided for @film_neg.
  ///
  /// In ko, this message translates to:
  /// **'네거'**
  String get film_neg;

  /// No description provided for @film_neg_d.
  ///
  /// In ko, this message translates to:
  /// **'청록 섀도·따뜻한 하이라이트의 네거티브 필름 톤'**
  String get film_neg_d;

  /// No description provided for @film_cine.
  ///
  /// In ko, this message translates to:
  /// **'시네'**
  String get film_cine;

  /// No description provided for @film_cine_d.
  ///
  /// In ko, this message translates to:
  /// **'낮은 대비·낮은 채도의 영화 톤'**
  String get film_cine_d;

  /// No description provided for @film_mono.
  ///
  /// In ko, this message translates to:
  /// **'모노'**
  String get film_mono;

  /// No description provided for @film_mono_d.
  ///
  /// In ko, this message translates to:
  /// **'고운 입자의 섬세한 흑백'**
  String get film_mono_d;

  /// No description provided for @film_positive.
  ///
  /// In ko, this message translates to:
  /// **'포지티브'**
  String get film_positive;

  /// No description provided for @film_positive_d.
  ///
  /// In ko, this message translates to:
  /// **'선명하고 따뜻한 슬라이드 필름 느낌'**
  String get film_positive_d;

  /// No description provided for @film_negative.
  ///
  /// In ko, this message translates to:
  /// **'네거티브'**
  String get film_negative;

  /// No description provided for @film_negative_d.
  ///
  /// In ko, this message translates to:
  /// **'부드러운 대비, 물빠진 컬러'**
  String get film_negative_d;

  /// No description provided for @film_hardmono.
  ///
  /// In ko, this message translates to:
  /// **'하드 모노'**
  String get film_hardmono;

  /// No description provided for @film_hardmono_d.
  ///
  /// In ko, this message translates to:
  /// **'강한 대비·거친 입자의 스트리트 흑백'**
  String get film_hardmono_d;

  /// No description provided for @tabBasic.
  ///
  /// In ko, this message translates to:
  /// **'기본'**
  String get tabBasic;

  /// No description provided for @tabTone.
  ///
  /// In ko, this message translates to:
  /// **'톤'**
  String get tabTone;

  /// No description provided for @tabTexture.
  ///
  /// In ko, this message translates to:
  /// **'질감'**
  String get tabTexture;

  /// No description provided for @tabMono.
  ///
  /// In ko, this message translates to:
  /// **'흑백'**
  String get tabMono;

  /// No description provided for @tabColor.
  ///
  /// In ko, this message translates to:
  /// **'컬러'**
  String get tabColor;

  /// No description provided for @tabSem.
  ///
  /// In ko, this message translates to:
  /// **'{name} 탭'**
  String tabSem(String name);

  /// No description provided for @sampleImage.
  ///
  /// In ko, this message translates to:
  /// **'샘플 이미지'**
  String get sampleImage;

  /// No description provided for @recentPhoto.
  ///
  /// In ko, this message translates to:
  /// **'최근 사진'**
  String get recentPhoto;

  /// No description provided for @pickedPhoto.
  ///
  /// In ko, this message translates to:
  /// **'선택한 사진'**
  String get pickedPhoto;

  /// No description provided for @resetAllTitle.
  ///
  /// In ko, this message translates to:
  /// **'모두 초기화'**
  String get resetAllTitle;

  /// No description provided for @resetAllBody.
  ///
  /// In ko, this message translates to:
  /// **'\"{name}\" 시작값으로 되돌릴까요?'**
  String resetAllBody(String name);

  /// No description provided for @savedNamed.
  ///
  /// In ko, this message translates to:
  /// **'\"{name}\" 저장됨'**
  String savedNamed(String name);

  /// No description provided for @deleteFilterTitle.
  ///
  /// In ko, this message translates to:
  /// **'필터 삭제'**
  String get deleteFilterTitle;

  /// No description provided for @deleteFilterBody.
  ///
  /// In ko, this message translates to:
  /// **'\"{name}\" 필터를 삭제할까요?'**
  String deleteFilterBody(String name);

  /// No description provided for @leaveTitle.
  ///
  /// In ko, this message translates to:
  /// **'저장하지 않고 나갈까요?'**
  String get leaveTitle;

  /// No description provided for @leaveBody.
  ///
  /// In ko, this message translates to:
  /// **'바꾼 값은 사라져요.'**
  String get leaveBody;

  /// No description provided for @leave.
  ///
  /// In ko, this message translates to:
  /// **'나가기'**
  String get leave;

  /// No description provided for @preview.
  ///
  /// In ko, this message translates to:
  /// **'미리보기'**
  String get preview;

  /// No description provided for @holdToCompare.
  ///
  /// In ko, this message translates to:
  /// **'길게 눌러 원본 비교'**
  String get holdToCompare;

  /// No description provided for @changePhoto.
  ///
  /// In ko, this message translates to:
  /// **'사진 바꾸기'**
  String get changePhoto;

  /// No description provided for @original.
  ///
  /// In ko, this message translates to:
  /// **'원본'**
  String get original;

  /// No description provided for @name.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get name;

  /// No description provided for @startFrom.
  ///
  /// In ko, this message translates to:
  /// **'시작점'**
  String get startFrom;

  /// No description provided for @exposure.
  ///
  /// In ko, this message translates to:
  /// **'노출'**
  String get exposure;

  /// No description provided for @contrast.
  ///
  /// In ko, this message translates to:
  /// **'대비'**
  String get contrast;

  /// No description provided for @saturation.
  ///
  /// In ko, this message translates to:
  /// **'채도'**
  String get saturation;

  /// No description provided for @warmth.
  ///
  /// In ko, this message translates to:
  /// **'색온도'**
  String get warmth;

  /// No description provided for @tint.
  ///
  /// In ko, this message translates to:
  /// **'틴트'**
  String get tint;

  /// No description provided for @highlights.
  ///
  /// In ko, this message translates to:
  /// **'하이라이트'**
  String get highlights;

  /// No description provided for @shadows.
  ///
  /// In ko, this message translates to:
  /// **'섀도'**
  String get shadows;

  /// No description provided for @fade.
  ///
  /// In ko, this message translates to:
  /// **'페이드'**
  String get fade;

  /// No description provided for @clarity.
  ///
  /// In ko, this message translates to:
  /// **'클래리티'**
  String get clarity;

  /// No description provided for @grainAmount.
  ///
  /// In ko, this message translates to:
  /// **'그레인 양'**
  String get grainAmount;

  /// No description provided for @grainSize.
  ///
  /// In ko, this message translates to:
  /// **'입자 크기'**
  String get grainSize;

  /// No description provided for @vignette.
  ///
  /// In ko, this message translates to:
  /// **'비네팅'**
  String get vignette;

  /// No description provided for @mono.
  ///
  /// In ko, this message translates to:
  /// **'흑백'**
  String get mono;

  /// No description provided for @colorFilter.
  ///
  /// In ko, this message translates to:
  /// **'컬러 필터'**
  String get colorFilter;

  /// No description provided for @colorFilterSem.
  ///
  /// In ko, this message translates to:
  /// **'컬러 필터 {name}'**
  String colorFilterSem(String name);

  /// No description provided for @monoNone.
  ///
  /// In ko, this message translates to:
  /// **'없음'**
  String get monoNone;

  /// No description provided for @monoYellow.
  ///
  /// In ko, this message translates to:
  /// **'옐로'**
  String get monoYellow;

  /// No description provided for @monoRed.
  ///
  /// In ko, this message translates to:
  /// **'레드'**
  String get monoRed;

  /// No description provided for @monoGreen.
  ///
  /// In ko, this message translates to:
  /// **'그린'**
  String get monoGreen;

  /// No description provided for @shadowHue.
  ///
  /// In ko, this message translates to:
  /// **'섀도 색상'**
  String get shadowHue;

  /// No description provided for @shadowAmount.
  ///
  /// In ko, this message translates to:
  /// **'섀도 색 양'**
  String get shadowAmount;

  /// No description provided for @highlightHue.
  ///
  /// In ko, this message translates to:
  /// **'하이라이트 색상'**
  String get highlightHue;

  /// No description provided for @highlightAmount.
  ///
  /// In ko, this message translates to:
  /// **'하이라이트 색 양'**
  String get highlightAmount;

  /// No description provided for @plus.
  ///
  /// In ko, this message translates to:
  /// **'플러스'**
  String get plus;

  /// No description provided for @minus.
  ///
  /// In ko, this message translates to:
  /// **'마이너스'**
  String get minus;

  /// No description provided for @deletePhotoTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진 지우기'**
  String get deletePhotoTitle;

  /// No description provided for @deletePhotoBody.
  ///
  /// In ko, this message translates to:
  /// **'이 사진을 앱 목록에서 지울까요? 갤러리의 \'{album}\' 앨범에는 남아 있어요.'**
  String deletePhotoBody(String album);

  /// No description provided for @deletePhotoOk.
  ///
  /// In ko, this message translates to:
  /// **'지우기'**
  String get deletePhotoOk;

  /// No description provided for @noPhotosYet.
  ///
  /// In ko, this message translates to:
  /// **'아직 찍은 사진이 없어요'**
  String get noPhotosYet;

  /// No description provided for @goShoot.
  ///
  /// In ko, this message translates to:
  /// **'촬영하러 가기'**
  String get goShoot;

  /// No description provided for @deleteFromApp.
  ///
  /// In ko, this message translates to:
  /// **'앱에서 삭제'**
  String get deleteFromApp;

  /// No description provided for @shareText.
  ///
  /// In ko, this message translates to:
  /// **'{app} · {mm}mm {alias} · {film}'**
  String shareText(String alias, String app, String film, String mm);

  /// No description provided for @secLens.
  ///
  /// In ko, this message translates to:
  /// **'렌즈 보정'**
  String get secLens;

  /// No description provided for @manualCal.
  ///
  /// In ko, this message translates to:
  /// **'수동 보정 사용'**
  String get manualCal;

  /// No description provided for @manualCalSub.
  ///
  /// In ko, this message translates to:
  /// **'기기 표·자동 감지 대신 아래 값을 1배 화각으로 써요'**
  String get manualCalSub;

  /// No description provided for @baseFocal.
  ///
  /// In ko, this message translates to:
  /// **'기본 렌즈 환산 화각'**
  String get baseFocal;

  /// No description provided for @secAssist.
  ///
  /// In ko, this message translates to:
  /// **'촬영 보조'**
  String get secAssist;

  /// No description provided for @thirdsGrid.
  ///
  /// In ko, this message translates to:
  /// **'3분할 그리드'**
  String get thirdsGrid;

  /// No description provided for @frameCorners.
  ///
  /// In ko, this message translates to:
  /// **'프레임 라인 코너'**
  String get frameCorners;

  /// No description provided for @frameCornersSub.
  ///
  /// In ko, this message translates to:
  /// **'뷰파인더 네 모서리 표시'**
  String get frameCornersSub;

  /// No description provided for @volumeShutter.
  ///
  /// In ko, this message translates to:
  /// **'볼륨 키로 촬영'**
  String get volumeShutter;

  /// No description provided for @volumeShutterSub.
  ///
  /// In ko, this message translates to:
  /// **'촬영 화면에서 볼륨 업·다운으로 사진을 찍어요. 길게 눌러도 한 장만 찍혀요'**
  String get volumeShutterSub;

  /// No description provided for @secFeedback.
  ///
  /// In ko, this message translates to:
  /// **'피드백'**
  String get secFeedback;

  /// No description provided for @haptics.
  ///
  /// In ko, this message translates to:
  /// **'햅틱'**
  String get haptics;

  /// No description provided for @hapticsSub.
  ///
  /// In ko, this message translates to:
  /// **'다이얼·셔터 진동'**
  String get hapticsSub;

  /// No description provided for @shutterSound.
  ///
  /// In ko, this message translates to:
  /// **'셔터음'**
  String get shutterSound;

  /// No description provided for @shutterSoundSub.
  ///
  /// In ko, this message translates to:
  /// **'벨소리 모드에서는 기본 카메라와 같은 크기로 나고, 무음·진동 모드에서는 나지 않아요'**
  String get shutterSoundSub;

  /// No description provided for @followsSystem.
  ///
  /// In ko, this message translates to:
  /// **'시스템 설정'**
  String get followsSystem;

  /// No description provided for @shutterSoundSubKr.
  ///
  /// In ko, this message translates to:
  /// **'기본 카메라와 같은 크기 · 한국 기준(TTA 표준)이라 무음·진동 모드에서도 나요'**
  String get shutterSoundSubKr;

  /// No description provided for @shutterSoundSubEnforced.
  ///
  /// In ko, this message translates to:
  /// **'기본 카메라와 같은 크기 · 무음·진동 모드에서도 나요'**
  String get shutterSoundSubEnforced;

  /// No description provided for @shutterAlwaysOn.
  ///
  /// In ko, this message translates to:
  /// **'항상 켬'**
  String get shutterAlwaysOn;

  /// No description provided for @secSave.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get secSave;

  /// No description provided for @resolution.
  ///
  /// In ko, this message translates to:
  /// **'저장 해상도'**
  String get resolution;

  /// No description provided for @resolutionSub.
  ///
  /// In ko, this message translates to:
  /// **'원본은 현상이 느리고 메모리를 더 써요'**
  String get resolutionSub;

  /// No description provided for @resOriginal.
  ///
  /// In ko, this message translates to:
  /// **'원본'**
  String get resOriginal;

  /// No description provided for @resLongEdge.
  ///
  /// In ko, this message translates to:
  /// **'긴 변 {n}'**
  String resLongEdge(int n);

  /// No description provided for @jpegQuality.
  ///
  /// In ko, this message translates to:
  /// **'JPEG 품질'**
  String get jpegQuality;

  /// No description provided for @proTitle.
  ///
  /// In ko, this message translates to:
  /// **'Prime Lens Pro'**
  String get proTitle;

  /// No description provided for @proLead.
  ///
  /// In ko, this message translates to:
  /// **'한 번 사면 모든 렌즈와 필름을 계속 써요.'**
  String get proLead;

  /// No description provided for @proReasonLens.
  ///
  /// In ko, this message translates to:
  /// **'{n}mm {alias} · Pro 렌즈'**
  String proReasonLens(String alias, int n);

  /// No description provided for @proReasonFilm.
  ///
  /// In ko, this message translates to:
  /// **'{name} · Pro 필름'**
  String proReasonFilm(String name);

  /// No description provided for @proReasonEditor.
  ///
  /// In ko, this message translates to:
  /// **'필터 편집기 · Pro 기능'**
  String get proReasonEditor;

  /// No description provided for @proRowLenses.
  ///
  /// In ko, this message translates to:
  /// **'렌즈'**
  String get proRowLenses;

  /// No description provided for @proRowFilms.
  ///
  /// In ko, this message translates to:
  /// **'필름'**
  String get proRowFilms;

  /// No description provided for @proRowFilmsValue.
  ///
  /// In ko, this message translates to:
  /// **'{n}종 추가 · 전부 {a}종'**
  String proRowFilmsValue(int a, int n);

  /// No description provided for @proRowEditor.
  ///
  /// In ko, this message translates to:
  /// **'편집기'**
  String get proRowEditor;

  /// No description provided for @proRowEditorValue.
  ///
  /// In ko, this message translates to:
  /// **'필터 편집 · 내 필터 저장'**
  String get proRowEditorValue;

  /// No description provided for @proRowTerms.
  ///
  /// In ko, this message translates to:
  /// **'결제'**
  String get proRowTerms;

  /// No description provided for @proRowTermsValue.
  ///
  /// In ko, this message translates to:
  /// **'1회 구매 · 구독·광고 없음'**
  String get proRowTermsValue;

  /// No description provided for @proBuy.
  ///
  /// In ko, this message translates to:
  /// **'{price} 구매'**
  String proBuy(String price);

  /// No description provided for @proBuyNoPrice.
  ///
  /// In ko, this message translates to:
  /// **'구매'**
  String get proBuyNoPrice;

  /// No description provided for @proPurchasing.
  ///
  /// In ko, this message translates to:
  /// **'결제 진행 중…'**
  String get proPurchasing;

  /// No description provided for @proLoading.
  ///
  /// In ko, this message translates to:
  /// **'스토어 확인 중…'**
  String get proLoading;

  /// No description provided for @proPending.
  ///
  /// In ko, this message translates to:
  /// **'결제 대기 중이에요. 완료되면 자동으로 열려요.'**
  String get proPending;

  /// No description provided for @proUnavailable.
  ///
  /// In ko, this message translates to:
  /// **'지금은 스토어에 연결할 수 없어요. 무료 기능은 그대로 쓸 수 있어요.'**
  String get proUnavailable;

  /// No description provided for @proError.
  ///
  /// In ko, this message translates to:
  /// **'결제를 마치지 못했어요. 다시 시도해 주세요.'**
  String get proError;

  /// No description provided for @proRestore.
  ///
  /// In ko, this message translates to:
  /// **'구매 복원'**
  String get proRestore;

  /// No description provided for @proRestoreSub.
  ///
  /// In ko, this message translates to:
  /// **'이전에 산 Pro를 다시 불러와요'**
  String get proRestoreSub;

  /// No description provided for @proRestored.
  ///
  /// In ko, this message translates to:
  /// **'Pro를 복원했어요'**
  String get proRestored;

  /// No description provided for @proNothingToRestore.
  ///
  /// In ko, this message translates to:
  /// **'이 계정에서 구매 내역을 찾지 못했어요'**
  String get proNothingToRestore;

  /// No description provided for @proRestoreFailed.
  ///
  /// In ko, this message translates to:
  /// **'복원하지 못했어요. 스토어 연결을 확인해 주세요.'**
  String get proRestoreFailed;

  /// No description provided for @proNote.
  ///
  /// In ko, this message translates to:
  /// **'결제는 Google Play·App Store가 처리해요. 같은 계정이면 다른 기기에서도 복원돼요.'**
  String get proNote;

  /// No description provided for @proOwned.
  ///
  /// In ko, this message translates to:
  /// **'Pro 사용 중 · 고마워요'**
  String get proOwned;

  /// No description provided for @proUnlockedNow.
  ///
  /// In ko, this message translates to:
  /// **'모든 렌즈와 필름이 열렸어요'**
  String get proUnlockedNow;

  /// No description provided for @proNotNow.
  ///
  /// In ko, this message translates to:
  /// **'나중에'**
  String get proNotNow;

  /// No description provided for @proLockedSem.
  ///
  /// In ko, this message translates to:
  /// **'{name}, 잠김, Pro'**
  String proLockedSem(String name);

  /// No description provided for @proLockedHint.
  ///
  /// In ko, this message translates to:
  /// **'두 번 탭하여 Pro 안내 보기'**
  String get proLockedHint;

  /// No description provided for @secPro.
  ///
  /// In ko, this message translates to:
  /// **'Pro'**
  String get secPro;

  /// No description provided for @proStatusFree.
  ///
  /// In ko, this message translates to:
  /// **'무료 버전'**
  String get proStatusFree;

  /// No description provided for @proStatusFreeSub.
  ///
  /// In ko, this message translates to:
  /// **'35mm와 필름 4종 · Pro는 1회 구매'**
  String get proStatusFreeSub;

  /// No description provided for @proStatusOwnedSub.
  ///
  /// In ko, this message translates to:
  /// **'모든 렌즈·필름·편집기'**
  String get proStatusOwnedSub;

  /// No description provided for @proSeeMore.
  ///
  /// In ko, this message translates to:
  /// **'Pro 보기'**
  String get proSeeMore;

  /// No description provided for @debugPro.
  ///
  /// In ko, this message translates to:
  /// **'[디버그] Pro 강제 열기'**
  String get debugPro;

  /// No description provided for @debugProSub.
  ///
  /// In ko, this message translates to:
  /// **'디버그 빌드에만 보여요 · 테스트용'**
  String get debugProSub;

  /// No description provided for @secInfo.
  ///
  /// In ko, this message translates to:
  /// **'정보'**
  String get secInfo;

  /// No description provided for @focalGuide.
  ///
  /// In ko, this message translates to:
  /// **'각 화각마다 \"그 화각 이하에서 가장 긴 렌즈\"를 고르고 나머지는 줌으로 맞춰요. 폰이 초광각 전환을 허용하지 않으면 24·28mm는 기본 화각까지만 넓어지고, 최대 줌을 넘으면 저장할 때 가운데를 잘라내요(주황 프레임). 사진에는 화각·렌즈·필름 정보가 EXIF로 함께 저장돼요.'**
  String get focalGuide;

  /// No description provided for @licenses.
  ///
  /// In ko, this message translates to:
  /// **'오픈소스 라이선스'**
  String get licenses;

  /// No description provided for @licensesSub.
  ///
  /// In ko, this message translates to:
  /// **'서체 IBM Plex (SIL OFL 1.1), 샘플 사진 (CC0) 포함'**
  String get licensesSub;

  /// No description provided for @deviceLens.
  ///
  /// In ko, this message translates to:
  /// **'기기 렌즈 정보'**
  String get deviceLens;

  /// No description provided for @detecting.
  ///
  /// In ko, this message translates to:
  /// **'감지 중…'**
  String get detecting;

  /// No description provided for @model.
  ///
  /// In ko, this message translates to:
  /// **'기종'**
  String get model;

  /// No description provided for @modelCode.
  ///
  /// In ko, this message translates to:
  /// **'모델 코드'**
  String get modelCode;

  /// No description provided for @calSource.
  ///
  /// In ko, this message translates to:
  /// **'보정 출처'**
  String get calSource;

  /// No description provided for @eq1x.
  ///
  /// In ko, this message translates to:
  /// **'1배 환산'**
  String get eq1x;

  /// No description provided for @lenses.
  ///
  /// In ko, this message translates to:
  /// **'렌즈'**
  String get lenses;

  /// No description provided for @lensPerFocal.
  ///
  /// In ko, this message translates to:
  /// **'화각별 사용 렌즈'**
  String get lensPerFocal;

  /// No description provided for @rawDetect.
  ///
  /// In ko, this message translates to:
  /// **'자동 감지 원본값'**
  String get rawDetect;

  /// No description provided for @cameraCount.
  ///
  /// In ko, this message translates to:
  /// **'카메라 {n}개'**
  String cameraCount(int n);

  /// No description provided for @rawLogical.
  ///
  /// In ko, this message translates to:
  /// **'논리 멀티'**
  String get rawLogical;

  /// No description provided for @rawSensor.
  ///
  /// In ko, this message translates to:
  /// **'센서 {v}mm'**
  String rawSensor(String v);

  /// No description provided for @rawHfov.
  ///
  /// In ko, this message translates to:
  /// **'가로화각 {v}°'**
  String rawHfov(String v);

  /// No description provided for @rawEq.
  ///
  /// In ko, this message translates to:
  /// **'환산 {v}mm'**
  String rawEq(String v);

  /// No description provided for @rawZoom.
  ///
  /// In ko, this message translates to:
  /// **'줌 {v}'**
  String rawZoom(String v);

  /// No description provided for @rawPhysical.
  ///
  /// In ko, this message translates to:
  /// **'물리'**
  String get rawPhysical;

  /// No description provided for @unknownModel.
  ///
  /// In ko, this message translates to:
  /// **'알 수 없음'**
  String get unknownModel;
}

class _LDelegate extends LocalizationsDelegate<L> {
  const _LDelegate();

  @override
  Future<L> load(Locale locale) {
    return SynchronousFuture<L>(lookupL(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_LDelegate old) => false;
}

L lookupL(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return LEn();
    case 'ko':
      return LKo();
  }

  throw FlutterError(
    'L.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

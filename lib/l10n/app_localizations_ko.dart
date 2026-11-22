// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class LKo extends L {
  LKo([String locale = 'ko']) : super(locale);

  @override
  String get appName => 'Prime Lens Camera';

  @override
  String get brandEngrave => 'PRIME LENS';

  @override
  String get back => '뒤로';

  @override
  String get close => '닫기';

  @override
  String get cancel => '취소';

  @override
  String get save => '저장';

  @override
  String get reset => '초기화';

  @override
  String get delete => '삭제';

  @override
  String get share => '공유';

  @override
  String get settings => '설정';

  @override
  String get editFilter => '필터 편집';

  @override
  String get myFilterDefault => '내 필터';

  @override
  String myPrefix(String name) {
    return '내 $name';
  }

  @override
  String get mineTag => '내';

  @override
  String get cropMode => '크롭 촬영';

  @override
  String get editThisFilm => '이 필름 편집';

  @override
  String get alias24 => 'Street';

  @override
  String get alias28 => 'Snap';

  @override
  String get alias35 => 'Story';

  @override
  String get alias50 => 'Eye';

  @override
  String get alias75 => 'Portrait';

  @override
  String get flash => '플래시';

  @override
  String get flashOff => '꺼짐';

  @override
  String get flashAuto => '자동';

  @override
  String get flashOn => '켜짐';

  @override
  String get tapToChange => '두 번 탭하여 변경';

  @override
  String get grid => '격자';

  @override
  String get viewfinder => '뷰파인더';

  @override
  String get viewfinderHint => '두 번 탭하여 초점 맞추기, 좌우로 밀어 필름 바꾸기';

  @override
  String get preparing => '준비 중';

  @override
  String get retry => '다시 시도';

  @override
  String errNoCamera(String code) {
    return '카메라를 찾을 수 없어요 ($code)';
  }

  @override
  String get errNoCameras => '사용 가능한 카메라가 없어요';

  @override
  String get errPermission => '카메라 권한이 필요해요. 설정에서 권한을 허용해 주세요.';

  @override
  String errOpen(String code) {
    return '카메라를 열 수 없어요 ($code)';
  }

  @override
  String get saved => '저장됨';

  @override
  String get gallerySaveFailed => '갤러리 저장 실패 (앱 안에는 저장됨)';

  @override
  String get recentPhotos => '최근 사진 보기';

  @override
  String get noRecentPhotos => '최근 사진 없음';

  @override
  String get switchCamera => '카메라 전환';

  @override
  String get front => '전면';

  @override
  String get back_ => '후면';

  @override
  String get shutter => '촬영';

  @override
  String get prevFilm => '이전 필름';

  @override
  String get nextFilm => '다음 필름';

  @override
  String filmLabel(String name) {
    return '필름 $name';
  }

  @override
  String get filmPlateHint => '두 번 탭하여 필름 목록 열기, 길게 눌러 편집';

  @override
  String get optical => '광학';

  @override
  String zoomX(String x) {
    return '줌 ×$x';
  }

  @override
  String get maxWide => '최대 광각';

  @override
  String cropX(String x) {
    return '크롭 ×$x';
  }

  @override
  String get saveFailed => '저장 실패';

  @override
  String developing(int n) {
    return '현상 중 $n';
  }

  @override
  String shotsTodaySem(int n) {
    return '오늘 $n장 촬영';
  }

  @override
  String get frontCameraSem => '전면 카메라';

  @override
  String mmSem(int n) {
    return '$n밀리미터';
  }

  @override
  String lensOpticalSem(String lens) {
    return '$lens 렌즈 광학';
  }

  @override
  String lensDigitalSem(String lens, String x) {
    return '$lens 렌즈 $x배';
  }

  @override
  String cropSem(String x) {
    return '크롭 $x배';
  }

  @override
  String get focalRing => '화각';

  @override
  String saveArea(String x) {
    return '저장 영역 ×$x';
  }

  @override
  String get lensUltraWide => '초광각';

  @override
  String get lensWide => '광각';

  @override
  String get lensTele => '망원';

  @override
  String get srcTable => '기기 표';

  @override
  String get srcAuto => '자동 감지';

  @override
  String get srcManual => '수동 설정';

  @override
  String get filmSelect => '필름 선택';

  @override
  String filmCounts(int a, int b) {
    return '기본 $a · 내 필터 $b';
  }

  @override
  String get filmCellHint => '두 번 탭하여 선택, 길게 눌러 편집';

  @override
  String get newFilter => '새 필터';

  @override
  String get newFilterCell => '+ 새 필터';

  @override
  String get sceneStreet => '거리';

  @override
  String get sceneLandscape => '풍경';

  @override
  String get sceneFood => '음식';

  @override
  String get scenePeople => '사람';

  @override
  String get sceneMine => '내 사진';

  @override
  String get sampleLabel => '샘플';

  @override
  String sceneSem(String name) {
    return '샘플 장면 $name';
  }

  @override
  String get sceneHint => '썸네일을 좌우로 밀어도 장면이 바뀌어요';

  @override
  String get film_std => '스탠다드';

  @override
  String get film_std_d => '보정 없는 기본';

  @override
  String get film_chrome => '크롬';

  @override
  String get film_chrome_d => '차분한 채도, 단단한 섀도의 다큐 톤';

  @override
  String get film_vivid => '비비드';

  @override
  String get film_vivid_d => '진한 채도와 깊은 대비의 풍경용';

  @override
  String get film_neg => '네거';

  @override
  String get film_neg_d => '청록 섀도·따뜻한 하이라이트의 네거티브 필름 톤';

  @override
  String get film_cine => '시네';

  @override
  String get film_cine_d => '낮은 대비·낮은 채도의 영화 톤';

  @override
  String get film_mono => '모노';

  @override
  String get film_mono_d => '고운 입자의 섬세한 흑백';

  @override
  String get film_positive => '포지티브';

  @override
  String get film_positive_d => '선명하고 따뜻한 슬라이드 필름 느낌';

  @override
  String get film_negative => '네거티브';

  @override
  String get film_negative_d => '부드러운 대비, 물빠진 컬러';

  @override
  String get film_hardmono => '하드 모노';

  @override
  String get film_hardmono_d => '강한 대비·거친 입자의 스트리트 흑백';

  @override
  String get tabBasic => '기본';

  @override
  String get tabTone => '톤';

  @override
  String get tabTexture => '질감';

  @override
  String get tabMono => '흑백';

  @override
  String get tabColor => '컬러';

  @override
  String tabSem(String name) {
    return '$name 탭';
  }

  @override
  String get sampleImage => '샘플 이미지';

  @override
  String get recentPhoto => '최근 사진';

  @override
  String get pickedPhoto => '선택한 사진';

  @override
  String get resetAllTitle => '모두 초기화';

  @override
  String resetAllBody(String name) {
    return '\"$name\" 시작값으로 되돌릴까요?';
  }

  @override
  String savedNamed(String name) {
    return '\"$name\" 저장됨';
  }

  @override
  String get deleteFilterTitle => '필터 삭제';

  @override
  String deleteFilterBody(String name) {
    return '\"$name\" 필터를 삭제할까요?';
  }

  @override
  String get leaveTitle => '저장하지 않고 나갈까요?';

  @override
  String get leaveBody => '바꾼 값은 사라져요.';

  @override
  String get leave => '나가기';

  @override
  String get preview => '미리보기';

  @override
  String get holdToCompare => '길게 눌러 원본 비교';

  @override
  String get changePhoto => '사진 바꾸기';

  @override
  String get original => '원본';

  @override
  String get name => '이름';

  @override
  String get startFrom => '시작점';

  @override
  String get exposure => '노출';

  @override
  String get contrast => '대비';

  @override
  String get saturation => '채도';

  @override
  String get warmth => '색온도';

  @override
  String get tint => '틴트';

  @override
  String get highlights => '하이라이트';

  @override
  String get shadows => '섀도';

  @override
  String get fade => '페이드';

  @override
  String get clarity => '클래리티';

  @override
  String get grainAmount => '그레인 양';

  @override
  String get grainSize => '입자 크기';

  @override
  String get vignette => '비네팅';

  @override
  String get mono => '흑백';

  @override
  String get colorFilter => '컬러 필터';

  @override
  String colorFilterSem(String name) {
    return '컬러 필터 $name';
  }

  @override
  String get monoNone => '없음';

  @override
  String get monoYellow => '옐로';

  @override
  String get monoRed => '레드';

  @override
  String get monoGreen => '그린';

  @override
  String get shadowHue => '섀도 색상';

  @override
  String get shadowAmount => '섀도 색 양';

  @override
  String get highlightHue => '하이라이트 색상';

  @override
  String get highlightAmount => '하이라이트 색 양';

  @override
  String get plus => '플러스';

  @override
  String get minus => '마이너스';

  @override
  String get deletePhotoTitle => '사진 지우기';

  @override
  String deletePhotoBody(String album) {
    return '이 사진을 앱 목록에서 지울까요? 갤러리의 \'$album\' 앨범에는 남아 있어요.';
  }

  @override
  String get deletePhotoOk => '지우기';

  @override
  String get noPhotosYet => '아직 찍은 사진이 없어요';

  @override
  String get goShoot => '촬영하러 가기';

  @override
  String get deleteFromApp => '앱에서 삭제';

  @override
  String shareText(String alias, String app, String film, String mm) {
    return '$app · ${mm}mm $alias · $film';
  }

  @override
  String get secLens => '렌즈 보정';

  @override
  String get manualCal => '수동 보정 사용';

  @override
  String get manualCalSub => '기기 표·자동 감지 대신 아래 값을 1배 화각으로 써요';

  @override
  String get baseFocal => '기본 렌즈 환산 화각';

  @override
  String get secAssist => '촬영 보조';

  @override
  String get thirdsGrid => '3분할 그리드';

  @override
  String get frameCorners => '프레임 라인 코너';

  @override
  String get frameCornersSub => '뷰파인더 네 모서리 표시';

  @override
  String get volumeShutter => '볼륨 키로 촬영';

  @override
  String get volumeShutterSub => '촬영 화면에서 볼륨 업·다운으로 사진을 찍어요. 길게 눌러도 한 장만 찍혀요';

  @override
  String get secFeedback => '피드백';

  @override
  String get haptics => '햅틱';

  @override
  String get hapticsSub => '다이얼·셔터 진동';

  @override
  String get shutterSound => '셔터음';

  @override
  String get shutterSoundSub =>
      '벨소리 모드에서는 기본 카메라와 같은 크기로 나고, 무음·진동 모드에서는 나지 않아요';

  @override
  String get followsSystem => '시스템 설정';

  @override
  String get shutterSoundSubKr =>
      '기본 카메라와 같은 크기 · 한국 기준(TTA 표준)이라 무음·진동 모드에서도 나요';

  @override
  String get shutterSoundSubEnforced => '기본 카메라와 같은 크기 · 무음·진동 모드에서도 나요';

  @override
  String get shutterAlwaysOn => '항상 켬';

  @override
  String get secSave => '저장';

  @override
  String get resolution => '저장 해상도';

  @override
  String get resolutionSub => '원본은 현상이 느리고 메모리를 더 써요';

  @override
  String get resOriginal => '원본';

  @override
  String resLongEdge(int n) {
    return '긴 변 $n';
  }

  @override
  String get jpegQuality => 'JPEG 품질';

  @override
  String get proTitle => 'Prime Lens Pro';

  @override
  String get proLead => '한 번 사면 모든 렌즈와 필름을 계속 써요.';

  @override
  String proReasonLens(String alias, int n) {
    return '${n}mm $alias · Pro 렌즈';
  }

  @override
  String proReasonFilm(String name) {
    return '$name · Pro 필름';
  }

  @override
  String get proReasonEditor => '필터 편집기 · Pro 기능';

  @override
  String get proRowLenses => '렌즈';

  @override
  String get proRowFilms => '필름';

  @override
  String proRowFilmsValue(int a, int n) {
    return '$n종 추가 · 전부 $a종';
  }

  @override
  String get proRowEditor => '편집기';

  @override
  String get proRowEditorValue => '필터 편집 · 내 필터 저장';

  @override
  String get proRowTerms => '결제';

  @override
  String get proRowTermsValue => '1회 구매 · 구독·광고 없음';

  @override
  String proBuy(String price) {
    return '$price 구매';
  }

  @override
  String get proBuyNoPrice => '구매';

  @override
  String get proPurchasing => '결제 진행 중…';

  @override
  String get proLoading => '스토어 확인 중…';

  @override
  String get proPending => '결제 대기 중이에요. 완료되면 자동으로 열려요.';

  @override
  String get proUnavailable => '지금은 스토어에 연결할 수 없어요. 무료 기능은 그대로 쓸 수 있어요.';

  @override
  String get proError => '결제를 마치지 못했어요. 다시 시도해 주세요.';

  @override
  String get proRestore => '구매 복원';

  @override
  String get proRestoreSub => '이전에 산 Pro를 다시 불러와요';

  @override
  String get proRestored => 'Pro를 복원했어요';

  @override
  String get proNothingToRestore => '이 계정에서 구매 내역을 찾지 못했어요';

  @override
  String get proRestoreFailed => '복원하지 못했어요. 스토어 연결을 확인해 주세요.';

  @override
  String get proNote =>
      '결제는 Google Play·App Store가 처리해요. 같은 계정이면 다른 기기에서도 복원돼요.';

  @override
  String get proOwned => 'Pro 사용 중 · 고마워요';

  @override
  String get proUnlockedNow => '모든 렌즈와 필름이 열렸어요';

  @override
  String get proNotNow => '나중에';

  @override
  String proLockedSem(String name) {
    return '$name, 잠김, Pro';
  }

  @override
  String get proLockedHint => '두 번 탭하여 Pro 안내 보기';

  @override
  String get secPro => 'Pro';

  @override
  String get proStatusFree => '무료 버전';

  @override
  String get proStatusFreeSub => '35mm와 필름 4종 · Pro는 1회 구매';

  @override
  String get proStatusOwnedSub => '모든 렌즈·필름·편집기';

  @override
  String get proSeeMore => 'Pro 보기';

  @override
  String get debugPro => '[디버그] Pro 강제 열기';

  @override
  String get debugProSub => '디버그 빌드에만 보여요 · 테스트용';

  @override
  String get secInfo => '정보';

  @override
  String get focalGuide =>
      '각 화각마다 \"그 화각 이하에서 가장 긴 렌즈\"를 고르고 나머지는 줌으로 맞춰요. 폰이 초광각 전환을 허용하지 않으면 24·28mm는 기본 화각까지만 넓어지고, 최대 줌을 넘으면 저장할 때 가운데를 잘라내요(주황 프레임). 사진에는 화각·렌즈·필름 정보가 EXIF로 함께 저장돼요.';

  @override
  String get licenses => '오픈소스 라이선스';

  @override
  String get licensesSub => '서체 IBM Plex (SIL OFL 1.1), 샘플 사진 (CC0) 포함';

  @override
  String get deviceLens => '기기 렌즈 정보';

  @override
  String get detecting => '감지 중…';

  @override
  String get model => '기종';

  @override
  String get modelCode => '모델 코드';

  @override
  String get calSource => '보정 출처';

  @override
  String get eq1x => '1배 환산';

  @override
  String get lenses => '렌즈';

  @override
  String get lensPerFocal => '화각별 사용 렌즈';

  @override
  String get rawDetect => '자동 감지 원본값';

  @override
  String cameraCount(int n) {
    return '카메라 $n개';
  }

  @override
  String get rawLogical => '논리 멀티';

  @override
  String rawSensor(String v) {
    return '센서 ${v}mm';
  }

  @override
  String rawHfov(String v) {
    return '가로화각 $v°';
  }

  @override
  String rawEq(String v) {
    return '환산 ${v}mm';
  }

  @override
  String rawZoom(String v) {
    return '줌 $v';
  }

  @override
  String get rawPhysical => '물리';

  @override
  String get unknownModel => '알 수 없음';
}

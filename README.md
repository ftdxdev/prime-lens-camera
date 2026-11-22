# Prime Lens Camera — v0.5.0

> 작업 기록: [WORKLOG.md](WORKLOG.md) · 변경 내역: [CHANGELOG.md](CHANGELOG.md) · 외부 자료 출처: [CREDITS.md](CREDITS.md)
>
> **Prime Lens Camera** — an Android-first Flutter camera app: pick a prime-lens focal length (24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait) with per-device calibration, shoot through trademark-safe film looks, build your own. Korean/English UI. Free + one-time **Pro** unlock (`primelens_pro`). Not yet tested on real hardware.

화각(24·28·35·50·75mm)을 골라 찍고, 필름 느낌 필터를 직접 만들어 쓰는 안드로이드 카메라 앱입니다. Flutter로 만들었습니다.

- 패키지: `com.aac.primelens` (iOS 번들 id 동일, 앱 이름 `Prime Lens Camera`)
- 저장소 폴더·Dart 패키지 이름은 그대로 `focal_cam` (내부 이름만, 화면·패키지 id에는 안 나옴)
- 최소 안드로이드: 7.0 (API 24)
- 화면: 세로 고정, **한국어 / 영어** (기기 언어가 한국어면 한국어, 그 밖은 영어). v0.3.0부터 디자인팀 "기계식 바디" UI (`design/DESIGN_SPEC.md`)

## v0.5.0 — 무료 + 1회 구매 Pro · 출시 준비

| 무료 촬영 (잠긴 렌즈) | Pro 시트 (50mm를 눌렀을 때) | Pro 시트 (영어, 필름) | 무료 필름 시트 |
|---|---|---|---|
| ![](screenshots/main_35mm_free_locked.png) | ![](screenshots/pro_sheet_lens50_ko.png) | ![](screenshots/pro_sheet_film_en.png) | ![](screenshots/film_select_sheet_free.png) |

- **무료**: 35mm Story + 필름 4칸(스탠다드·크롬·네거·모노). **Pro (1회 구매, 구독·광고 없음)**: 24·28·50·75mm, 필름 9종 전부, 필터 편집기·내 필터. 범위는 `lib/core/pro.dart`.
- 결제: `in_app_purchase`, 상품 id **`primelens_pro`**(비소모성). 구매·복원·acknowledge·기기 저장·시작 시 재확인. 스토어가 없으면 '연결 불가'만 표시하고 무료로 동작. 디버그 빌드에만 '[디버그] Pro 강제 열기'.
- 잠긴 화각·필름·편집기를 **직접 눌렀을 때만** Pro 시트가 열립니다(자동 팝업·타이머 없음).
- 저장 기본값 긴 변 4096px, 축소 디코드·디코드 예산 52MP·현상 한 번에 하나씩.
- 셔터음: **한국**에서는 무음·진동 모드에서도 표준(TTA) 크기로, **한국 밖**은 시스템 음량·무음 모드를 따름. 지역은 SIM → 통신망 → 시간대 → 지역 설정 순서로 판단(`lib/core/shutter_policy.dart`). 설정 문구도 지역별.
- 안드로이드 적응형 아이콘, iOS 권한 문구 en/ko, **업로드 키 서명**(키는 저장소 밖, 절차·백업은 `store/RELEASE.md`).
- 출시 문서: [`store/RELEASE.md`](store/RELEASE.md) · [`store/PLAY_CONSOLE_SETUP.md`](store/PLAY_CONSOLE_SETUP.md) (Play Console 설정 가이드) · 개인정보처리방침 공개본 https://primelens-legal.vercel.app/privacy (영문 `/privacy/en`, 문의 ftdxdev@gmail.com) · 개인정보처리방침 · 등록정보 ko/en · 데이터 보안 · 콘텐츠 등급.

## v0.4.0 — Prime Lens Camera · 화각 별칭 · 실제 샘플 사진 · 셔터음

| 촬영 (35mm Story · 크롬) | 필름 선택 (거리 샘플) | 필름 선택 (영어 · 풍경 샘플) | 편집기 |
|---|---|---|---|
| ![](screenshots/main_35mm_chrome_s26ultra.png) | ![](screenshots/film_select_sheet.png) | ![](screenshots/film_select_sheet_landscape_en.png) | ![](screenshots/editor_positive.png) |

### 이름 바꾸기 + 영어
- 앱 이름 **Prime Lens Camera** — 안드로이드 `android:label`, iOS `CFBundleDisplayName`, 상단 각인 `PRIME LENS`, 설정의 앱 정보·라이선스 화면.
- 패키지 id **`com.aac.primelens`** (안드로이드 `applicationId`/`namespace`, Kotlin 패키지, iOS `PRODUCT_BUNDLE_IDENTIFIER`, 네이티브 채널 `com.aac.primelens/device`). **id가 바뀌었으므로 기존 포칼캠(`com.aac.focalcam`)과는 다른 앱으로 설치됩니다** — 예전 앱은 따로 지워 주세요.
- 갤러리 앨범 **`Prime Lens`**, EXIF `Software=Prime Lens Camera`, 설명 `Prime Lens Camera 75mm (target 75mm) lens=tele …`, 파일 이름 `PL_20261122_140301_chrome.jpg` (예전 `FC_` 파일도 날짜를 읽음).
- 공유할 때 문구 `Prime Lens Camera · 35mm Story · 크롬`이 함께 갑니다.
- **다국어(arb)**: `lib/l10n/app_ko.arb`·`app_en.arb` (195개 문구, `tool/gen_arb.py`로 생성 → `flutter gen-l10n`). 기기 언어 목록의 첫 번째가 `ko`면 한국어, 아니면 영어. 내장 필름 이름·설명, 렌즈 종류, 보정 출처, 컬러 필터, TalkBack 문구까지 바뀝니다 (영어 필름 이름: Standard, Chrome, Vivid, Nega, Cine, Mono, Positive, Negative, Hard Mono).

### 화각 별칭
- **24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait** — 화각 링의 숫자 아래와 LCD 정보 스트립의 `mm` 뒤에 각인 스타일(IBM Plex Mono 10, 대문자, 자간)로 표시. 링: 선택 값은 `machined`, 나머지는 `dim`. 스트립: `mute`.
- 링 높이 60 → 64dp (눈금 10–20 · 숫자 중심 34 · 별칭 중심 54). 최대 광각 주황 점은 별칭 왼쪽으로 옮겼습니다 (`•STREET`).
- TalkBack: `35밀리미터 Story`. 별칭은 한국어·영어 모두 영문 그대로.

### 필름 선택 시트 — 실제 사진 샘플
- 각 필름 칸에 **실제 사진을 그 필름으로 현상한 썸네일**이 나옵니다. 장면 칩 `거리 · 풍경 · 음식 · 사람 | 내 사진`을 탭하거나 **썸네일을 좌우로 밀어** 장면을 바꿉니다 (이번 실행 동안 마지막 장면 기억). `내 사진`은 마지막으로 찍은 사진 — 아직 없으면 비활성.
- 사진 4장은 모두 **Wikimedia Commons CC0(퍼블릭 도메인)** — 출처·작가·URL은 `CREDITS.md`, 앱의 "오픈소스 라이선스"(`assets/samples/SOURCES.txt`).
- 내장 필름 9종 × 장면 4개 = 36장을 **앱의 현상 파이프라인 그대로** 미리 렌더(`tool/render_samples.sh` → `tool/render_samples.dart` + ffmpeg libwebp, 270×360 WebP 품질 80). 테스트가 원본 사진에서 다시 렌더해 에셋과 비교합니다(WebP 손실분만 차이, 9종 중 자기 필름과 가장 가까움).
- 내 필터(커스텀)는 같은 장면의 원본 WebP를 디코드해 **그 자리에서 현상**합니다.
- 편집기의 기본 미리보기도 합성 그림 대신 거리 샘플 사진(675×900)을 씁니다.
- 추가 용량: 샘플 에셋 41개 합계 **약 1.24MB** (APK 증가분 거의 그대로).

### 셔터음 줄이기

- 대표님 피드백: 셔터음이 기본 카메라보다 크다 → 시스템 강제 음량인 `MediaActionSound` 대신 **앱에 넣은 부드러운 기계식 셔터음**(`assets/sounds/shutter.wav`, 160ms)으로 교체.
- 음원은 **직접 합성**(`tool/synth_shutter.py`)이라 라이선스 문제 없음 (`CREDITS.md`). 열림·닫힘 두 번의 작은 딸깍 + 낮은 '툭'.
- 크기: 피크 −14 dBFS. AOSP 기본 `camera_click.ogg`와 50ms 창 RMS로 비교하면 **약 8 dB 작음(체감 약 55%)**.
- 재생: 안드로이드 `SoundPool`(저지연, 미리 로드) · 시스템 효과음 스트림(`USAGE_ASSISTANCE_SONIFICATION`) — 강제 음량이 아니라 기기 시스템 음량·무음 모드를 따릅니다. iOS는 `AVAudioPlayer`(ambient, 미빌드).
- 여전히 끄기 옵션은 없음(v0.5.0: 시스템 효과음 스트림이라 무음·진동 모드를 따른다고 설정 문구를 바로잡음). **실기기에서 아직 들어보지 못했습니다** — 기종마다 시스템 음량이 달라 실제 체감은 폰에서 확인 필요.

## v0.3.0 — "기계식 바디" UI

무광 검정 바디 + 따뜻한 흰색 각인 + 주황 신호색 하나. 그라데이션·글로우·그림자·둥근 카드 없음, 모서리 0/2dp, 모션 120ms 이하.

| 촬영 (35mm · 크롬) | 필름 선택 | 편집기 | 75mm 크롭 |
|---|---|---|---|
| ![](screenshots/main_35mm_chrome_s26ultra.png) | ![](screenshots/film_select_sheet.png) | ![](screenshots/editor_positive.png) | ![](screenshots/main_75mm_hardmono_flip8_crop.png) |

- **촬영 화면**: 상단 바(플래시 `OFF/AUTO/ON`·격자·`PRIME LENS` 각인·편집·설정) → 3:4 뷰파인더 → **LCD 정보 스트립**(`35 mm  광각 ×1.5  크롭 ×1.47 … No. 07`) → **화각 링** → **필름 플레이트** → 셔터 데크. 남는 세로 공간은 위 1 : 아래 2 로 나눠 셔터가 엄지 쪽으로 내려갑니다.
- **화각 링**: 숫자 아래 별칭(`STREET·SNAP·STORY·EYE·PORTRAIT`, v0.4.0). 렌즈 경통 눈금처럼 손가락을 1:1로 따라오고, 값 칸을 지날 때마다 딸깍(`selectionClick`), 손을 떼면 100ms easeOut 스냅. 한 번에 최대 2칸, 숫자 탭으로도 이동. 최대 광각에 걸리면 별칭 왼쪽에 주황 점. **전면 카메라에서는 38%로 흐려지고 조작 불가.** 핀치 줌 없음.
- **필름 플레이트**: 탭 → 밀착 인화지 시트, 길게 → 편집기, `‹ ›`와 **뷰파인더 좌우 스와이프**로 필름 순환. 내 필터에는 `내` 태그.
- **필름 선택 시트**: 화면의 66.5%, 4열 3:4 밀착 썸네일 + 프레임 번호 `01…`, 선택 칸 주황 2dp 테두리, 점선 `+ 새 필터` 칸. 썸네일은 v0.4.0부터 **CC0 실제 사진 샘플(거리·풍경·음식·사람)을 필름별로 미리 현상한 것**이고, `내 사진`을 고르면 최근 사진을 줄여 필름별로 현상해 캐시합니다.
- **셔터**: 링 74 / 원판 62 / 가공선 48. 누르면 58dp로 눌리며 `lightImpact`, 떼는 순간 `heavyImpact` + **셔터음(끄기 옵션 없음, 시스템 음량·무음 모드를 따름, v0.4.0부터 부드러운 자체 음원)** + 60ms 블랙아웃. 실패하면 진동 + `저장 실패`. 오늘 찍은 장수 카운터 `No. 07`(자정 초기화, 100장부터 `99+`).
- **볼륨 키 셔터**: 볼륨 업/다운 = 셔터 (설정에서 끔). 이벤트가 안 오는 기기에서는 그냥 볼륨이 바뀌는 것으로 끝납니다(오류 없음).
- **뷰파인더 오버레이**: 프레임 라인 코너, 3분할 격자 + 중앙 십자, 주황 초점 표시 + `AE·AF`, 크롭 시 바깥 55% 가림 + 주황 프레임 + `저장 영역 ×1.47`.
- **편집기**: `기본·톤·질감·흑백·컬러` 5개 탭, Material 슬라이더 대신 **눈금자 슬라이더**(가로 드래그만, 탭 점프 없음, 0.1칸마다 딸깍, 0을 지날 때 더 강하게, 더블탭 = 시작점 값). 시작점 드롭다운, 상단 `초기화`(확인), 저장 시 상단 정보 띠, 저장 안 한 변경이 있으면 나가기 확인.
- **갤러리**: 상단 `07 / 30`, 하단 데이터 각인 `35mm  크롬  2026.11.22  14:03` + 공유, 탭으로 띠 숨김, 두 손가락 확대.
- **설정**: 섹션 머리 + 사각 토글 + 아래에서 올라오는 선택 시트. 새 항목: 프레임 라인 코너, 볼륨 키로 촬영, 햅틱, 셔터음(v0.5.0부터 "시스템 설정" 표시), 오픈소스 라이선스(서체 OFL).
- **촬영 정보 기록**: 저장 JPEG의 EXIF에 `FocalLengthIn35mmFilm`, `ImageDescription`·`UserComment`(`Prime Lens Camera 75mm (target 75mm) lens=tele x1.47 crop=1.00 film=hardmono`), `Software=Prime Lens Camera`을 쓰고(원본 EXIF는 유지, 방향·크기·썸네일만 결과에 맞게 수정), 앱 안에도 사진별 JSON 색인(화각·렌즈·필름·시각)을 둡니다.
- **서체**: IBM Plex Sans KR / IBM Plex Mono (SIL OFL 1.1), 원본 파일 그대로(서브셋·수정 없음) Regular + SemiBold 2개 굵기만 넣었습니다(Medium 자리는 Regular). Mono에 없는 한글은 Sans KR로 대체. 라이선스 원문은 `assets/fonts/OFL-*.txt`, 앱의 "오픈소스 라이선스"에 표시.
- **아이콘**: Material 아이콘 대신 목업의 24 그리드 각진 선(1.5dp, square cap) 경로를 `CustomPainter`로 그립니다 (`lib/ui/theme/fc_icons.dart`).

## 주요 기능

### 1. 화각 선택
- 셔터 위의 화각 링(24 / 28 / 35 / 50 / 75)으로 35mm 환산 화각을 고릅니다.
- 계산식은 `줌 배율 = 목표 화각 ÷ 렌즈 환산 화각`입니다. 렌즈 환산 화각은 **기기별 보정**으로 정합니다 (아래 "기기별 화각 보정").
- 각 화각마다 **그 화각 이하에서 가장 긴 렌즈**를 고르고, 나머지는 줌(디지털 배율)으로 맞춥니다. 정보 스트립에 실제로 나오는 mm, 쓰이는 렌즈, 디지털 배율이 표시됩니다 (예: `75 mm  망원 ×1.1`, `24→26 mm  광각 광학  최대 광각`).
- 안드로이드(CameraX)는 여러 렌즈를 하나의 논리 카메라로 묶어서, 줌 배율에 따라 초광각·망원 렌즈로 자동 전환합니다. 그래서
  - **24/28mm**: 폰의 최소 줌이 1배 미만(초광각 지원)이면 실제로 넓어집니다. 지원하지 않으면 기본 화각까지만 넓어지고, 정보 스트립에 `24→26`과 `최대 광각`이 표시됩니다.
  - **35/50/75mm**: 줌으로 맞춥니다. 최대 줌을 넘으면 그 배율까지만 줌하고, **저장할 때 중앙을 잘라서** 목표 화각을 맞춥니다. 이때 프리뷰에 주황 프레임과 `저장 영역 ×1.47`로 실제 저장 영역이 표시됩니다.
- 플러그인이 렌즈 종류(초광각/망원)를 알려주는 기기(주로 iOS)에서는 물리 렌즈 전환 로직도 들어 있습니다 (`FocalMapper.chooseLens`).

### 2. 필름 느낌 필터 (기본 9종)
상표명은 쓰지 않은 자체 근사치입니다.

| 이름 | 느낌 |
|---|---|
| 스탠다드 | 보정 없음 |
| 크롬 | 차분한 채도, 단단한 섀도의 다큐 톤 |
| 비비드 | 진한 채도와 깊은 대비의 풍경용 |
| 네거 | 청록 섀도와 따뜻한 하이라이트의 네거티브 필름 톤 |
| 시네 | 낮은 대비·낮은 채도의 영화 톤 |
| 모노 | 고운 입자의 섬세한 흑백 (옐로 필터) |
| 포지티브 | 선명하고 따뜻한 슬라이드 필름 느낌 + 약한 비네팅 |
| 네거티브 | 부드러운 대비와 물빠진 컬러 |
| 하드 모노 | 강한 대비·거친 입자·비네팅의 스트리트 흑백 (레드 필터) |

### 3. 커스텀 필터 편집기
- 필름 플레이트(또는 필름 선택 시트의 썸네일)를 **길게 누르거나** 상단 `tune` 아이콘을 누르면 편집기가 열립니다.
- 조절 항목: 노출, 대비, 채도, 색온도, 틴트, 하이라이트, 섀도, 페이드, 클래리티, 그레인(양·입자 크기), 비네팅, 흑백(컬러 필터 4종), 컬러 그레이딩(섀도/하이라이트 색상·양)
- 미리보기는 **실제 저장할 때와 같은 현상 파이프라인**으로 그립니다 (최근 사진, 갤러리에서 고른 사진, 또는 내장 샘플 이미지). 미리보기를 길게 누르고 있으면 원본과 비교할 수 있습니다.
- 저장한 필터는 `shared_preferences`에 JSON으로 저장되어 앱을 다시 켜도 남습니다. 기본 필터를 고치면 "내 ○○"라는 새 필터로 저장됩니다.

### 4. 촬영과 저장
- 라이브 프리뷰: 색 행렬(`ColorFilter.matrix`) + 그레인·비네팅 오버레이로 근사합니다.
- 촬영 후: 원본 해상도 JPEG를 **별도 아이솔레이트**에서 현상합니다 (방향 보정 → 화각 크롭 → 리사이즈 → 색 행렬 → 톤 커브 → 클래리티 → 그레인 → 비네팅).
- 결과는 앱 폴더와 **갤러리의 'Prime Lens' 앨범**에 저장되고, 왼쪽 아래 썸네일로 최근 사진(최대 30장)을 볼 수 있습니다.
- 기타: 탭 초점/노출, 플래시(끔/자동/켬), 3분할 그리드, 전·후면 전환, 저장 해상도(원본/4096/2048), JPEG 품질.

## 기기별 화각 보정 (v0.2.0)

### 우선순위
1. **수동 강제**: 설정에서 "수동 보정 사용"을 켜면 슬라이더 값(20–30mm)을 1배 화각으로 씁니다.
2. **기기 표**: `assets/device_profiles.json`에 있는 20개 기종이면 표 값을 씁니다.
3. **자동 감지**: 표에 없으면 네이티브에서 렌즈 정보를 읽어 계산합니다.
4. **수동 기본값**: 둘 다 안 되면 설정의 기본값(26mm)을 씁니다.

설정 화면의 "기기 렌즈 정보"에서 감지된 기종, 보정 출처, 렌즈별 환산값, 화각별로 쓰일 렌즈와 디지털 배율, 자동 감지 원본값(초점거리·센서 크기)을 볼 수 있습니다.

### 자동 감지 방식
- **안드로이드** (`android/app/src/main/kotlin/com/aac/primelens/MainActivity.kt`, 채널 `com.aac.primelens/device`)
  - `Build.MODEL` 모델 코드, Camera2 `LENS_INFO_AVAILABLE_FOCAL_LENGTHS`, `SENSOR_INFO_PHYSICAL_SIZE`, `SENSOR_INFO_PIXEL_ARRAY_SIZE`, `SENSOR_INFO_ACTIVE_ARRAY_SIZE`, `CONTROL_ZOOM_RATIO_RANGE`를 읽습니다.
  - 논리 멀티카메라(`LOGICAL_MULTI_CAMERA`)면 `physicalCameraIds`의 물리 카메라도 각각 읽습니다 (제조사가 공개한 경우만).
  - 환산식: `환산 = 초점거리 × 43.27 ÷ 유효 센서 대각선`, 여기서 유효 센서 = 물리 크기 × (active array ÷ pixel array). 광각 대비 0.8배 미만은 초광각, 1.5배 초과는 망원으로 분류합니다.
- **iOS** (`ios/Runner/AppDelegate.swift`, 같은 채널)
  - `utsname`으로 기기 식별자(`iPhone19,2` 등), `AVCaptureDevice.DiscoverySession`으로 초광각·광각·망원을 찾고 4:3 포맷의 `videoFieldOfView`(가로 화각)를 넘깁니다. 환산식: `36 ÷ (2·tan(가로화각/2))`.
  - ⚠️ **iOS 코드는 이 리눅스 박스에서 빌드·검증하지 못했습니다** (Xcode 필요). Dart 계산 부분만 테스트했습니다.
- 계산은 모두 Dart(`lib/core/calibration.dart`)에서 하므로 단위 테스트로 검증합니다.

### 카메라 전환
- 안드로이드: 첫 후면 카메라(보통 논리 카메라)를 열고 줌 배율만 바꿉니다. 렌즈 전환은 OS가 줌 배율에 따라 자동으로 합니다. 표시되는 "사용 렌즈"는 기종 표 기준 예상치입니다. 기본 카메라로 목표만큼 넓게 못 가면, 따로 열 수 있는 후면 카메라 중 맞는 것으로 전환합니다.
- iOS: 플러그인이 렌즈별 카메라를 따로 주므로, 목표 이하에서 가장 긴 렌즈의 카메라를 열고 줌을 맞춥니다 (예: iPhone 17에서 24mm → 초광각 13mm 카메라를 1.85배).

### 기기 표 (2026-11-22 기준, 35mm 환산 mm)
`*`는 접두어 일치(예: `SM-S948*` = SM-S948N/B/U/U1/0…). 화각(FOV)만 공개된 렌즈는 `43.27 ÷ (2·tan(FOV/2))`로 환산했습니다. "크롭 단계"는 실제 렌즈가 아니라 제조사가 광학 품질이라고 부르는 센서 크롭입니다.

| 기종 | OS | 모델 코드 / 식별자 | 초광각 | 광각(1x) | 망원 | 크롭 단계 | 배율 버튼 | 출처 |
|---|---|---|---|---|---|---|---|---|
| Galaxy S26 Ultra | Android | `SM-S948*` | 13 | 23.6 | 67 / 111 | 47, 222 | 0.6x · 1x · 2x · 3x · 5x · 10x | [1](https://www.samsungphotographyacademy.com/blog/focal-length-explained) [2](https://phototrend.fr/en/2026/07/samsung-galaxy-s26-ultra-review/) [3](https://biggo.sg/gp/sg_Samsung_Galaxy_S26_Ultra) |
| Galaxy S26+ | Android | `SM-S947*, SCG38, SC-52G` | 13 | 24 | 67 | 47 | 0.6x · 1x · 2x · 3x | [1](https://www.samsungphotographyacademy.com/blog/samsung-galaxy-s26-camera) [2](https://khwang9883.github.io/MobileModels/brands/samsung_global_en.html) |
| Galaxy S26 | Android | `SM-S942*, SCG36, SC-51G` | 13 | 24 | 67 | 47 | 0.6x · 1x · 2x · 3x | [1](https://www.samsungphotographyacademy.com/blog/samsung-galaxy-s26-camera) [2](https://khwang9883.github.io/MobileModels/brands/samsung_global_en.html) |
| Galaxy Z Fold8 Ultra | Android | `SM-F976*` | 12.5 | 23.6 | 67 | 47 | 0.6x · 1x · 2x · 3x | [1](https://www.devicespecifications.com/en/comparison/0ba92796d3) [2](https://www.samsung.com/us/support/answer/ANS10013171/) |
| Galaxy Z Fold8 | Android | `SM-F971*` | 12.5 | 23 | - | 46 | 0.6x · 1x · 2x | [1](https://www.devicespecifications.com/en/comparison/0ba92796d3) [2](https://www.samsung.com/us/support/answer/ANS10013171/) |
| Galaxy Z Flip8 | Android | `SM-F776*` | 12 | 23 | - | 46 | 0.5x · 1x · 2x | [1](https://www.devicespecifications.com/en/comparison/0ba92796d3) [2](https://romsignal.com/en/samsung/device/SM-F776) |
| Pixel 11 Pro XL | Android | `Pixel 11 Pro XL` | 12 | 25 | 106 | 50, 212 | 0.5x · 1x · 2x · 5x · 10x | [1](https://store.google.com/product/pixel_11_pro_specs?hl=en-US) [2](https://deviceguides.vodafone.co.uk/google/pixel-11-pro-android-17/specifications) |
| Pixel 11 Pro | Android | `Pixel 11 Pro` | 12 | 25 | 106 | 50, 212 | 0.5x · 1x · 2x · 5x · 10x | [1](https://store.google.com/product/pixel_11_pro_specs?hl=en-US) [2](https://deviceguides.vodafone.co.uk/google/pixel-11-pro-android-17/specifications) |
| Pixel 11 | Android | `Pixel 11` | 12.5 | 23.6 | 106 | 47, 212 | 0.6x · 1x · 2x · 5x · 10x | [1](https://cdn.uc.assets.prezly.com/906cba31-08d2-40ba-8641-39622c200cfc/-/inline/no/Pixel%2011%2C%20Pixel%2011%20Pro%2C%20Pixel%2011%20Pro%20XL%20Spec%20Sheet%20%5BU.S.%5D.pdf) |
| Xiaomi 17 Ultra | Android | `25128PNA1G, 2512BPNDAG` | 14 | 23 | 75–100 | 46 | 0.6x · 1x · 2x · 3.3x · 4.3x | [1](https://www.mi.com/global/product/xiaomi-17-ultra/) [2](https://hot.tech/phones/xiaomi-17-ultra) |
| iPhone 18 Pro | iOS | `iPhone19,2` | 13 | 24 | 100 | 48, 200 | 0.5x · 1x · 2x · 4x · 8x | [1](https://support.apple.com/en-us/148590) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone 18 Pro Max | iOS | `iPhone19,3, iPhone19,7` | 13 | 24 | 100 | 48, 200 | 0.5x · 1x · 2x · 4x · 8x | [1](https://support.apple.com/en-us/148591) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone Duo | iOS | `iPhone19,4` | 13 | 26 | - | 52 | 0.5x · 1x · 2x | [1](https://support.apple.com/en-gb/148588) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone 17 Pro | iOS | `iPhone18,1` | 13 | 24 | 100 | 48, 200 | 0.5x · 1x · 2x · 4x · 8x | [1](https://www.devicespecifications.com/en/comparison/a17f279a6d) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone 17 Pro Max | iOS | `iPhone18,2` | 13 | 24 | 100 | 48, 200 | 0.5x · 1x · 2x · 4x · 8x | [1](https://www.vaultforyou.app/blog/iphone-telephoto) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone Air | iOS | `iPhone18,4` | - | 26 | - | 52 | 1x · 2x | [1](https://support.apple.com/en-us/108044) [2](https://everymac.com/systems/apple/iphone/all-current-iphone-models.html) |
| iPhone 17 | iOS | `iPhone18,3` | 13 | 26 | - | 52 | 0.5x · 1x · 2x | [1](https://www.apple.com/iphone-17/specs/) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone 17e | iOS | `iPhone18,5` | - | 26 | - | 52 | 1x · 2x | [1](https://www.macworld.com/article/670458/iphone-buying-guide.html) [2](https://everymac.com/devices/by-identifier/all-iphone-model-identifiers.html) |
| iPhone 16 Pro | iOS | `iPhone17,1` | 13 | 24 | 120 | 48 | 0.5x · 1x · 2x · 5x | [1](https://support.apple.com/en-us/121031) [2](https://github.com/pluwen/apple-device-model-list/blob/main/README.md) |
| iPhone 16 | iOS | `iPhone17,3` | 13 | 26 | - | 52 | 0.5x · 1x · 2x | [1](https://www.macworld.com/article/670458/iphone-buying-guide.html) [2](https://github.com/pluwen/apple-device-model-list/blob/main/README.md) |

참고 사항
- 갤럭시는 EXIF에 "배율×23mm"를 기록해서 3x=69mm, 5x=115mm로 보이지만, 실제 화각 기준으로는 67mm, 111mm입니다 (표는 실제 화각 기준).
- Xiaomi 17 Ultra 망원은 75–100mm 연속 광학 줌이라 범위로 넣었습니다. 모델 코드는 글로벌판 기준이고, 중국판 코드는 확인하지 못했습니다.
- 픽셀은 `Build.MODEL`이 "Pixel 11 Pro"처럼 이름 그대로라고 보고 정확 일치로 넣었습니다 (실기기 확인 필요).
- iPhone 16, 16 Pro는 현재 판매 중이거나 사용자가 많아서 넣었습니다. 16e, Galaxy S25 등은 표에 없고 자동 감지로 처리됩니다.

## 구조

```
lib/
  main.dart                    앱 시작, 테마, 서체 라이선스 등록
  core/
    film_params.dart           필터 파라미터 모델 (JSON 직렬화)
    color_matrix.dart          4x5 색 행렬 합성 (프리뷰·현상 공통)
    image_pipeline.dart        전체 해상도 현상 파이프라인 (순수 Dart, 아이솔레이트용)
    focal.dart                 화각 → 줌/크롭 계산, 카메라·렌즈 선택, 배지 문구
    calibration.dart           기기 표 매칭, 35mm 환산 계산, 자동 감지, 보정 우선순위
    presets.dart               기본 필터 9종
  data/app_state.dart          프리셋·설정·최근 사진·보정 상태 + 저장
  data/device_service.dart     네이티브 채널(기기 모델·카메라 특성) + 기기 표 로딩
assets/device_profiles.json    20개 기종 렌즈 표 (출처 포함)
android/.../MainActivity.kt    Camera2 렌즈 특성 읽기 (Kotlin)
ios/Runner/AppDelegate.swift   AVFoundation 렌즈 화각 읽기 (Swift, 미빌드)
  ui/
    theme/fc_tokens.dart       색·글자·모션 토큰, FcHaptics, 120ms 슬라이드 전환, ThemeData
    theme/fc_icons.dart        각진 선 아이콘 (CustomPainter + 작은 SVG path 파서)
    camera_screen.dart         촬영 메인 (레이아웃·셔터 시퀀스·볼륨 키·스와이프·EXIF 메타)
    film_sheet.dart            필름 선택 밀착 시트
    thumbs.dart                사진 → RGBA 로드, 필름별 썸네일 캐시
    editor_screen.dart         필터 편집기 (5탭)
    settings_screen.dart       설정
    gallery_screen.dart        최근 사진 보기 (데이터 각인 줄, 공유)
    widgets/focal_ring.dart    화각 링
    widgets/info_strip.dart    LCD 정보 스트립 + 장수 카운터
    widgets/film_plate.dart    필름 플레이트
    widgets/shutter_button.dart 기계식 셔터 버튼
    widgets/ruler_slider.dart  눈금자 슬라이더 (편집기·설정)
    widgets/fc_controls.dart   눌림 버튼, 사각 토글, 정보 띠, 확인 다이얼로그, `내` 태그
    widgets/film_overlay.dart  라이브 필터, 그레인/비네팅, 프레임 라인·크롭·초점 표시
assets/fonts/                  IBM Plex Sans KR·Mono (Regular, SemiBold) + OFL 원문
design/                        디자인팀 스펙·목업·서체 원본
test/                          단위 테스트 + 위젯 테스트(화각 링 스냅, 필름 시트, 눈금자 슬라이더, 정보 스트립), EXIF·장수 카운터 (80개)
```

## 빌드

```bash
. /etc/profile.d/android.sh
cd /workspace/apps/focal_cam
flutter test
flutter analyze
flutter build apk --release                  # 범용 APK (모든 CPU)
flutter build apk --release --split-per-abi  # CPU별 APK (용량 작음)
flutter test screenshot_test/                # 화면 스크린샷 → screenshots/
dart run tool/contact_sheet.dart             # 필터 비교표 → screenshots/filters_contact_sheet.png
python3 tool/synth_shutter.py                # 셔터음 다시 합성 → assets/sounds/shutter.wav
python3 tool/build_store_graphics.py         # Play 아이콘·피처·스크린샷 → store/graphics/
```

완성본은 `dist/`에 있습니다.
- `dist/primelens-0.5.0-arm64.apk` (약 24.9MB): v0.5.0, 요즘 안드로이드 폰은 대부분 이것. **업로드 키 서명**(Play에서 받은 앱과 서명이 달라 덮어 설치 안 됨). 'Pro 강제 열기'는 없음 — 결제 시험은 Play 내부 테스트 트랙에서
- `dist/primelens-0.4.0-arm64.apk`, `dist/primelens-0.4.0-universal.apk`: 이전 버전
- 패키지 id가 `com.aac.primelens`로 바뀌어 예전 포칼캠 위에 덮어 설치되지 않고 **새 앱으로 따로 설치**됩니다. 예전 `focalcam-*.apk`는 정리했습니다.

(0.2.0보다 약 2MB 커진 건 번들 서체 때문입니다. Sans KR 2개 굵기 ≈ 5.6MB, 압축 후 약 2MB.)

릴리스 APK·AAB는 이 박스에서는 **업로드 키로 서명**됩니다(키·비밀번호는 저장소 밖 `/home/box/keys/primelens/`). 서명 설정을 못 찾으면(다른 컴퓨터 등) 경고와 함께 디버그 키로 서명합니다 — [`store/RELEASE.md`](store/RELEASE.md).

참고: 이 박스의 JDK17과 최신 Android Gradle Plugin의 lint가 충돌해서, `android/build.gradle.kts`에서 릴리스 lint(`lintVital*`)를 꺼 두었습니다.

### 스크린샷
이 박스는 KVM(가상화)이 고장나 있어 에뮬레이터가 부팅되지 않습니다. 그래서 `screenshot_test/`에서 실제 위젯 트리를 그대로 렌더링해 PNG로 저장합니다(360×800dp @3x = 1080×2400, 목업과 같은 크기·같은 CC0 사진). 카메라 화면은 실제 카메라 대신 사진을 프리뷰로 넣습니다(`CameraScreen(demoPreview: ...)`). 필름 썸네일과 편집기 미리보기는 실제 현상 파이프라인 결과입니다. Play 스토어용(1080×2160, 종횡비 2:1)은 `python3 tool/build_store_graphics.py`가 `store/graphics/screenshots/`로 맞춥니다.

- `screenshots/main_35mm_chrome_s26ultra.png` — 목업 01 대응 (초점 표시 포함)
- `screenshots/film_select_sheet.png` — 목업 02 대응 (v0.4.0: 거리 샘플 사진)
- `screenshots/editor_positive.png` — 목업 03 대응 (v0.4.0: 번들 거리 샘플)
- `screenshots/main_75mm_hardmono_flip8_crop.png` — 목업 04 대응 (최대 줌 2배 기기 → 크롭)
- `screenshots/main_75mm_hardmono_s26ultra.png`, `main_24mm_positive_unknown_limited.png` (최대 광각 점 `•STREET`), `settings.png`, `filters_contact_sheet.png`
- v0.4.0 추가: `film_select_sheet_food.png`, `film_select_sheet_mine.png` (내 사진), `film_select_sheet_landscape_en.png`·`main_50mm_vivid_s26ultra_en.png` (영어)
- v0.5.0 추가(무료/Pro): `main_35mm_free_locked.png`, `pro_sheet_lens50_ko.png`, `pro_sheet_film_en.png`, `film_select_sheet_free.png`, `settings_pro_section.png`. 기존 화면은 Pro 상태로 렌더링

## 한계 (MVP)

- **라이브 프리뷰는 근사치**입니다. 하이라이트/섀도/클래리티는 프리뷰에서 대비·밝기로 대충 흉내만 내고, 정확한 결과는 편집기 미리보기와 저장본에서 보입니다.
- **24/28mm**는 폰이 초광각 줌을 지원해야만 됩니다. 디지털로 더 넓게 만들 수는 없습니다.
- 75mm처럼 최대 줌을 넘는 화각은 크롭이라 화질이 떨어집니다.
- 기기 표의 값은 공개 스펙 기준이라 실제 화각과 1~2mm 다를 수 있습니다. 안드로이드는 OS가 렌즈 전환 시점을 정하므로, 표시된 "사용 렌즈"와 실제 렌즈가 다를 수 있습니다 (예: 망원 전환이 3.0배가 아닌 2.8배에서 일어남).
- 자동 감지는 제조사가 Camera2에 물리 카메라를 공개하지 않으면 기본 카메라 하나만 보입니다.
- iOS 빌드는 아직 못 했습니다 (맥 + Xcode 필요).
- 원본 해상도 현상은 순수 Dart라 고해상도 폰에서 한 장에 수 초 걸릴 수 있습니다 (촬영은 계속 가능, 정보 스트립에 '현상 중' 깜빡임).
- 전면 카메라는 좌우 반전 처리를 하지 않고, 화각 링도 쓰지 않습니다(렌즈 그대로).
- 볼륨 키 셔터는 Flutter 키 이벤트로 받습니다. 일부 기기에서 이벤트가 안 오면 네이티브 `dispatchKeyEvent` 처리가 필요합니다(실기기 확인 전).
- 편집기에서 드래그하는 동안의 미리보기는 실제 현상 파이프라인을 계속 돌리는 방식입니다(스펙은 드래그 중 `ColorFilter` 근사 → 손 뗀 뒤 실제 현상). 900px 기준이라 저사양 폰에서 살짝 늦게 따라올 수 있습니다.
- 가로 회전 시 아이콘·숫자 회전은 하지 않습니다(세로 고정).
- **실기기·에뮬레이터 테스트를 아직 못 했습니다.** 단위 테스트, 정적 분석, 화면 렌더링까지만 확인했고 실제 카메라 동작(권한, 줌, 촬영, 갤러리 저장)은 폰에서 확인이 필요합니다.

## 다음 단계 제안

1. 실제 폰에서 화각·줌 동작, 현상 속도 확인 (기종별 기본 환산 화각 표 만들기)
2. 프리뷰를 GPU 셰이더(FragmentProgram)로 바꿔 톤 커브·그레인까지 정확히 실시간 반영
3. 현상을 네이티브(RenderScript 대체 / GPU)로 옮겨 속도 개선
4. 원본(무보정) 동시 저장 옵션, 필름 시트 실시간 11분할 프리뷰(성능 확인 후)
5. 필터 공유(코드/QR), 3D LUT(.cube) 가져오기
6. 스플래시, Play Console 등록·인앱 상품 (`store/PLAY_CONSOLE_SETUP.md`), 한국 셔터음 실기기 dBA 측정

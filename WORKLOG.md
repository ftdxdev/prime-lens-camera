# WORKLOG — Prime Lens Camera

> **English summary.** Prime Lens Camera (formerly the working title "포칼캠 / FocalCam") is an Android-first Flutter camera app by AI App Company. It treats the phone like a body with a set of **prime lenses**: you pick a 35mm-equivalent focal length (24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait) instead of pinch-zooming. Per-device calibration makes the "mm" real on each phone. Nine trademark-safe film looks plus a custom filter editor run through the app's own develop pipeline. The design is a "mechanical body" UI. The UI is Korean/English, and the plan is a one-time purchase (no subscription). Built in five commits on 2026-11-22 (KST): MVP → device calibration → design-team UI → quieter shutter → rebrand, focal aliases and CC0 sample photos. On 13:16 KST the CEO merged PR #1, which adds a gallery-save Retry snackbar, a simpler 'Crop capture' readout that you tap for details, an 'Edit this film' button, brand artwork with launcher icons, and a native Android volume-key shutter. A CI APK workflow is pending on an unmerged branch. v0.5.0+6 (branch `feat/pro-and-launch-prep`, PR to `main`, not merged) adds the CEO-approved **free + one-time 'Pro' unlock** (`primelens_pro`; free = 35mm + 4 films, Pro = all lenses, films and the editor), a memory-safe develop pipeline with a 4096 px default, honest shutter-sound copy, an Android adaptive icon, iOS en/ko permission strings, release signing with an upload key kept outside the repo (created 14:56 KST after CEO approval), a Korea-only shutter that sounds even in silent mode (TTA standard), and store documents in `store/` including a Play Console setup guide. **Not yet tested on real hardware; iOS has never been built.**

작성: 2026-11-22 (KST) · 작성자: G (AI App Company) · 기준: `main` `1cef815`(PR #3 머지) + 브랜치 `chore/store-graphics`

---

## 1. 프로젝트 개요와 컨셉

- **한 줄 정의**: "폰을 단렌즈(prime lens) 몇 개를 갈아 끼우는 카메라처럼" 쓰는 안드로이드 카메라 앱. 줌을 밀지 않고 **화각(24·28·35·50·75mm)을 골라** 찍고, 필름 느낌 필터를 직접 만들어 씁니다.
- **단렌즈 브랜딩**: 앱 이름 *Prime Lens Camera* = "단렌즈 카메라". 핀치 줌이 없고, 화각 링의 각 값이 렌즈 한 개처럼 동작하며, 화각마다 별칭이 붙습니다.
  - 24 **Street** · 28 **Snap** · 35 **Story** · 50 **Eye** · 75 **Portrait**
  - 화면은 디자인팀의 "기계식 바디(Machined Body)" 컨셉입니다. 무광 검정 바디, 각인 글씨, 주황 신호색 하나를 씁니다.
- **차별점**: 기기별 화각 보정으로 폰마다 "실제 mm"를 맞춥니다. 시장조사에서 안드로이드에 이런 앱은 찾지 못했습니다.
- **수익 모델(계획)**: 무료 다운로드 + **1회 구매 Pro**. 출시가 ₩3,900, 자리 잡으면 ₩6,900~9,900. 광고·구독은 넣지 않습니다. 35mm와 필름 3종은 평생 무료로 두는 안입니다.
- **대상**: 갤럭시(S·Z) 사용자를 먼저 잡습니다. Play KR 소프트 런칭 후 iOS를 검토합니다.
- **기술**: Flutter 3.50 / Dart 3.14, `camera`(CameraX), 순수 Dart 현상 파이프라인(`image` 패키지). 안드로이드 Kotlin(Camera2 감지·SoundPool), iOS Swift(AVFoundation, 미빌드).
- **패키지 id**: `com.aac.primelens`. 저장소 폴더와 Dart 패키지 이름은 내부 이름 `focal_cam`으로 남아 있고, 화면이나 id에는 나오지 않습니다.

## 2. 버전·커밋 타임라인

모든 시각은 KST(UTC+9).

### `4e2a8dc` — MVP (2026-11-22 01:24)
- **무엇**
  - 화각 선택 24–75mm. `줌 배율 = 목표 화각 ÷ 렌즈 환산 화각`으로 계산하고, 최대 줌을 넘으면 저장할 때 중앙을 크롭합니다(주황 저장 영역 표시).
  - 필름 룩 9종: 스탠다드·크롬·비비드·네거·시네·모노·포지티브·네거티브·하드 모노.
  - 커스텀 프리셋 편집기, 현상 파이프라인(톤 커브·색 행렬·그레인·비네팅), 갤러리 저장, 단위 테스트.
- **왜**: 대표님 브리프 "화각 고르는 필름 카메라 앱". 상표명(특정 필름·카메라 브랜드 이름)은 **앱 UI와 패키지 이름에 쓰지 말 것**이 조건이었습니다.

### `f375be3` — v0.2.0 기기별 화각 보정 (01:38)
- **무엇**
  - 20개 기종 렌즈 표(갤럭시 S/Z·픽셀·아이폰 등), Camera2/AVFoundation 자동 감지(초점거리·센서 크기 → 환산 mm), 수동 보정.
  - 화각마다 "그 화각 이하에서 가장 긴 렌즈"를 고릅니다.
  - 실제 mm 배지와 설정의 렌즈 정보 화면.
- **왜**: 폰마다 기본 렌즈 환산 화각(23~28mm)이 달라, 같은 "35mm"라도 결과가 다릅니다. 대표님이 기기 20종 보정을 요청했습니다.

### `deb66fb` — v0.3.0 디자인팀 "기계식 바디" UI (02:14)
- **무엇**
  - `design/DESIGN_SPEC.md` 구현: 화각 링(1:1 드래그, 칸마다 햅틱, 최대 2칸), LCD 정보 스트립, 필름 플레이트, 밀착 인화지 필름 시트.
  - 기계식 셔터: 햅틱 + 셔터음 + 60ms 블랙아웃. 볼륨 키 셔터.
  - 5탭 편집기(눈금자 슬라이더), 갤러리·설정 개편.
  - EXIF 촬영 정보(35mm 환산 화각·설명·UserComment)와 JSON 색인, 오늘 장수 카운터.
  - IBM Plex 서체(OFL), 각진 선 아이콘.
- **왜 / 결정**: 디자인 스펙 11장 열린 질문 8개를 이번 브리프에서 정했습니다.
  - 셔터음 끄기 옵션 없음(항상 켬), 핀치 줌 없음.
  - 필름 썸네일은 최근 사진 정지 이미지 캐시(실시간 11분할은 성능 위험).
  - 전면 카메라에서는 화각 링 비활성, 장수는 "오늘 찍은 장수", 서체는 2개 굵기만(용량).

### `e3276c5` — v0.4.0 셔터음 줄이기 (10:17)
- **무엇**
  - 시스템 강제 음량인 `MediaActionSound` 대신 **직접 합성한** 부드러운 기계식 셔터음(`assets/sounds/shutter.wav`, 160ms, 피크 −14 dBFS)을 씁니다. AOSP 기본음보다 약 −8 dB(체감 약 55%) 작습니다.
  - 안드로이드는 `SoundPool` + 시스템 효과음 스트림, iOS는 `AVAudioPlayer`(ambient). `CREDITS.md`를 만들었습니다.
- **왜**: 대표님 피드백 "셔터촬영음이 기본 카메라보다 더 큰데 좀 줄여줘". 항상 켬은 유지합니다.

### `b953966` — v0.4.0+5 리브랜드·화각 별칭·실제 샘플 사진 (10:37)
- **무엇**
  - **이름 변경**: 포칼캠 → **Prime Lens Camera**.
    - id `com.aac.primelens`, 안드로이드 라벨과 iOS 표시 이름, 각인 `PRIME LENS`.
    - 앨범 `Prime Lens`, EXIF Software, 공유 문구, 파일 이름 접두사 `PL_`.
  - **한국어/영어 현지화**: arb 195문구. 기기 언어가 ko면 한국어, 아니면 영어.
  - **화각 별칭**: 링 숫자 아래와 정보 스트립에 표시.
  - **필름 시트 실제 사진 샘플**
    - Wikimedia Commons **CC0** 사진 4장(거리·풍경·음식·사람). 내장 필름 9종 × 4장면을 앱 파이프라인으로 미리 렌더했습니다(270×360 WebP, 합계 약 1.24MB).
    - 칩이나 스와이프로 장면을 바꾸고, `내 사진`으로 전환할 수 있습니다.
    - 커스텀 필터는 샘플 원본에서 실시간으로 현상합니다.
  - 테스트 97개.
- **왜**
  - 대표님이 리브랜드 제안을 승인하면서 "필름 고를 때 실제 sample 이미지를 넣어줘"라고 했습니다.
  - 글로벌 출시를 대비해 영어도 지원합니다.
  - 예전 포칼캠 패키지와는 **다른 앱으로 설치**됩니다(id 변경).

### `38420fd` — 저장소 준비 (10:51)
- `WORKLOG.md`·`CHANGELOG.md`를 추가하고, README 상단에 링크를 걸고, `.gitignore`를 보강했습니다(서명 키·env·빌드 산출물). 기본 브랜치를 `main`으로 바꿨습니다.
- 비공개 GitHub 저장소 `ftdxdev/prime-lens-camera`에 올렸습니다.

### `77af447` — PR #1 `ux/capture-and-film-controls` 머지 (13:16, 대표님 머지)
pubspec 버전은 그대로 `0.4.0+5`입니다. 변경 내역은 CHANGELOG의 *Unreleased*에 적었습니다.
- **`6fcb301` 촬영·필름 조작 UX (11:52)**
  - 갤러리 저장이 실패하면 **다시 시도(Retry) 버튼이 있는 스낵바**를 띄웁니다. 이전에는 정보 띠 안내만 있어서 사용자가 다시 저장할 방법이 없었습니다.
  - 정보 스트립은 크롭 저장일 때 기본으로 **`크롭 촬영` / `Crop capture`** 한 줄만 보여 줍니다. **탭하면** 렌즈·배율·크롭 배율 상세와 번갈아 바뀝니다. 계기 줄을 덜 복잡하게 하면서 상세 정보는 남겼습니다.
  - 필름 시트 상단의 아이콘(tune)을 **`이 필름 편집` / `Edit this film`** 텍스트 버튼으로 바꿨습니다. 아이콘만으로는 편집 진입점이 잘 보이지 않았기 때문입니다.
  - 새 ko/en 문구 `cropMode`, `editThisFilm`을 추가했습니다(`tool/gen_arb.py`에도 반영).
- **`f4ca928` 브랜드 아트워크 (11:55)**
  - `design/brand/`에 로고(`logo.png`), 앱 아이콘 원본(`app-icon.png`), 스토어 피처 그래픽(`feature.png`)을 추가했습니다.
  - 안드로이드 런처 아이콘을 전 해상도(mdpi~xxxhdpi)에서 Flutter 기본 아이콘 → Prime Lens 아이콘으로 교체했습니다.
- **`4df763c` 안드로이드 볼륨 키 셔터 네이티브 처리 (12:59)**
  - `MainActivity.dispatchKeyEvent`에서 볼륨 업/다운을 받아 MethodChannel `com.aac.primelens/volume`으로 Dart에 넘깁니다.
  - 셔터로 쓰는 조건은 세 가지입니다: **카메라 화면이 현재 route이고, 앱이 포그라운드이고, 설정이 켜져 있을 때**. 길게 눌러 생기는 반복 입력은 무시하고, 그 밖의 경우에는 시스템 볼륨 조절이 그대로 동작합니다.
  - 이유: 일부 기기에서 Flutter 키 이벤트가 오지 않을 수 있습니다(v0.3.0 한계로 적어 둔 항목). iOS는 기존 `HardwareKeyboard` 방식을 유지합니다.
- 머지 후 확인: `flutter analyze` 문제 없음, 테스트 97개 통과.

### 대기 중 (머지 안 함) — `origin/build/prime-lens-apk`
- `.github/workflows/build-android-apk.yml`: GitHub Actions에서 범용(universal) APK를 빌드하는 CI입니다. **아직 리뷰·머지 전**이라 `main`에는 없습니다.

### `fd690d9` — PR #2 `feat/pro-and-launch-prep` 머지: v0.5.0+6 무료 + 1회 구매 Pro, 출시 준비 (14:16~, 15:19 대표님 머지)
배경: 출시 준비도 점검(전체 약 35%, 스토어 제출 쪽 20%) 후 대표님이 **"무료 + 1회 구매 Pro"** 로 결정. 폰 없이 할 수 있는 일부터 진행.
- **`a037822` Pro 권한 서비스** — `in_app_purchase`(Android Play Billing / iOS StoreKit).
  - 상품 id **`primelens_pro`** (비소모성, `lib/core/pro.dart`의 `kProProductId`). 구매 → `completePurchase`(안드로이드에선 이것이 acknowledge, 3일 안에 안 하면 자동 환불) → 기기에 저장.
  - 시작할 때 다시 확인: 안드로이드는 `queryPastPurchases`가 정상 응답이면 그 목록이 기준(환불되면 잠김), iOS는 `restorePurchases`. 오프라인·스토어 오류면 저장값 유지.
  - 스토어가 없으면 `unavailable` 상태로만 표시하고 앱은 무료로 정상 동작. 서버 영수증 검증은 없음(클라이언트 전용, 필요하면 출시 후).
  - 디버그 빌드 전용 '[디버그] Pro 강제 열기'(`kDebugMode`일 때만, 릴리스에선 저장값이 있어도 무시).
- **`0c77234` 셔터음 문구 정정 + 문자열** — 안드로이드는 `USAGE_ASSISTANCE_SONIFICATION`, iOS는 `.ambient` 세션이라 **둘 다 시스템 음량·무음/진동 모드를 따릅니다.** 그런데 설정에는 '끌 수 없어요'라고 써 있었음 → "시스템 음량과 무음·진동 모드를 따라요"/값 '시스템 설정'으로 바꿈. 동작은 그대로. 테스트가 문구와 네이티브 구현을 함께 확인.
- **`c60ace4` 잠금 UI + Pro 시트**
  - 화각 링: 잠긴 화각은 흐리게 + 작은 자물쇠. 그 칸에 멈추면 렌즈는 그대로 두고 Pro 시트를 엶.
  - 필름 시트: Pro 필름도 실제 샘플 썸네일은 그대로 보여 주고 오른쪽 위에 자물쇠만. 좌우 스와이프·화살표 순환은 쓸 수 있는 필름만.
  - 편집기 진입점(상단 tune, 필름 플레이트 길게, '이 필름 편집', 새 필터) → Pro 시트.
  - Pro 시트: 밀착 인화지 문법(반경 0, 헤어라인, Mono 표), 왜 열렸는지 한 줄(신호색), 스토어가 준 현지 가격, 테두리만 있는 구매 버튼, 구매 복원, '나중에'. **사용자가 누를 때만** 열리고 자동 팝업·카운트다운·할인 연출·반복 알림 없음.
  - 설정 > Pro: 상태, Pro 보기, 구매 복원(+ 디버그 강제 열기).
- **`d81b255` 성능 안전장치**
  - 저장 기본값 **긴 변 4096px**(약 12.6MP). '원본'·2048은 누구나(무료 포함) 설정에서 고를 수 있음 — 성능·안전 옵션이라 Pro로 팔지 않음.
  - JPEG을 DCT 단계에서 1/2·1/4·1/8로 **축소 디코드**(저장 크기를 해치지 않는 만큼만, 50MP→4096은 1/2). 원본 저장이어도 **디코드 예산 52MP**를 넘지 않게(200MP 센서는 1/2).
  - 방향 보정(회전 복사)을 크롭·리사이즈 **뒤**로 옮겨 큰 사본을 없앰. 연사해도 현상은 **한 번에 하나씩**(`SerialQueue`), 원본 바이트는 `TransferableTypedData`로 복사 없이 아이솔레이트에 넘김.
- **`700bd37` 아이콘·iOS 문구** — 안드로이드 적응형 아이콘(`mipmap-anydpi-v26`, 전경·배경 #141413·모노크롬, `tool/make_adaptive_icon.py`), iOS `en.lproj`·`ko.lproj` `InfoPlist.strings`(권한 문구 영·한, Xcode 프로젝트에 등록), CREDITS의 낡은 'Flutter 기본 아이콘' 줄 정정.
- **`079513e` 릴리스 서명 배선 + 스토어 문서** — `android/key.properties`가 있으면 업로드 키, 없으면 디버그 키(경고). **키는 만들지 않음**(보관 위치는 대표님 결정). `store/`에 RELEASE·개인정보처리방침(ko+en, 연락처 TODO)·등록정보(ko/en)·데이터 보안·콘텐츠 등급.
- **`21171c7` 스크린샷** — 무료/Pro 화면 5장 추가, 기존 화면 갱신. 정보 스트립의 펼침 아이콘을 스펙의 FcIcon으로(Material 아이콘이 하네스에서 빈 네모로 나오던 것).
- 이 문서 커밋에서 pubspec **0.5.0+6**, 설정 버전 표시 0.5.0.
- 확인: `flutter analyze` 문제 없음, **테스트 134개 통과**(+37), 스크린샷 하네스 16개 통과. `flutter build appbundle --release`(63.1MB), `flutter build apk --release --split-per-abi`(arm64 24.9MB → `dist/primelens-0.5.0-arm64.apk`, 디버그 키 서명) 성공.
- `db3fa9c` 문서·버전 → PR #2 생성(https://github.com/ftdxdev/prime-lens-camera/pull/2). 15:19 KST 대표님이 `main`에 머지.

#### 대표님 결정 반영 (14:56 KST) — 같은 브랜치, PR #2 갱신
- **업로드 키 생성** (대표님 승인: 박스, 저장소 밖) — `/home/box/keys/primelens/`(700)에 `upload-keystore.jks`(PKCS12, RSA 4096, 별칭 `upload`, 10000일, `CN=Prime Lens Camera, O=AI App Company, C=KR`), 비밀번호는 `openssl rand` 무작위 값으로 `key.properties`(600)에만 저장 — 화면·로그·저장소·채팅에 출력하지 않음. 업로드 인증서 `upload_certificate.pem` 내보냄. 업로드 인증서 SHA-256 `99:AB:08:6B:92:6B:E5:46:A8:87:60:DA:C5:63:35:35:24:B9:58:11:11:1C:6A:4D:61:05:93:8D:42:C5:73:64`. **백업은 대표님 몫**(`store/RELEASE.md` 1장).
- **`df23047` 서명 설정 위치** — 환경 변수 `PRIMELENS_KEY_PROPERTIES` → `android/key.properties` 순서로 찾음. 이 박스의 `android/key.properties`는 위 파일로 가는 심볼릭 링크(`android/.gitignore`로 무시 확인).
- 재빌드 후 확인: `apksigner verify --print-certs` (arm64 APK, v2 서명) · `keytool -printcert -jarfile` + `jarsigner -verify` (AAB) 둘 다 `CN=Prime Lens Camera, O=AI App Company, C=KR`, SHA-256 위 값과 같음 — 디버그 키(`26:AE:0A:51…`) 아님.
- **`a03e8e3` 한국 셔터음** (대표님 결정: 한국에서는 무음·진동 모드에서도 TTA 표준 크기로)
  - 지역 판단 `lib/core/shutter_policy.dart`: **SIM 국가 → 접속 망 국가 → 시간대 `Asia/Seoul` → 지역 설정** 순서. 시작할 때는 기기 언어의 지역으로 먼저 추정하고 네이티브 단서가 오면 다시 판단.
  - 안드로이드(한국): `assets/sounds/shutter_kr.wav`(같은 파형 **+8 dB = AOSP 기본 셔터음 크기**, 피크 −6 dBFS)를, 기기가 셔터음을 강제하거나(국내 출시폰, API 33+ `MediaActionSound.mustPlayShutterSound()`) 벨소리 모드면 `FLAG_AUDIBILITY_ENFORCED`(제조사가 표준 크기로 맞춰 둔 강제 스트림), 그 밖에 무음·진동이면 `USAGE_ALARM` 스트림으로. 앱이 사용자 음량 설정을 바꾸지는 않음.
  - iOS(한국): 오디오 세션 `.playback`(무음 스위치 무시, `.mixWithOthers`로 음악은 안 끊음) + `shutter_kr.wav`. 한국 밖은 그대로 `.ambient`.
  - 한국 밖: 동작 그대로(시스템 음량·무음 모드를 따름, −8 dB 음원).
  - 설정 문구가 지역별로 바뀜: 한국 '항상 켬 · 한국 기준(TTA 표준)이라 무음·진동 모드에서도 셔터음이 나요' / 밖 '시스템 설정 · …무음·진동 모드를 따라요'.
  - 테스트 134 → 154 (+18 셔터: 지역 우선순위·정규화, AppState, 설정 문구 ko/en, 네이티브 구현 검사, KR 음원 +8 dB; +2 출시 문서: Play 가이드·비밀번호 없음).
- **Play Console 가이드** `store/PLAY_CONSOLE_SETUP.md` (출처 16개, 2026-11-22 확인). 개인정보처리방침·데이터 보안에 '국가 정보는 기기 안에서 셔터음 규칙에만' 한 줄 추가.

### `chore/contact-email-and-privacy-url` — 문의 이메일 + 개인정보처리방침 공개 (18:14~)
- 대표님 결정: 공개 문의 이메일 **`ftdxdev@gmail.com`**. `TODO-CONTACT@example.com`을 개인정보처리방침(ko/en)·등록정보 ko/en·Play 가이드에서 모두 교체. 시행일 2026-11-22. 앱 화면에는 이메일 문구가 없어 바꿀 곳 없음.
- **개인정보처리방침 공개**: Vercel 팀 `ftdx`에 새 프로젝트 **`primelens-legal`**(인증 보호 없음, 정적 HTML)을 만들어 production 배포.
  - 한국어 **https://primelens-legal.vercel.app/privacy** · 영어 https://primelens-legal.vercel.app/privacy/en · 안내 https://primelens-legal.vercel.app/
  - `curl`(인증 없이)로 세 주소 모두 HTTP 200, 이메일 표시 확인.
  - 원본은 `store/privacy-policy.md`, `tool/build_legal_site.py`가 `legal-site/`를 만듦(외부 라이브러리 없음). 다시 배포하는 절차는 `store/RELEASE.md` 1-1장.
- RELEASE·PLAY_CONSOLE_SETUP·등록정보·데이터 보안 문서에 URL 기입. 테스트가 사이트 HTML과 원본 md(절 제목·이메일·시행일)를 대조.

## 3. 시장조사 요약 (`research/market-2026-11.md`, 2026-11-22)

리브랜드 전에 작성해서 문서 안에서는 "포칼캠"으로 부릅니다.

- **결론**: 화각+필름 앱은 이미 있지만 거의 다 아이폰 전용입니다. Leica LUX, Halide Mark III, mood.camera, Dazz, 101cam, 롤리즈, 올디 7개 중 안드로이드에도 있는 건 **롤리즈 하나**입니다. 기기별 실제 mm를 보정하는 안드로이드 앱은 확인하지 못했습니다. → **갤럭시 사용자 먼저, 1회 구매.**
- **가격대**: KR 유료 감성 카메라는 ₩1,100~4,400, 대부분 1회 구매입니다(롤리즈 ₩3,900, 베리필름 ₩3,300 등). 101cam은 구독(월 ₩5,900)입니다.
- **사용자 불만 1위**: 유료 벽·구독(Play 저평점 리뷰 822개 중 18%). → 구독은 출시 때 넣지 않습니다.
- **리스크**
  - 상표(필름·카메라 브랜드 이름과 비슷한 필터 이름) → 자체 이름을 쓰고, 스토어·광고에서 브랜드 언급을 금지합니다.
  - 폰 기본 앱과 겹침: 35mm까지는 기본 앱이 해결합니다. → 가치는 50·75mm, 필름 커스텀, 촬영 손맛에 있습니다.
  - 75mm 디지털 크롭 화질(망원 없는 폰은 픽셀 약 12%만 남음).
  - 안드로이드 파편화.
  - 101cam·Project Indigo 안드로이드판 진입.
  - 니치 시장의 상한.
- **제안 순서**: 실기기 검증 → 75mm 화질 대응 → 상표 정리 → 레시피(필터) 공유 → Play KR 소프트 런칭(인스타 릴스 "갤럭시로 35mm·50mm 찍기") → iOS는 반응을 보고 결정 → 경쟁 앱 월간 모니터링.

## 4. 주요 결정

| 결정 | 내용 | 이유 |
|---|---|---|
| 상표 안전한 이름 | 필터·앱 이름은 자체 명칭만 씁니다(스탠다드·크롬·비비드·네거·시네·모노·포지티브·네거티브·하드 모노; 영어 Standard … Hard Mono). 특정 필름·카메라 브랜드명은 앱 UI·패키지에 쓰지 않습니다. 테스트가 arb·패키지 설정을 검사합니다. | 첫 브리프 조건, 시장조사 리스크 |
| 셔터음: 지역별 (2026-11-22 14:56 대표님 결정) | 앱 끄기 옵션 없음. **한국**: 무음·진동 모드에서도 TTA 표준(TTAK.KO-06.0063/R2, 60~68 dBA) 크기를 목표로 — 안드로이드 강제 스트림/알람 스트림, iOS `.playback`, 음원은 AOSP 기본 셔터음 크기. **한국 밖**: 시스템 음량·무음 모드를 따르고 기본 카메라보다 약 8 dB 작게(v0.4.0). 설정 문구도 지역별. | TTA 표준은 법적 강제력은 없지만 국내 관행·이용자 기대에 맞춤. 해외 이용자에게는 조용한 셔터가 장점 |
| 핀치 줌 없음 | 화각 링으로만 바꿉니다(단렌즈 컨셉). 24/28mm는 폰이 초광각을 허용할 때만 실제로 넓어집니다. | 컨셉 일관성("렌즈를 고른다") |
| 글로벌 ko/en | 기기 언어가 ko면 한국어, 그 밖은 영어. 화각 별칭은 두 언어 모두 영문입니다. | 리브랜드와 함께 해외 출시 대비 |
| 단렌즈 브랜딩 | Prime Lens Camera, 화각 별칭 Street/Snap/Story/Eye/Portrait | 기능(화각 선택)을 이름 자체로 전달 |
| 무료 + 1회 구매 Pro (v0.5.0, 대표님 결정) | 구독·광고 없음. 상품 `primelens_pro` | 시장조사(구독 불만 1위, KR 1회 구매 관행) |
| 무료 범위 | **35mm Story + 필름 4칸**(스탠다드 + 크롬·네거·모노). Pro: 24·28·50·75mm, 비비드·시네·포지티브·네거티브·하드 모노, 필터 편집기·내 필터 | 시장조사 '35mm와 필름 3종은 평생 무료'. 스탠다드(무보정)는 필름 수에 안 셈. 기본 앱도 35mm까지는 되므로 Pro 가치는 50·75mm와 커스텀 |
| 가격 | 출시가 **₩3,900 / US $2.99**, 자리 잡으면 ₩6,900~9,900 검토 | 시장조사(롤리즈 ₩3,900, KR 유료 감성 카메라 ₩1,100~4,400) |
| 원본 해상도는 무료 | 저장 해상도(원본/4096/2048)는 누구나. 기본 4096 | 성능·안전 옵션을 유료로 막으면 다크 패턴처럼 보임 |
| 부드러운 Pro 안내 | 잠긴 것을 직접 눌렀을 때와 설정에서만 시트. 자동 팝업·타이머·할인 연출 없음 | 시장조사 불만 1위가 유료 벽 |
| 업로드 키 (14:56 대표님 승인) | 박스의 저장소 밖 `/home/box/keys/primelens/`에 생성, 비밀번호는 그 폴더의 `key.properties`에만. Play 앱 서명(Google이 앱 서명 키 관리) 사용 전제 | 키 분실 시 업로드 키 재설정 가능. 백업은 대표님 |
| 라이선스 안전 자산 | 서체 IBM Plex(OFL), 셔터음 자체 합성, 샘플 사진 CC0만. `CREDITS.md`와 앱 라이선스 화면에 기록 | 스토어 출시 리스크 제거 |

## 4-1. 대표님 결정 필요 (정책·계정)

1. ~~국내 셔터음 정책~~ → **결정(14:56)**: 한국에서는 무음·진동 모드에서도 표준 크기로. 구현 완료(`a03e8e3`), 실기기 dBA 측정은 남음.
2. ~~문의 이메일~~ → **결정(18:14)**: `ftdxdev@gmail.com`. 반영 완료.
3. ~~업로드 키 보관 위치~~ → **결정(14:56)**: 박스 `/home/box/keys/primelens/`에 생성 완료. ⚠️ **대표님이 이 폴더를 비밀 금고 + 오프라인 한 곳에 백업**해야 합니다(지금은 박스에만 있음). CI에 키를 넣을지도 결정 필요.
4. **Play Console**: 개발자 계정 종류 — 사업자등록이 있으면 **조직 계정 권장**(D-U-N-S 필요, 12명×14일 테스트 없음). 개인이면 비공개 테스트 12명×14일 필수. 인앱 상품 `primelens_pro`(₩3,900 / $2.99), 라이선스 테스터. 한국 판매 시 통신판매업 신고번호·부가세 신고 여부는 세무사 확인. 절차: `store/PLAY_CONSOLE_SETUP.md`.
5. ~~개인정보처리방침 공개 URL~~ → https://primelens-legal.vercel.app/privacy (Vercel `primelens-legal`). 회사 도메인이 생기면 옮기기만 하면 됨.

## 5. 알려진 한계

- **실기기 테스트 0회**: 이 작업 박스는 KVM(가상화)이 고장 나 에뮬레이터도 띄우지 못했습니다.
  - 확인한 것: 단위·위젯 테스트 154개(v0.5.0), 정적 분석, 위젯 트리 렌더링 스크린샷, 릴리스 AAB/APK 빌드까지.
  - **결제는 실제 스토어에서 한 번도 시험하지 못했습니다**(Play Console 상품·라이선스 테스터 필요). 가짜 스토어 단위 테스트로만 흐름을 확인.
  - 확인 못 한 것: 카메라 권한, 렌즈 전환, 줌, 촬영, 갤러리 저장, 볼륨 키, **셔터음 실제 크기**.
- **한국 셔터음 크기(dBA)**: 앱은 dBA를 잴 수 없습니다. 음원을 AOSP 기본 셔터음과 같은 크기로 맞추고, 국내 출시폰에서는 제조사가 표준 크기로 고정한 강제 스트림에 맡기는 가정입니다. 해외 구매폰(셔터음 강제 아님)의 무음·진동 모드에서는 알람 스트림이라 **사용자 알람 음량**을 따르고(0이면 안 남), iOS는 앱이 음량을 정할 수 없어 **미디어 음량**을 따릅니다. iOS 16+는 SIM 국가를 못 읽어 시간대·지역 설정으로만 판단합니다. 실기기에서 소음계로 확인 필요.
- **iOS 미빌드**: 맥 + Xcode가 필요합니다. Swift 코드(렌즈 감지·셔터음)는 작성만 했습니다.
- **볼륨 키 셔터**: v0.4.x(PR #1)에서 안드로이드 네이티브 처리로 바꿨지만 실기기에서는 아직 확인하지 못했습니다(제조사별 키 가로채기 동작 확인 필요).
- **CI**: APK 빌드 워크플로는 별도 브랜치(`build/prime-lens-apk`)에 있고 아직 머지 전이라, 지금은 빌드를 로컬에서 합니다.
- **서명**: 업로드 키는 이 박스에만 있습니다. 다른 컴퓨터·CI에서 빌드하면 `PRIMELENS_KEY_PROPERTIES`를 주지 않는 한 디버그 키로 서명됩니다. 키는 저장소에 넣지 않습니다.
- **결제 검증**: 서버 영수증 검증이 없어(클라이언트 전용) 루팅·변조 기기에서는 우회될 수 있습니다. 가격대를 생각해 출시 때는 받아들이고, 필요하면 나중에 서버 검증을 붙입니다.
- **기타**
  - 라이브 프리뷰 필터는 근사치이고, 정확한 결과는 편집기와 저장본에서 보입니다.
  - 현상은 순수 Dart라 수 초 걸립니다. v0.5.0부터 기본 4096px + 축소 디코드로 줄였지만 실기기 시간은 미측정입니다. '원본'은 여전히 느립니다.
  - 75mm는 망원이 없는 폰에서 크롭이라 화질이 떨어집니다.
  - 자동 감지는 제조사가 Camera2에 물리 카메라를 공개해야 동작합니다.
  - 전면 카메라는 좌우 반전 없이 저장합니다.

## 6. 다음 단계

1. **실기기 검증**: 갤럭시 S·Z, 픽셀, 샤오미에서 화각 실측, 렌즈 전환, 셔터 지연, 셔터음·진동, 네이티브 볼륨 키 셔터, 저장 실패 시 다시 시도 동작을 확인합니다.
2. 75mm 화질: 고해상 센서 모드를 쓰고, 저장 해상도를 표시하고, 망원이 없는 폰에서는 안내합니다.
3. ~~1회 구매 Pro와 무료 범위~~, ~~스토어 문서~~, ~~적응형 아이콘~~, ~~서명 배선~~ → v0.5.0 (PR #2 머지). 남은 것: ~~업로드 키 생성~~(완료, 백업은 대표님), Play Console 앱·인앱 상품 등록(`store/PLAY_CONSOLE_SETUP.md`), 라이선스 테스터 결제 시험, **실기기 스크린샷**(위젯 테스트 렌더를 Play 규격으로 맞춘 초안은 `store/graphics/screenshots/`), 스플래시 화면.
3-1. CI 브랜치 `build/prime-lens-apk` 리뷰 후 머지 여부를 결정합니다(서명 키는 GitHub Secrets로).
4. 위 '4-1. 대표님 결정 필요'의 남은 항목(키 백업, Play 계정 종류).
5. 프리뷰 GPU 셰이더화(FragmentProgram), 현상 네이티브/GPU 가속.
6. 필터 레시피 공유(코드·QR), 3D LUT 가져오기.
7. iOS 빌드는 안드로이드 반응을 보고 결정합니다.

## 7. 저장소 안내

- `README.md` — 기능·빌드 방법·스크린샷 / `CHANGELOG.md` — 버전별 변경 / `CREDITS.md` — 외부 자료 출처·라이선스
- `design/` — 디자인 스펙·목업·샘플 원본 / `research/` — 시장조사 / `store/` — 출시 절차(RELEASE)·Play Console 가이드·개인정보처리방침·등록정보·데이터 보안·콘텐츠 등급 / `store/graphics/` — Play 아이콘·피처 그래픽·스크린샷 (`tool/build_store_graphics.py`) / `legal-site/` — 개인정보처리방침 공개 사이트(생성물, `tool/build_legal_site.py`)
- APK는 저장소에 넣지 않습니다(`dist/`는 무시). 빌드: `flutter build apk --release --split-per-abi`

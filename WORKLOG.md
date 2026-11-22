# WORKLOG — Prime Lens Camera

> **English summary.** Prime Lens Camera (formerly the working title "포칼캠 / FocalCam") is an Android-first Flutter camera app by AI App Company. It treats the phone like a body with a set of **prime lenses**: you pick a 35mm-equivalent focal length (24 Street · 28 Snap · 35 Story · 50 Eye · 75 Portrait) instead of pinch-zooming. Per-device calibration makes the "mm" real on each phone. Nine trademark-safe film looks plus a custom filter editor run through the app's own develop pipeline. The design is a "mechanical body" UI. The UI is Korean/English, and the plan is a one-time purchase (no subscription). Built in five commits on 2026-11-22 (KST): MVP → device calibration → design-team UI → quieter shutter → rebrand, focal aliases and CC0 sample photos. On 13:16 KST the CEO merged PR #1, which adds a gallery-save Retry snackbar, a simpler 'Crop capture' readout that you tap for details, an 'Edit this film' button, brand artwork with launcher icons, and a native Android volume-key shutter. A CI APK workflow is pending on an unmerged branch. **Not yet tested on real hardware; iOS has never been built.**

작성: 2026-11-22 (KST) · 작성자: G (AI App Company) · 기준 커밋: `77af447` (PR #1 머지, pubspec v0.4.0+5)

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
| 셔터음 항상 켬 | 끄기 옵션이 없습니다. 대신 v0.4.0에서 기본 카메라보다 작은 자체 합성음으로 바꿨습니다. | 국내 촬영음 권고(TTA) 관례 + 스토어 출시. 크기는 대표님 피드백 |
| 핀치 줌 없음 | 화각 링으로만 바꿉니다(단렌즈 컨셉). 24/28mm는 폰이 초광각을 허용할 때만 실제로 넓어집니다. | 컨셉 일관성("렌즈를 고른다") |
| 글로벌 ko/en | 기기 언어가 ko면 한국어, 그 밖은 영어. 화각 별칭은 두 언어 모두 영문입니다. | 리브랜드와 함께 해외 출시 대비 |
| 단렌즈 브랜딩 | Prime Lens Camera, 화각 별칭 Street/Snap/Story/Eye/Portrait | 기능(화각 선택)을 이름 자체로 전달 |
| 1회 구매 | 구독·광고 없음 | 시장조사(구독 불만 1위, KR 1회 구매 관행) |
| 라이선스 안전 자산 | 서체 IBM Plex(OFL), 셔터음 자체 합성, 샘플 사진 CC0만. `CREDITS.md`와 앱 라이선스 화면에 기록 | 스토어 출시 리스크 제거 |

## 5. 알려진 한계

- **실기기 테스트 0회**: 이 작업 박스는 KVM(가상화)이 고장 나 에뮬레이터도 띄우지 못했습니다.
  - 확인한 것: 단위·위젯 테스트 97개, 정적 분석, 위젯 트리 렌더링 스크린샷까지.
  - 확인 못 한 것: 카메라 권한, 렌즈 전환, 줌, 촬영, 갤러리 저장, 볼륨 키, **셔터음 실제 크기**.
- **iOS 미빌드**: 맥 + Xcode가 필요합니다. Swift 코드(렌즈 감지·셔터음)는 작성만 했습니다.
- **볼륨 키 셔터**: v0.4.x(PR #1)에서 안드로이드 네이티브 처리로 바꿨지만 실기기에서는 아직 확인하지 못했습니다(제조사별 키 가로채기 동작 확인 필요).
- **CI**: APK 빌드 워크플로는 별도 브랜치(`build/prime-lens-apk`)에 있고 아직 머지 전이라, 지금은 빌드를 로컬에서 합니다.
- **서명**: 릴리스 APK가 아직 **디버그 키로 서명**됩니다. 스토어용 업로드 키를 만들어 `key.properties`로 연결해야 하고, 키는 저장소에 넣지 않습니다.
- **기타**
  - 라이브 프리뷰 필터는 근사치이고, 정확한 결과는 편집기와 저장본에서 보입니다.
  - 원본 해상도 현상은 순수 Dart라 수 초 걸립니다.
  - 75mm는 망원이 없는 폰에서 크롭이라 화질이 떨어집니다.
  - 자동 감지는 제조사가 Camera2에 물리 카메라를 공개해야 동작합니다.
  - 전면 카메라는 좌우 반전 없이 저장합니다.

## 6. 다음 단계

1. **실기기 검증**: 갤럭시 S·Z, 픽셀, 샤오미에서 화각 실측, 렌즈 전환, 셔터 지연, 셔터음·진동, 네이티브 볼륨 키 셔터, 저장 실패 시 다시 시도 동작을 확인합니다.
2. 75mm 화질: 고해상 센서 모드를 쓰고, 저장 해상도를 표시하고, 망원이 없는 폰에서는 안내합니다.
3. 스플래시 화면, **업로드 서명 키**, Play 스토어 등록 자료. 앱 아이콘·피처 그래픽은 PR #1에서 `design/brand/`에 들어왔고, 스크린샷은 `screenshots/` 기반입니다.
3-1. CI 브랜치 `build/prime-lens-apk` 리뷰 후 머지 여부를 결정합니다(서명 키는 GitHub Secrets로).
4. 1회 구매 Pro 결제(Play Billing)와 무료 범위 구현.
5. 프리뷰 GPU 셰이더화(FragmentProgram), 현상 네이티브/GPU 가속.
6. 필터 레시피 공유(코드·QR), 3D LUT 가져오기.
7. iOS 빌드는 안드로이드 반응을 보고 결정합니다.

## 7. 저장소 안내

- `README.md` — 기능·빌드 방법·스크린샷 / `CHANGELOG.md` — 버전별 변경 / `CREDITS.md` — 외부 자료 출처·라이선스
- `design/` — 디자인 스펙·목업·샘플 원본 / `research/` — 시장조사
- APK는 저장소에 넣지 않습니다(`dist/`는 무시). 빌드: `flutter build apk --release --split-per-abi`

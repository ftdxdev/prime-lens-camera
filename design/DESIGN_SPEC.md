# 포칼캠 디자인 스펙 v1.0 — "기계식 바디"

- 작성: Design · 2026-11-22 (Asia/Seoul)
- 대상: 포칼캠 v0.2.0 (Flutter, 안드로이드, 세로 고정)
- 기준 화면: **360 × 800 dp** (목업은 @3x = 1080 × 2400 px). 더 큰 화면(예: 412 × 915 dp)에서의 규칙은 각 화면의 "화면 크기 대응" 참고.
- 목업: `mockups/01_capture_main.png`, `02_film_select.png`, `03_editor.png`, `04_capture_75mm_crop.png`(최대 줌 한계 → 크롭 상태)
- 코드 수정 없음. 구현은 G 담당. 아래 "10. 구현 매핑"에 lib/ 파일별 작업을 정리했습니다.

---

## 1. 컨셉

**"기계식 바디(Machined Body)"** — 무광 검정 바디에 흰 글씨가 각인되어 있고, 신호색은 딱 하나만 쓰는 실물 카메라처럼 만듭니다. 화면은 앱이 아니라 **카메라 몸체**처럼 보여야 합니다.

### 원칙 5가지
1. **사진에는 아무것도 얹지 않는다.** 뷰파인더 위에는 프레임 라인, 그리드, 초점 표시만 둡니다. 화각·렌즈·배율·장수 같은 정보는 뷰파인더 아래 **정보 스트립**(카메라 상단 LCD 같은 띠)으로 옮깁니다.
2. **모든 조작에는 '딸깍'이 있다.** 화각 링, 필름 전환, 편집 눈금은 정해진 칸(detent)에 걸리고, 걸릴 때마다 햅틱을 줍니다. 무단 연속 조작은 쓰지 않습니다.
3. **장식 금지.** 그라데이션, 글로우, 그림자(elevation), 블러, 둥근 카드, 이모지, 알약 모양 칩은 쓰지 않습니다. 모서리 반경은 **0dp 또는 2dp**만, 구분은 1dp 헤어라인과 여백으로 합니다.
4. **움직임은 기계의 속도로.** 애니메이션은 120ms 이하, `Curves.linear` 또는 `Curves.easeOut`만 씁니다. 튕김(spring/bounce), 페이드 인 연출, 로딩 쉬머는 쓰지 않습니다. 유일한 "연출"은 셔터 순간 뷰파인더가 한 번 깜빡 꺼지는 **블랙아웃**(60ms)입니다.
5. **한 손으로 찍는다.** 촬영에 쓰는 조작(셔터·화각·필름·썸네일·전환)은 모두 화면 아래쪽 1/3(엄지 영역) 안에 둡니다. 위쪽에는 가끔 쓰는 토글(플래시·그리드·편집·설정)만 둡니다.

### 하지 않는 것
- 상표명·특정 카메라 브랜드를 떠올리게 하는 문구나 모양(빨간 점 로고, 특정 기종 다이얼 모양 그대로 따라 하기 등)은 쓰지 않습니다.
- 앱 안의 모든 이름은 자체 명칭(스탠다드, 크롬, …)과 일반 사진 용어만 씁니다.

---

## 2. 디자인 토큰

### 2.1 컬러

| 토큰 | Hex | 용도 | 대비 (bg 기준) |
|---|---|---|---|
| `bg` 바디 | `#0E0E0D` | 전체 배경, 정보 스트립 | — |
| `surface1` 패널 | `#171716` | 바텀시트(필름 선택), 다이얼로그 | — |
| `surface2` 눌림 | `#22211F` | 버튼 눌림 상태, 편집기 입력 배경 | — |
| `line` 헤어라인 | `#34322E` | 구분선, 슬라이더 기준선 | 장식용 |
| `line2` 테두리 | `#4A4843` | 버튼·필름 플레이트 테두리, 짧은 눈금 | 장식용 (3:1 미만이므로 정보 전달에 단독 사용 금지) |
| `dim` 각인 약 | `#6B6862` | 바디 각인(FOCALCAM), 5칸 눈금, 프레임 번호 | 3.48:1 (큰 글씨·장식만) |
| `mute` 각인 중 | `#9A968E` | 보조 텍스트, 비선택 화각 숫자, 라벨 | 6.55:1 ✔ AA |
| `ink` 각인 | `#EDEAE3` | 본문, 아이콘, 셔터, 선택된 값 | 16.08:1 ✔ AAA |
| `signal` 신호색 | `#FF6A2B` | **선택·활성·경고 하나에만**: 화각 인덱스 ▼, 선택 필름 테두리, 초점 표시, 크롭 프레임, 편집 포인터, 저장 버튼 | 6.76:1 ✔ AA (`bg` 위 글씨 가능) |
| `scrim` | `#000000` 62% | 바텀시트 뒤 가림막 | — |
| `readoutPlate` | `#0E0E0D` 72–75% | 사진 위에 꼭 글씨를 얹을 때(초점 AE·AF, 편집기 라벨)만 쓰는 사각 바탕 | — |

규칙
- 신호색은 한 화면에 **한 가지 의미 그룹**에만 씁니다(촬영 화면: "지금 선택된 것/지금 보정 중인 것"). 버튼 배경을 신호색으로 칠하지 않습니다(예외 없음).
- 순백 `#FFFFFF`는 뷰파인더 오버레이(프레임 라인·그리드)에만 씁니다. UI 글씨는 따뜻한 흰색 `ink`입니다.
- 기존 노랑 `#FFD54F`는 전부 `signal`로 바꿉니다.

```dart
// lib/ui/theme/fc_tokens.dart (신규 제안)
abstract final class FcColors {
  static const bg = Color(0xFF0E0E0D);
  static const surface1 = Color(0xFF171716);
  static const surface2 = Color(0xFF22211F);
  static const line = Color(0xFF34322E);
  static const line2 = Color(0xFF4A4843);
  static const dim = Color(0xFF6B6862);
  static const mute = Color(0xFF9A968E);
  static const ink = Color(0xFFEDEAE3);
  static const signal = Color(0xFFFF6A2B);
  static const scrim = Color(0x9E000000);       // 62%
  static const readoutPlate = Color(0xB80E0E0D); // 72%
}
```

### 2.2 간격·모양

| 토큰 | 값 | 비고 |
|---|---|---|
| 기본 그리드 | **4dp** | 모든 여백·크기는 4의 배수 (예외: 헤어라인 1dp, 아이콘 선 1.5dp) |
| 화면 좌우 여백 | 16dp | |
| 요소 사이 기본 간격 | 8dp / 12dp / 16dp | |
| 모서리 반경 | 0dp (기본), 2dp (버튼·플레이트·썸네일) | 원형은 셔터 버튼만 |
| 헤어라인 | 1dp | `line` |
| 테두리 | 1dp | `line2` |
| 선택 테두리 | 2dp | `signal` |
| 그림자·elevation | 없음 (0) | Material 기본 elevation도 0으로 |
| 최소 터치 영역 | **48 × 48dp** | 보이는 모양이 작아도 히트 영역은 48dp |

---

## 3. 타이포그래피

### 3.1 서체 (모두 무료·오픈 라이선스)

| 서체 | 용도 | 라이선스 | 출처 |
|---|---|---|---|
| **IBM Plex Sans KR** (Regular 400 · Medium 500 · SemiBold 600) | 한국어 UI 전체 (라벨, 필름 이름, 제목) | SIL Open Font License 1.1 | Google Fonts `https://fonts.google.com/specimen/IBM+Plex+Sans+KR` (파일: `github.com/google/fonts/tree/main/ofl/ibmplexsanskr`) |
| **IBM Plex Mono** (Regular 400 · Medium 500 · SemiBold 600) | 숫자·계기 표시 (화각 숫자, mm, 배율, 장수, 슬라이더 값, 프레임 번호, FILM/No. 각인) | SIL Open Font License 1.1 | Google Fonts `https://fonts.google.com/specimen/IBM+Plex+Mono` (파일: `github.com/google/fonts/tree/main/ofl/ibmplexmono`) |

- 파일과 라이선스 원문은 `design/fonts/`에 넣어 두었습니다 (`OFL-IBMPlexSansKR.txt`, `OFL-IBMPlexMono.txt`). 앱에 넣을 때 `assets/fonts/`로 옮기고 OFL 원문도 같이 넣어 주세요(앱 정보 화면 "오픈소스 라이선스"에 표시: `LicenseRegistry.addLicense`).
- OFL의 "Reserved Font Name 'Plex'" 조건: 서체 파일을 **수정(서브셋 포함)해서 재배포하면 이름에 Plex를 쓸 수 없습니다.** 원본 그대로 넣거나, 용량 때문에 서브셋을 만들면 패밀리 이름을 바꿔야 합니다(예: `FcSans`). 
- 용량: Plex Sans KR은 굵기당 약 2.8MB입니다. 3개 굵기(≈8.4MB)가 부담되면 **Regular + SemiBold 2개만** 넣고 Medium 자리에 Regular를 쓰세요. Plex Mono는 굵기당 약 135KB.
- `google_fonts` 패키지(런타임 다운로드)는 쓰지 말고 **번들**로 넣습니다 (오프라인 카메라 앱).

```yaml
# pubspec.yaml (제안)
flutter:
  fonts:
    - family: FcSans
      fonts:
        - asset: assets/fonts/IBMPlexSansKR-Regular.ttf
        - asset: assets/fonts/IBMPlexSansKR-Medium.ttf
          weight: 500
        - asset: assets/fonts/IBMPlexSansKR-SemiBold.ttf
          weight: 600
    - family: FcMono
      fonts:
        - asset: assets/fonts/IBMPlexMono-Regular.ttf
        - asset: assets/fonts/IBMPlexMono-Medium.ttf
          weight: 500
        - asset: assets/fonts/IBMPlexMono-SemiBold.ttf
          weight: 600
```
(패밀리 별칭 `FcSans`/`FcMono`는 앱 내부 이름일 뿐이고 파일은 원본 그대로이므로 OFL 위반이 아닙니다.)

### 3.2 글자 크기 표 (sp)

| 토큰 | 서체 | 크기 | 굵기 | 줄높이 | 자간 | 쓰는 곳 |
|---|---|---|---|---|---|---|
| `title` | FcSans | 17 | 600 | 24 | 0 | 화면 제목(필름 선택, 필터 편집, 설정) |
| `body` | FcSans | 14 | 400 | 20 | 0 | 리스트 제목, 슬라이더 라벨, 탭 |
| `bodyStrong` | FcSans | 15 | 600 | 20 | 0 | 필름 플레이트의 필름 이름 |
| `input` | FcSans | 16 | 500 | 22 | 0 | 편집기 필터 이름 |
| `caption` | FcSans | 12 | 400 | 16 | 0 | 필름 이름(썸네일 아래), 설명 |
| `micro` | FcSans | 11 | 400 | 14 | 0 | 입력 라벨, 사진 위 안내 |
| `dialValue` | FcMono | 20 | 600 | 24 | 0 | 화각 링의 **선택된** 숫자 |
| `dialTick` | FcMono | 15 | 400 | 20 | 0 | 화각 링의 비선택 숫자 |
| `readoutL` | FcMono | 15 | 600 | 20 | 0 | 정보 스트립 화각 숫자 ("35") |
| `readout` | FcMono | 12–13 | 400/500 | 16 | 0 | 배율·렌즈 ("광각 ×1.5"), 장수 카운터, 슬라이더 값 |
| `engrave` | FcMono | 10 | 400 | 12 | 1.5–3 (자간 px) | 각인 라벨: `FILM`, `No.`, `FOCALCAM`, 프레임 번호 `01` |
| `unit` | FcMono | 11 | 400 | 14 | 0 | "mm" 단위 |

- 숫자는 항상 FcMono입니다(자릿수가 바뀌어도 폭이 흔들리지 않음).
- 영문 각인(`FILM`, `No.`, `OFF/AUTO/ON`, `AE·AF`)은 실물 카메라 각인 느낌의 장식 + 짧은 상태 표시로만 씁니다. 모든 조작의 TalkBack 라벨은 한국어입니다(9장).
- 글자 크기 설정(`MediaQuery.textScaler`): 촬영 화면의 계기 영역(정보 스트립·화각 링·필름 플레이트)은 `textScaler.clamp(maxScaleFactor: 1.3)`로 제한해 배치가 깨지지 않게 하고, 설정·편집기·필름 선택은 제한 없이 따라갑니다.

---

## 4. 아이콘

- 24dp 그리드, **선 굵기 1.5dp, 끝 모양 각진(square cap), 꺾임 각진(miter), 채움 없음.** 둥글고 통통한 기본 Material 아이콘(`Icons.*`)은 쓰지 않습니다.
- 구현 방법 (택1):
  1. **Material Symbols Sharp, weight 300, fill 0** (Apache License 2.0) — `material_symbols_icons` 패키지 등. 목업과 가장 가깝습니다.
  2. 목업에 쓴 SVG 경로를 `CustomPainter`로 그리기 (`design/source/gen.py`의 `ICON` 사전에 24×24 경로가 있습니다).
- 표시 크기: 상단 바 20dp, 전후면 전환 24dp, 화살표·셰브론 18–20dp. 색은 `ink`, 비활성 `mute`, 사용 불가 `ink` 38%.

| 기능 | 아이콘 (Material Symbols 이름) |
|---|---|
| 플래시 끔/자동/켬 | `flash_off` / `flash_auto` / `flash_on` + 옆에 Mono 텍스트 `OFF`/`AUTO`/`ON` |
| 그리드 | `grid_on` (끔 상태는 `grid_off`) |
| 필터 편집 | `tune` |
| 설정 | `settings` |
| 전후면 전환 | `cameraswitch` |
| 필름 이전/다음 | `chevron_left` / `chevron_right` |
| 필름 선택 열기 | `expand_less` |
| 뒤로 / 닫기 | `arrow_back` / `close` |
| 사진 바꾸기 | `image` |
| 이름 수정 | `edit` |
| 새 필터 | `add` |

---

## 5. 화면별 설계

좌표는 360 × 800dp 기준, 상태바 24dp 포함, 하단 제스처 바(약 16–24dp)는 겹쳐 그려집니다. y는 화면 위에서부터의 dp.

### 5.1 촬영 메인 (`mockups/01_capture_main.png`, `04_capture_75mm_crop.png`)

#### 레이아웃 (위 → 아래)

| 영역 | y 범위 (높이) | 내용 |
|---|---|---|
| 상태바 | 0–24 (24) | 시스템. `SystemUiOverlayStyle.light`, 배경 `bg` |
| 상단 바 | 24–72 (48) | 왼쪽: 플래시(72×48, 아이콘 20 + `OFF` 11sp Mono), 그리드(48×48). 가운데: 각인 `FOCALCAM` (Mono 10sp, 자간 3, `dim`, 장식·터치 없음). 오른쪽: 필터 편집(48×48), 설정(48×48). 좌우 여백 4dp |
| 뷰파인더 | 72–552 (480) | 3:4, 폭 360. 9장 "뷰파인더 오버레이" 참고 |
| 정보 스트립 | 552–584 (32) | 왼쪽(16dp): `35`(readoutL) `mm`(unit, mute) · 12dp 띄고 `광각 ×1.5`(readout 12, mute) · [크롭 시] 10dp 띄고 `크롭 ×1.47`(readout 12, signal). 오른쪽(16dp): `No.`(engrave, mute) + 카운터 박스 `07` |
| 화각 링 | 584–644 (60) | 아래 "화각 링" |
| 필름 플레이트 | 642–690 (48) | 이전(48×48) · 플레이트(216×40, y 646–686) · 다음(48×48) |
| 셔터 데크 | 690–800 (110) | 셔터 중심 (180, 738). 썸네일 중심 (64, 738), 전환 중심 (296, 738) |

화면 크기 대응: 뷰파인더는 항상 폭 100%·3:4. 남는 세로 공간은 (1) 상단 바와 뷰파인더 사이, (2) 필름 플레이트와 셔터 데크 사이에 **1:2 비율**로 나눠 넣습니다(셔터가 엄지 쪽으로 내려가도록). 412 × 915dp 기준: 뷰파인더 412 × 549, 남는 약 43dp → 위 14 / 아래 29. 화면이 800dp보다 낮으면(예: 360 × 740) 정보 스트립을 뷰파인더 아래쪽 안쪽에 겹치고(`readoutPlate` 바탕) 셔터 데크를 96dp로 줄입니다.

#### 컴포넌트

**A. 상단 바 토글**
- 플래시: 탭할 때마다 끔 → 자동 → 켬 순환(기존 `_cycleFlash`). 아이콘과 `OFF/AUTO/ON` 텍스트가 같이 바뀝니다. 켬(ON)일 때만 텍스트 색 `signal`.
- 그리드: 켬/끔 토글. 켜짐은 아이콘 `ink`, 꺼짐은 `mute` + `grid_off`.
- 필터 편집: 현재 필름으로 편집기 열기 (기존 `_openEditor()`).
- 설정: 설정 화면.
- 눌림 상태: 48×48 영역 배경 `surface2`, 0ms on / 80ms off. 리플(물결) 효과 없음 → `splashFactory: NoSplash.splashFactory`.

**B. 정보 스트립** (기존 `_badge`를 대체, 사진 위에서 내려옴)
- 데이터는 `ZoomPlan`에서 직접 가져옵니다 (지금의 `focalBadgeText` 한 줄 문자열 대신 필드별로):
  - 화각: `plan.effectiveFocal.round()`. 목표와 다르면 `24→26` 형식(`24` mute, `→26` ink).
  - 렌즈·배율: `plan.lens?.label` + ` ×${plan.digital.toStringAsFixed(1)}`. 배율 1.0이면 `광각 광학`처럼 "광학".
  - `plan.limitedWide`면 렌즈 뒤에 `최대 광각`(mute).
  - `plan.cropFactor > 1.001`이면 `크롭 ×1.47`(signal).
- 장수 카운터 `No. 07`: **오늘 이 앱으로 찍은 장수**(자정에 초기화). 1~99는 두 자리(`07`), 100 이상은 `99+`. 박스: 1dp `line2` 테두리, 높이 20, 좌우 패딩 5, Mono 13/500. 셔터 후 숫자가 바뀌는 순간 애니메이션 없이 바로 교체(실물 카운터처럼 "툭" 넘어감).
- 현상 중(`_processing > 0`): 카운터 왼쪽에 `현상 중` (caption 12, mute) + 남은 장수 `1`. 1초 주기로 불투명도 100% ↔ 40% 깜빡임(`MediaQuery.disableAnimations`면 깜빡임 없이 고정).

**C. 화각 링** (기존 `_focalBar` / `_FocalChip` 대체)
- 렌즈 경통의 거리 눈금처럼 생긴 **가로 눈금 링**. 가운데 고정 인덱스 ▼(signal, 10×6dp, y 587–593)에 걸린 값이 선택값입니다.
- 값 간격 **64dp**, 값 사이 작은 눈금 4개(12.8dp 간격). 큰 눈금: 1dp × 10dp, `mute`(선택값은 `ink`). 작은 눈금: 1dp × 5dp, `line2`. 눈금 상단 y = 596.
- 숫자: 큰 눈금 아래 중앙 정렬. 선택값 `dialValue`(20/600, ink), 나머지 `dialTick`(15/400, mute). 숫자 중심선 y ≈ 622.
- 링 위치: 선택값이 x=180에 오도록 링 전체가 좌우로 이동. 35mm 선택 시 24·28·35·50·75가 x=52·116·180·244·308. 24 선택 시 링이 오른쪽으로 밀려 50·75는 화면 밖(실물 링처럼 잘려 보여도 됨, 페이드 처리 없음).
- 조작:
  - **가로 드래그**: 링이 손가락을 1:1로 따라가고, 인덱스를 지나는 값마다 `selectionClick`. 손을 떼면 가장 가까운 값으로 **스냅 100ms easeOut**. 플링 속도는 무시(한 번에 최대 다음 값 2칸까지만).
  - **숫자 탭**: 해당 값으로 100ms 이동 + `selectionClick`.
  - 링 영역 히트 박스: 폭 전체 × 60dp. 숫자별 탭 영역 64 × 60dp(≥48 충족).
- 값 확정 시 기존 `_selectFocal(f)` 호출. 줌 적용이 끝나기 전에도 UI는 즉시 바뀝니다.
- 한계 표시: `plan.limitedWide`면 해당 숫자 아래 2×2dp `signal` 점(y 636). 실제 값은 정보 스트립에서 표시.
- 전면 카메라: 링 전체 불투명도 38%, 조작 불가, 정보 스트립에 `전면`. (확인 필요: 전면에서도 크롭으로 화각 지원할지 → 11장)

**D. 필름 플레이트** (기존 `_presetStrip` 대체)
- 카메라 뒤판의 "필름 메모 홀더"처럼 작은 사각 플레이트에 현재 필름 이름만 보여줍니다.
- 플레이트: 216 × 40dp, 테두리 1dp `line2`, 반경 2dp, 배경 없음. 내부: 왼쪽 패딩 12 `FILM`(engrave, mute, 폭 44) · 가운데 필름 이름(bodyStrong) · 오른쪽 패딩 8 `expand_less` 18dp(mute).
- 조작:
  - 플레이트 **탭** → 필름 선택 시트(5.2).
  - 플레이트 **길게 누르기**(500ms) → 현재 필름으로 편집기. `mediumImpact`.
  - 양옆 `‹` `›`(각 48×48) → 이전/다음 필름, 끝에서 처음으로 순환. `selectionClick`.
  - **뷰파인더 좌우 스와이프**(가로 이동 ≥ 48dp, 속도 ≥ 300dp/s, 세로 이동 < 32dp) → 다음/이전 필름. `selectionClick`. 필름 이름이 바뀔 때 크로스페이드 없이 즉시 교체.
- 필름이 바뀌면 플레이트 이름, 썸네일 시트 선택 상태, `FilmLook` 파라미터가 즉시 바뀝니다(기존 `s.select(id)`).
- "내 필터"는 이름 뒤에 `내` 태그(Mono 9, 1dp `line2` 테두리 박스, 패딩 0/2).

**E. 셔터 데크**
- **셔터 버튼** (80dp 히트 영역):
  - 바깥 링: 지름 74dp(반지름 37), 선 2dp, `ink` 55%.
  - 안쪽 원판: 지름 62dp, `ink` 채움.
  - 원판 위 가공선: 지름 48dp, 선 1dp, `#CFCBC2` (금속 가공 느낌, 그라데이션 대신).
  - 눌림(`onTapDown`): 원판 지름 62 → 58dp, 색 `#CFCBC2`, 40ms linear. `lightImpact`.
  - 촬영(`onTapUp`): 9장 시퀀스. 놓으면 60ms 동안 원래 크기로.
  - 촬영 중 잠금(`_busy`): 원판 `ink` 50%, 탭 무시.
  - 안쪽에 아이콘·글자 없음.
- **썸네일** (왼쪽, 중심 x 64): 48 × 48dp, 반경 2, 테두리 1dp `line2`, `BoxFit.cover`. 히트 영역 56×56. 사진 없음: 빈 사각 + 가운데 `image` 18dp(mute). 새 사진이 생기면 즉시 교체(슬라이드 애니메이션 없음).
- **전후면 전환** (오른쪽, 중심 x 296): 48×48, 아이콘 24dp. 전환 중 뷰파인더는 `bg`로 채우고 60ms 후 새 프리뷰. 카메라가 1개면 숨김이 아니라 비활성(38%).
- **볼륨 키 셔터**: 볼륨 업/다운 = 셔터 (설정에서 끔 가능). 실물 카메라의 물리 버튼 감각. `HardwareKeyboard`/`Focus(onKeyEvent)`로 `LogicalKeyboardKey.audioVolumeUp/Down` 처리(안드로이드에서 볼륨 키 이벤트가 Flutter에 전달되지 않는 기기가 있으면 네이티브 `onKeyDown` 채널 필요 → 11장).

#### 뷰파인더 오버레이 (`FrameLinesPainter` 확장)
- **프레임 라인 코너**: 안쪽 12dp, 팔 길이 18dp, 선 1.5dp, `#FFFFFF` 90%, square cap. 항상 표시(설정 "프레임 라인"으로 끌 수 있음).
- **3분할 그리드**: 0.75dp, `#FFFFFF` 38%. 기존 그리드 토글.
- **중앙 십자**: 14dp, 1dp, `#FFFFFF` 75%. 그리드 켬일 때만.
- **초점 표시** (탭 초점): 64dp 사각의 네 모서리만(팔 12dp, 1.5dp, `signal`). 나타날 때 72 → 64dp, 80ms easeOut(한 번만). 아래 6dp에 `AE·AF`(engrave 10, signal, `readoutPlate` 바탕). 1.2초 후 사라짐(즉시, 페이드 없음). 지금의 둥근 노란 상자를 대체.
- **크롭 프레임** (`plan.cropFactor > 1`): 프레임 밖 `#0E0E0D` 55% 가림 + 1.5dp `signal` 사각 + 왼쪽 위 바깥에 `저장 영역 ×1.47`(engrave 10, signal, `readoutPlate`). (`04_capture_75mm_crop.png`)
- 오버레이 위치는 모두 프리뷰 실제 영역(AspectRatio 안) 기준.

#### 셔터 시퀀스 (타이밍)
| t (ms) | 일어나는 일 |
|---|---|
| 0 | `onTapDown`: 원판 눌림 + `HapticFeedback.lightImpact()` |
| 손 뗌 = T | `onTapUp`: `takePicture()` 호출, 동시에 `HapticFeedback.heavyImpact()` + 셔터음(8장) |
| T ~ T+60 | **블랙아웃**: 뷰파인더 위 `bg` 100% 사각을 60ms 표시 후 즉시 제거(애니메이션 없음). `disableAnimations`면 생략 |
| T+60 | 원판 원래 크기로 |
| 저장 완료 | 장수 카운터 +1, 썸네일 교체, 현상 중 표시 갱신. 햅틱 없음 |
| 실패 | `HapticFeedback.vibrate()` + 정보 스트립 왼쪽에 `저장 실패`(signal) 2초 |

#### 상태별 화면
- **권한 없음/카메라 없음/오류**: 뷰파인더 자리에 `bg`, 가운데 `no_photography`(mute 32dp) + 문구(body, mute) + `다시 시도` 텍스트 버튼(1dp `line2` 테두리 사각, 높이 40, 반경 2). 둥근 OutlinedButton 대체.
- **카메라 여는 중**: 원형 스피너 대신 뷰파인더 가운데에 `—  —  —` 없이 **빈 뷰파인더(`bg`) + 프레임 라인 코너만** 표시. 0.6초 넘게 걸리면 가운데 `준비 중`(caption, mute).

### 5.2 필름 선택 (`mockups/02_film_select.png`)

필름 플레이트를 탭하면 아래에서 올라오는 **밀착 인화지(contact sheet)** 시트입니다.

| 요소 | 치수·스타일 |
|---|---|
| 가림막 | 전체 화면 `scrim`(검정 62%). 탭하면 닫힘 |
| 시트 | y 268–800 (높이 532 = 화면의 약 2/3), 배경 `surface1`, **반경 0**, 위쪽 1dp `line`. 큰 화면에선 높이 = 화면 높이 × 0.665 |
| 손잡이 | 24 × 3dp 사각, `line2`, 시트 위 8dp |
| 제목 줄 | 위 12dp에서 48dp: `필름 선택`(title) · 8dp 띄고 `기본 9 · 내 필터 1`(readout 11, mute) · 오른쪽 `tune`(편집, 48×48) · `close`(48×48) |
| 설명 줄 | 위 52dp: 선택 필름 이름(caption 12/600, signal) + ` — ` + 설명(caption 12, mute; `Preset.description`) |
| 구분선 | 위 80dp, 1dp `line` |
| 그리드 | 위 92dp부터, **4열**, 좌우 16, 칸 사이 6dp → 칸 폭 77.5dp, 썸네일 3:4 = 77.5 × 103.3dp, 반경 0 |
| 캡션 | 썸네일 아래 7dp: 프레임 번호 `01`(engrave 10, dim) + 4dp + 필름 이름(caption 12, ink). 줄 간격(행 피치) 137dp |
| 선택 상태 | 썸네일 바깥 3dp에 2dp `signal` 테두리 + 번호·이름 `signal` + 이름 600 |
| 내 필터 | 이름 뒤 `내` 태그 |
| 새 필터 칸 | 같은 크기, 1dp 점선 `line2`, 가운데 `add` 22dp(mute). 캡션 `+ 새 필터`(mute) |

- 순서: 기본 9종(스탠다드 01 … 하드 모노 09) → 내 필터(10~) → 새 필터. 기존 `s.allPresets` 순서 그대로.
- 썸네일 내용: **지금 뷰파인더 장면에 각 필름을 적용한 모습**. 구현 우선순위는 11장 Q3 참고(실시간 `Texture` 공유 → 안 되면 최근 사진 → 샘플 이미지).
- 조작:
  - 썸네일 탭 → 그 필름 선택 + `selectionClick` + 시트 **즉시** 닫힘(선택 결과를 뷰파인더로 바로 확인).
  - 썸네일 길게 누르기 → 그 필름으로 편집기. `mediumImpact`.
  - 시트 아래로 끌기(> 96dp 또는 속도 > 700dp/s) → 닫힘. 열기/닫기 애니메이션 **120ms linear 슬라이드**만, 바운스 없음.
  - `tune` → 현재 필름 편집기. 새 필터 칸 → 현재 필름 값을 복사한 새 필터로 편집기(기존 `+ 새 필터` 동작).
- 시트가 열려 있어도 카메라 프리뷰는 계속 돌립니다(가림막 아래).
- 10개 넘게 늘면 그리드만 세로 스크롤. 스크롤바 숨김, 끝 오버스크롤 글로우 끔(`ScrollConfiguration`의 `overscroll: false` / `ClampingScrollPhysics`).

### 5.3 편집기 (`mockups/03_editor.png`)

| 영역 | y 범위 (높이) | 내용 |
|---|---|---|
| 상단 바 | 24–72 (48) | `arrow_back`(48×48) · `필터 편집`(title, x 56) · 오른쪽 `초기화`(body 14, mute, 64×48) · `저장`(body 14/600, signal, 64×48) |
| 미리보기 | 72–360 (288) | 폭 100%, 사진 `BoxFit.cover`. 오른쪽 위 12dp: `사진 바꾸기` 버튼(`readoutPlate` 바탕, 높이 32 / 히트 48, 반경 0, 아이콘 16 + caption 12). 왼쪽 아래 12dp: 출처 안내 `샘플 이미지 · 길게 눌러 원본 비교`(micro 11, `readoutPlate`) |
| 이름·시작점 | 360–420 (60) | 왼쪽: `이름`(micro, mute) / `내 포지티브`(input) + `edit` 14dp, 밑줄 1dp `line2`(폭 176). 오른쪽 x 204: `시작점`(micro, mute) / 드롭다운 140 × 32(히트 48), 테두리 1dp `line2`, 반경 2, `포지티브` + `expand_more` |
| 탭 | 424–468 (44) | `기본 · 톤 · 질감 · 흑백 · 컬러` 균등 5칸. 선택: ink 600 + 아래 28 × 2dp `signal` 막대. 비선택: mute 400. 아래 1dp `line` |
| 조절 목록 | 468– | 행 높이 **62dp**, 세로 스크롤 |

탭 구성 (기존 `FilmParams` 필드 그대로)
- **기본**: 노출(−2..2), 대비, 채도, 색온도, 틴트 (−1..1)
- **톤**: 하이라이트, 섀도 (−1..1), 페이드 (0..1)
- **질감**: 클래리티(−1..1), 그레인 양(0..1), 입자 크기(1..3), 비네팅(0..1)
- **흑백**: 흑백 켬/끔 스위치(5.5의 사각 스위치) + 컬러 필터 4칸 세그먼트(없음·옐로·레드·그린; 높이 40, 사각, 선택 칸 1dp→2dp `signal` 테두리)
- **컬러**: 섀도 색상(0..360)·양, 하이라이트 색상(0..360)·양. 색상 눈금은 기준선 아래에 2dp 높이 색 띠(12구간 단색 블록, 그라데이션 아님)를 그려 위치를 알려줍니다.
- 맨 아래(각 탭 공통) 나머지 공간 없음. `모두 초기화`는 상단 바 `초기화`로 옮겼습니다(누르면 확인 다이얼로그).

**눈금자 슬라이더 (RulerSlider)** — 기존 Material `Slider` 대체
- 행 구성: 위 8dp에 라벨(body 14, ink) 왼쪽 정렬 / 값(readout 13/500) 오른쪽 정렬, 값이 0이면 `0.00` mute, 아니면 `+0.15`처럼 부호 포함 ink.
- 눈금자: 행 위 32dp부터 높이 24dp, 좌우 16dp(폭 328 @360). 기준선 1dp `line`(눈금자 바닥 y+20).
  - 눈금 21개(20등분). 0 위치: 1 × 14dp `ink`. 5칸마다: 1 × 9dp `dim`. 나머지: 1 × 5dp `line2`.
  - 채움: 0에서 현재 값까지 기준선 위 2.5dp `signal`.
  - 포인터: 2 × 18dp `signal` 막대 + 위에 9 × 5.5dp 아래 방향 삼각형.
- 조작:
  - 행 전체(62dp)가 터치 영역. **가로 드래그만** 값 변경(세로 드래그는 목록 스크롤로 넘김 → `HorizontalDragGestureRecognizer`).
  - 상대 이동: 손가락 1dp = 범위/328. 탭으로 점프하지 않음(실수 방지).
  - 값은 **0.01 단위**로 반올림. 눈금(0.1 = 1칸)을 지날 때마다 `selectionClick`(최소 간격 40ms로 제한). **0을 지날 때**는 `lightImpact`로 한 단계 더 강하게.
  - 더블탭 → 시작점 필름의 값으로 되돌림 + `lightImpact`.
  - 드래그 중 미리보기는 실시간(기존처럼 `ColorFilter`), 손 뗀 뒤 실제 현상 파이프라인 미리보기 갱신.
- 미리보기 길게 누르기 → 원본 표시. 누르는 동안 왼쪽 아래 안내를 `원본`(signal)으로 교체. `selectionClick` 1회.
- 저장: 기본 필터를 고치면 `내 ○○`로 새로 저장(기존 규칙). 저장 후 SnackBar 대신 상단 바 아래 32dp 띠에 `"내 포지티브" 저장됨`(caption, ink, `surface2` 바탕) 1.5초 표시 후 이전 화면으로.
- 나가기: 저장하지 않은 변경이 있으면 확인 다이얼로그(5.6).

### 5.4 갤러리 (목업 없음, 스펙만)

- 배경 `bg` 전체, 사진은 `BoxFit.contain` 가운데. 좌우 스와이프로 넘기기(기존 `PageView`), 두 손가락 확대(`InteractiveViewer`, 최대 4배). 넘길 때 페이지 전환 애니메이션은 시스템 기본 물리(손가락 따라감)만.
- **상단 바** (48dp, 배경 `bg` 72%로 사진 위에 겹침): `arrow_back` · 가운데 `07 / 30`(readout 13, ink; 현재/전체, Mono) · 오른쪽 `delete`(앱에서 삭제).
- **하단 데이터 띠** (높이 56dp + 제스처 바 여백, 배경 `bg` 72%): 필름 사진 가장자리의 "데이터 각인"처럼 한 줄로
  `35mm  크롬  2026.11.22  14:03` (readout 12, mute; 화각과 필름 이름만 ink).
  오른쪽에 `share`(공유, 48×48). → 11장 Q4(촬영 정보 저장) 필요.
- 사진 한 번 탭 → 상·하단 띠 숨김/표시(즉시, 애니메이션 없음).
- 삭제: 확인 다이얼로그 `이 사진을 앱 목록에서 지울까요? 갤러리의 '포칼캠' 앨범에는 남아 있어요.` [취소] [지우기(signal 글씨)]. 지운 뒤 `lightImpact`.
- 비어 있을 때: 가운데 `아직 찍은 사진이 없어요`(body, mute), 아래 `촬영하러 가기` 텍스트 버튼.
- 날짜 표시는 기기 시간대 그대로.

### 5.5 설정 (목업 없음, 스펙만)

- 배경 `bg`. 상단 바: `arrow_back` + `설정`(title). Material `AppBar` 사용 시 `elevation 0`, `scrolledUnderElevation 0`, `surfaceTintColor transparent`.
- **섹션 머리**: 위 24 / 아래 8dp, engrave 스타일이지만 한국어 → FcSans 12/600, `mute`, 자간 0.5. 섹션 사이 1dp `line`.
- **행**: 최소 높이 56dp(부제 있으면 72dp), 좌우 16. 제목 body 14 ink, 부제 caption 12 mute. 값은 오른쪽 readout 13(Mono).
- **스위치**: 둥근 Material 스위치 대신 **사각 토글** 44 × 24dp(히트 48), 반경 2, 테두리 1dp `line2`, 손잡이 18 × 18 사각(반경 1). 끔: 손잡이 왼쪽 `mute`. 켬: 손잡이 오른쪽 `ink`, 트랙 테두리 `signal`. 이동 80ms linear + `lightImpact`.
- **드롭다운**: Material 밑줄 드롭다운 대신 오른쪽 값 텍스트 + `expand_more`. 탭하면 바텀시트(5.2 스타일, 반경 0)에 선택지 목록(행 48dp, 선택 항목 왼쪽에 2 × 16dp `signal` 막대).
- **슬라이더**(기본 렌즈 환산 화각 20–30mm): 5.3의 눈금자 슬라이더, 1mm마다 `selectionClick`, 값 표시 `26mm`.

섹션 구성 (기존 항목 + 새 항목 ★)
1. **렌즈 보정**: 기기 렌즈 정보(기종·모델 코드·보정 출처, 렌즈 목록은 칩 대신 Mono 표 형식 `초광각   13mm` 줄 목록), 화각별 사용 렌즈(Mono 표), 자동 감지 원본값(접기/펼치기, `expand_more` 회전 없이 아이콘 교체), 수동 보정 사용(스위치), 기본 렌즈 환산 화각(슬라이더, 수동 보정 꺼짐이면 38% 비활성).
2. **촬영 보조**: 3분할 그리드(스위치), ★프레임 라인 코너(스위치, 기본 켬), ★볼륨 키로 촬영(스위치, 기본 켬).
3. **피드백**: ★햅틱(스위치, 기본 켬), ★셔터음(스위치 — 11장 Q1에 따라 국내 빌드에서는 숨기거나 고정).
4. **저장**: 저장 해상도(원본 / 긴 변 4096 / 2048), JPEG 품질(80 / 92 / 98).
5. **정보**: 화각 안내(본문), 오픈소스 라이선스(서체 OFL 포함, `showLicensePage` — 테마는 위 규칙 적용), `포칼캠 0.2.0`.

### 5.6 공통: 다이얼로그·알림
- 다이얼로그: 배경 `surface1`, **반경 2**, 테두리 1dp `line`, 그림자 없음, 폭 = 화면 − 48dp. 제목 title 17, 본문 body 14 mute. 버튼은 오른쪽 정렬 텍스트 버튼(높이 48), 파괴적 동작만 `signal` 글씨.
- SnackBar 사용 안 함 → 화면 위쪽 32dp 정보 띠(`surface2`, caption) 1.5초.

---

## 6. 컴포넌트 치수 요약 (dp)

| 컴포넌트 | 보이는 크기 | 터치 영역 | 비고 |
|---|---|---|---|
| 상단 바 | 360 × 48 | — | |
| 상단 아이콘 버튼 | 아이콘 20 | 48 × 48 | 플래시는 72 × 48 |
| 뷰파인더 | 360 × 480 (3:4) | 전체(탭 초점, 좌우 스와이프) | |
| 프레임 코너 | 팔 18, 선 1.5, 안쪽 12 | — | |
| 초점 표시 | 64 × 64, 팔 12 | — | |
| 정보 스트립 | 360 × 32 | — | |
| 장수 카운터 박스 | 높이 20, 패딩 0/5 | — | |
| 화각 링 | 360 × 60 | 값마다 64 × 60 | 값 간격 64, 작은 눈금 12.8 |
| 인덱스 ▼ | 10 × 6 | — | |
| 필름 플레이트 | 216 × 40 | 216 × 48 | 반경 2 |
| 필름 이전/다음 | 아이콘 20 | 48 × 48 | |
| 셔터 | 링 74 / 원판 62 / 가공선 48 | 80 × 80 | 눌림 58 |
| 썸네일 | 48 × 48 | 56 × 56 | 반경 2 |
| 전후면 전환 | 아이콘 24 | 48 × 48 | |
| 필름 선택 시트 | 360 × 532 | — | 반경 0 |
| 밀착 썸네일 | 77.5 × 103.3 | 77.5 × 130(캡션 포함) | 4열, 간격 6 |
| 편집기 미리보기 | 360 × 288 | 길게 누르기 | |
| 탭 | 68.8 × 44 | 68.8 × 48 | 밑줄 28 × 2 |
| 눈금자 슬라이더 행 | 360 × 62 | 360 × 62 | 눈금자 328 × 24 |
| 사각 토글 | 44 × 24 | 48 × 48 | |
| 설정 행 | 높이 56 / 72 | 행 전체 | |

---

## 7. 햅틱·사운드

### 7.1 햅틱 (Flutter `HapticFeedback`)

| 순간 | 호출 | 안드로이드 실제 매핑* | 비고 |
|---|---|---|---|
| 화각 링이 값 칸을 지남 / 숫자 탭 | `HapticFeedback.selectionClick()` | `CLOCK_TICK` | 칸마다 1회, 최소 간격 40ms |
| 필름 이전/다음, 스와이프 전환, 시트에서 선택 | `selectionClick()` | `CLOCK_TICK` | |
| 편집 눈금 0.1칸 지남 | `selectionClick()` | `CLOCK_TICK` | 최소 간격 40ms |
| 편집 값이 0을 지남, 더블탭 초기화 | `HapticFeedback.lightImpact()` | `VIRTUAL_KEY` | "가운데 멈춤 칸" 느낌 |
| 셔터 누름 시작 (`onTapDown`) | `lightImpact()` | `VIRTUAL_KEY` | 반셔터 느낌 |
| **셔터 발사** (`onTapUp`, 볼륨 키) | `HapticFeedback.heavyImpact()` | `CONTEXT_CLICK` | 셔터음과 같은 프레임에 |
| 길게 눌러 편집기 열기 | `HapticFeedback.mediumImpact()` | `KEYBOARD_TAP` | |
| 토글(플래시·그리드·스위치), 초점 탭 | `lightImpact()` | `VIRTUAL_KEY` | |
| 저장 실패, 카메라 오류 | `HapticFeedback.vibrate()` | 기본 진동 | |

\* Flutter 엔진(`PlatformPlugin`)이 안드로이드 `View.performHapticFeedback` 상수로 바꾸는 값. 기기 설정에서 "터치 진동"이 꺼져 있으면 OS가 무시합니다. 기기마다 `CONTEXT_CLICK`이 약하게 느껴지면, 셔터만 네이티브 `VibrationEffect.createPredefined(EFFECT_HEAVY_CLICK)`(API 29+)을 기존 채널 `com.aac.focalcam/device`에 `haptic:shutter`로 추가하는 방법을 권장합니다(선택).
- 설정 "햅틱" 끔이면 위 호출을 모두 건너뜁니다(`FcHaptics` 래퍼 하나로 모으기).

### 7.2 사운드

| 순간 | 소리 | 구현 |
|---|---|---|
| 셔터 발사 | 기계식 셔터 "찰칵" | **안드로이드 `MediaActionSound.SHUTTER_CLICK`** — 기존 채널 `com.aac.focalcam/device`에 `playShutterSound` 메서드 추가(Kotlin 5줄, `MediaActionSound().load(SHUTTER_CLICK)`를 앱 시작 시 미리 로드). 시스템 소리라 **음원 라이선스 문제 없음**, 별도 패키지 불필요 |
| 초점 고정 | 없음 (선택: `MediaActionSound.FOCUS_COMPLETE`) | 기본 끔 |
| 다이얼·필름 전환 | 없음 (햅틱만) | 소리까지 내면 장난감 같아짐 |

- 타이밍: `onTapUp`에서 `takePicture()` **호출 직전**에 재생(실제 캡처 지연 때문에 완료 후 재생하면 늦게 느껴짐).
- 무음/진동 모드: OS 정책을 따릅니다. 국내 출시 시 셔터음 정책은 11장 Q1.
- 커스텀 음원을 원하면 CC0 음원 + `audioplayers`/`soundpool` 같은 새 패키지가 필요(지금은 권장하지 않음).

---

## 8. 모션

| 대상 | 길이 | 커브 | 비고 |
|---|---|---|---|
| 셔터 원판 눌림 / 복귀 | 40 / 60ms | linear | |
| 셔터 블랙아웃 | 60ms | 없음(표시→제거) | `disableAnimations`면 생략 |
| 화각 링 스냅 | 100ms | easeOut | |
| 초점 표시 등장 | 80ms | easeOut | 72→64dp |
| 필름 선택 시트 열기/닫기 | 120ms | linear | |
| 사각 토글 | 80ms | linear | |
| 화면 전환(편집기·설정·갤러리) | 120ms | linear | 오른쪽에서 밀려오는 단순 슬라이드, `PageRouteBuilder`로 통일 (Material 기본 줌/페이드 전환 사용 안 함) |
| 필름 이름·카운터·썸네일 변경 | 0ms | — | 즉시 교체 |

`MediaQuery.of(context).disableAnimations == true`이면 모든 길이를 0으로.

---

## 9. 접근성

### 9.1 대비
- 본문·라벨: `ink` 16.1:1, `mute` 6.6:1 (`bg`), `surface1` 위에서도 각각 14.9:1 / 6.1:1 → AA 충족.
- 신호색 `signal`: `bg` 위 6.8:1, `surface1` 위 6.3:1 → 글씨로 써도 AA.
- `dim`(3.5:1)은 큰 글씨 기준만 충족 → 각인·프레임 번호처럼 **정보가 다른 곳에도 있는 장식**에만 사용.
- 사진 위 글씨는 반드시 `readoutPlate`(검정 72%) 바탕 위에.
- 선택 상태는 색만으로 구분하지 않음: 화각은 크기·굵기 변화 + 인덱스 위치, 필름은 2dp 테두리 + 굵기, 탭은 밑줄 막대.

### 9.2 TalkBack 라벨 (`Semantics` / `tooltip`)

| 요소 | label | value / hint |
|---|---|---|
| 플래시 | `플래시` | `꺼짐` / `자동` / `켜짐`, hint `두 번 탭하여 변경` |
| 그리드 | `격자` | `켜짐`/`꺼짐` (`toggled`) |
| 필터 편집 | `필터 편집` | |
| 설정 | `설정` | |
| 뷰파인더 | `뷰파인더` | hint `두 번 탭하여 초점 맞추기, 좌우로 밀어 필름 바꾸기` |
| 정보 스트립 | (하나로 묶음) `35밀리미터, 광각 렌즈 1.5배, 크롭 1.47배` | `liveRegion: true` (화각 바뀔 때 읽어줌) |
| 장수 카운터 | `오늘 7장 촬영` | |
| 화각 링 | `화각` | value `35밀리미터`, `increasedValue: 50밀리미터`, `decreasedValue: 28밀리미터`, `onIncrease/onDecrease` → 볼륨 키·위아래 스와이프로 조절 (adjustable) |
| 필름 플레이트 | `필름 크롬` | hint `두 번 탭하여 필름 목록 열기, 길게 눌러 편집` |
| 필름 이전/다음 | `이전 필름` / `다음 필름` | |
| 셔터 | `촬영` (`button: true`) | 촬영 중 `enabled: false`, 저장 후 `announce('저장됨')` |
| 썸네일 | `최근 사진 보기` | 사진 없음 `최근 사진 없음` |
| 전후면 | `카메라 전환` | value `후면`/`전면` |
| 밀착 썸네일 | `02 크롬` | `selected: true`, hint `두 번 탭하여 선택, 길게 눌러 편집` |
| 눈금자 슬라이더 | `대비` | value `플러스 0.15`, adjustable (0.05 단위 증감) |
| 사각 토글 | 행 제목 | `toggled` |

- 장식 요소(`FOCALCAM` 각인, 눈금, 프레임 라인, 프레임 번호 단독)는 `ExcludeSemantics`.
- 탐색 순서: 상단 바 → 뷰파인더 → 정보 스트립 → 화각 링 → 필름 → 썸네일 → 셔터 → 전환. `Semantics(sortKey: OrdinalSortKey(n))`.

### 9.3 한 손 조작
- 엄지 도달 영역(오른손 기준 화면 아래쪽 약 280dp, y ≥ 520): 셔터·화각 링·필름 이전/다음·썸네일·전환 모두 포함.
- 화각 링은 링 어디를 끌어도 되므로 오른손 엄지로 오른쪽 끝(x 280–344)만 끌어도 전 범위 조작 가능.
- 위쪽 토글(플래시·그리드·편집·설정)은 자주 쓰지 않는 것만 배치. 필름 편집은 필름 플레이트 길게 누르기로 아래에서도 접근 가능.
- 볼륨 키 셔터로 화면을 안 보고도 촬영 가능.

### 9.4 기타
- 글자 크기 확대: 3.2장 규칙. 편집기·설정은 200%까지 줄바꿈으로 대응(라벨 폭 고정 금지).
- 색약: 신호색(주황)과 `ink`(흰색)는 명도 차이가 커서 적록색약에서도 구분됨. 크롭 경고는 색 + `저장 영역` 글자로 이중 표시.

---

## 10. 구현 매핑 (lib/)

| 파일 | 할 일 |
|---|---|
| `lib/main.dart` | `ThemeData`: `fontFamily: 'FcSans'`, `scaffoldBackgroundColor: FcColors.bg`, `colorScheme`을 토큰으로 직접 지정(seed 사용 안 함), `splashFactory: NoSplash.splashFactory`, `appBarTheme(elevation 0, scrolledUnderElevation 0, backgroundColor bg)`, `dialogTheme(shape: RoundedRectangleBorder(radius 2, side line))`, `pageTransitionsTheme`(8장). `SystemChrome.setSystemUIOverlayStyle` 상태바·내비바 `bg` |
| `lib/ui/theme/fc_tokens.dart` (신규) | `FcColors`, `FcText`(3.2 표), `FcSpace`, `FcHaptics`(설정 반영 래퍼) |
| `lib/ui/camera_screen.dart` | `build()`의 `Column` 순서를 5.1 표대로: `_topBar` → `_previewArea` → `InfoStrip` → `FocalRing` → `FilmPlate` → `ShutterDeck`. `_badge` 제거(정보 스트립으로). `_FocalChip`·`_PresetTile` 제거. `_focusPoint` 상자를 5.1 초점 표시로. 진행 표시(`_processing`)를 정보 스트립으로. 셔터에 블랙아웃 오버레이 상태 추가. 뷰파인더 `GestureDetector`에 `onHorizontalDragEnd`(필름 전환) 추가 |
| `lib/ui/widgets/focal_ring.dart` (신규) | 5.1-C. `CustomPainter`(눈금·숫자) + `GestureDetector(onHorizontalDrag*)`, `Semantics` adjustable |
| `lib/ui/widgets/film_plate.dart` (신규) | 5.1-D |
| `lib/ui/widgets/shutter_button.dart` (신규) | 5.1-E, 시퀀스·햅틱·사운드 호출 |
| `lib/ui/widgets/info_strip.dart` (신규) | 5.1-B, `ZoomPlan` 필드 사용 |
| `lib/ui/widgets/film_overlay.dart` | `FrameLinesPainter`: 프레임 코너·중앙 십자 추가, 그리드 0.75dp/38%, 크롭 색 `signal`, 바깥 가림 55%, `저장 영역` 라벨. 새 인자 `frameCorners`, `cropFactor` |
| `lib/ui/film_sheet.dart` (신규) | 5.2 밀착 시트 (`showModalBottomSheet` + `shape: RoundedRectangleBorder()` 반경 0, `backgroundColor surface1`, `barrierColor scrim`, `elevation 0`) |
| `lib/ui/widgets/ruler_slider.dart` (신규) | 5.3 눈금자 슬라이더 (편집기·설정 공용) |
| `lib/ui/editor_screen.dart` | `_slider`/`_hueSlider` → `RulerSlider`. 섹션 나열 → 5개 탭(`DefaultTabController`, 인디케이터 28×2 signal). 시작점 칩 줄 → 드롭다운. `모두 초기화` → 상단 바. SnackBar → 정보 띠 |
| `lib/ui/gallery_screen.dart` | 5.4 (상·하단 띠, 카운터 Mono, 데이터 각인 줄, 공유) |
| `lib/ui/settings_screen.dart` | 5.5 (섹션, 사각 토글, 드롭다운 시트, 새 항목) |
| `lib/core/focal.dart` | `focalBadgeText`는 남겨 두되 UI는 `ZoomPlan` 필드를 직접 사용 |
| `lib/data/app_state.dart` | 새 설정: `hapticsOn`(기본 true), `shutterSoundOn`, `frameCornersOn`(true), `volumeKeyShutter`(true). 오늘 장수: `shotsToday` + `shotsDate`(yyyy-MM-dd) — `addRecent`에서 날짜 비교 후 +1. 사진별 메타(Q4) |
| `android/.../MainActivity.kt` | 채널 메서드 `playShutterSound`(MediaActionSound), 선택 `haptic:shutter` |
| `pubspec.yaml` / `assets/fonts/` | 3.1 서체 등록 (파일은 `design/fonts/`에서 복사) |

---

## 11. 구현 전 확인할 것 (열린 질문)

1. **셔터음 끄기 허용 여부** — 국내에서는 카메라 촬영음 관련 표준(TTA) 권고 때문에 기본 카메라는 무음이 안 됩니다. 서드파티 앱 의무는 아니지만 국내 스토어 출시라면 **셔터음 끄기 옵션을 빼는 것**(항상 재생)을 권장합니다. 대표님 결정 필요.
2. **볼륨 키 셔터** — 일부 기기에서 볼륨 키 이벤트가 Flutter로 안 올 수 있음. 실기기 확인 후 안 되면 네이티브 `dispatchKeyEvent` 처리 필요.
3. **필름 선택 썸네일 내용** — 1순위: 같은 카메라 `Texture`를 11개 타일에 `FilmLook`으로 동시에 그리기(안드로이드에서 같은 textureId를 여러 위젯이 써도 되지만 저사양 기기 성능 확인 필요). 2순위: 최근 사진에 각 필름 적용(정지 이미지, 미리 계산해 캐시). 3순위: 내장 샘플 이미지. G가 성능 보고 결정.
4. **사진별 촬영 정보** — 갤러리 데이터 각인(화각·필름·시간)을 쓰려면 저장 시 화각·필름 이름을 남겨야 합니다. 제안: 파일 이름에 넣기(`FC_20261122_140301_35_chrome.jpg`) 또는 `recent`와 같은 키로 JSON 메타 저장. EXIF 쓰기는 지금 파이프라인(`image` 패키지)에서 가능하면 EXIF `FocalLengthIn35mmFilm`도 기록 권장.
5. **전면 카메라 화각** — 전면에서 화각 링을 비활성화(제안)할지, 크롭으로 35/50mm 정도를 지원할지.
6. **핀치 줌** — 컨셉상 "단렌즈를 고르는 카메라"라 핀치 줌은 넣지 않았습니다. 필요하면 화각 링 값 사이 연속 이동으로 할지 결정 필요.
7. **장수 카운터 기준** — "오늘 찍은 장수"로 제안. 대안: 롤 개념(36장마다 초기화) — 재미는 있지만 혼란 가능.
8. **기기 회전 시 계기 회전** — 화면은 세로 고정이므로 가로로 들고 찍을 때 아이콘·숫자만 90° 회전시킬지(2차 작업 제안).
9. **서체 용량** — Plex Sans KR 3개 굵기 ≈ 8.4MB. APK 크기 우선이면 2개 굵기로.

---

## 12. 에셋·출처

- 서체: IBM Plex Sans KR, IBM Plex Mono — SIL OFL 1.1, Google Fonts (`design/fonts/`에 원본과 라이선스).
- 목업 미리보기 사진: "Teakle Alley Baltimore" — Wikimedia Commons, 작성자 User:Eplack, **CC0 1.0 (퍼블릭 도메인)**. `https://commons.wikimedia.org/wiki/File:Teakle_Alley_Baltimore.jpg`. 필름 느낌은 `design/source/looks.py`로 근사(앱 파이프라인과 동일하지 않음, 목업용).
- 아이콘: 목업은 직접 그린 SVG 경로(`design/source/gen.py`). 앱 구현은 Material Symbols Sharp(Apache 2.0) 또는 같은 경로의 CustomPainter.
- 상표명·브랜드 표시 없음.

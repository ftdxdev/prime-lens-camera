# design/ — 포칼캠 디자인 산출물 (v1.0, 2026-11-22)

| 파일 | 내용 |
|---|---|
| `DESIGN_SPEC.md` | 디자인 스펙 (컨셉, 토큰, 서체, 화면별 레이아웃·상호작용, 햅틱·사운드, 치수, 접근성, lib/ 구현 매핑, 열린 질문) |
| `mockups/01_capture_main.png` | 촬영 메인 — 35mm · 크롬, 초점 표시 (1080×2400, 360×800dp @3x) |
| `mockups/02_film_select.png` | 필름 선택 밀착 시트 |
| `mockups/03_editor.png` | 필터 편집기 — 기본 탭, 눈금자 슬라이더 |
| `mockups/04_capture_75mm_crop.png` | 촬영 메인 — 75mm 최대 줌 한계로 크롭 프레임이 뜬 상태 · 하드 모노 |
| `fonts/` | IBM Plex Sans KR / IBM Plex Mono (Regular·Medium·SemiBold) + OFL 1.1 원문. 앱에 넣을 때 `assets/fonts/`로 복사 |
| `source/gen.py` | 목업 HTML 생성 스크립트 (헤드리스 Chrome으로 360×800 @3x 캡처). 아이콘 SVG 경로 포함 |
| `source/looks.py` | 목업용 필름 느낌 근사 (numpy/Pillow) |
| `source/img/teakle_alley_cc0.jpg` | 미리보기 사진 원본 — Wikimedia Commons "Teakle Alley Baltimore", User:Eplack, CC0 |

다시 렌더링: 스크립트 안의 경로(`/workspace/fc_design/...`)를 이 폴더 기준으로 바꾼 뒤
`python3 looks.py && python3 gen.py`, 그 다음
`google-chrome --headless=new --force-device-scale-factor=3 --window-size=360,800 --screenshot=out.png file://.../build/01_capture_main.html`.

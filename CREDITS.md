# CREDITS / 사용한 외부 자료

| 자료 | 파일 | 출처 · 라이선스 |
|---|---|---|
| 셔터음 | `assets/sounds/shutter.wav` | **직접 합성** (`tool/synth_shutter.py`, numpy). 외부 음원·샘플 사용 없음. 저작권은 AI App Company, 앱 번들 사용에 제한 없음. 피크 −14 dBFS로 정규화해 AOSP 기본 `camera_click.ogg`보다 50ms 창 RMS 기준 약 8 dB 작게(체감 약 55%) 만들었음 (비교 측정만 했고 AOSP 파일은 포함하지 않음). |
| 셔터음 (기본 카메라 크기) | `assets/sounds/shutter_kr.wav` | 위와 **같은 파형**을 피크 −6 dBFS(+8 dB, AOSP 기본 셔터음과 같은 크기)로 저장. 같은 스크립트(`tool/synth_shutter.py`), 직접 합성. v0.5.2부터 모든 지역에서 재생 음원으로 씀(강제 스트림 또는 벨소리 모드 효과음 스트림). |
| 서체 IBM Plex Sans KR | `assets/fonts/IBMPlexSansKR-{Regular,SemiBold}.ttf` | IBM Corp., SIL Open Font License 1.1 — `assets/fonts/OFL-IBMPlexSansKR.txt`. 원본 그대로(수정·서브셋 없음). |
| 서체 IBM Plex Mono | `assets/fonts/IBMPlexMono-{Regular,SemiBold}.ttf` | IBM Corp., SIL Open Font License 1.1 — `assets/fonts/OFL-IBMPlexMono.txt`. 원본 그대로. |
| 필름 선택 샘플 — 거리 | `assets/samples/street*.webp`, `assets/samples/editor_street.webp` | "Teakle Alley Baltimore", Elliott R. Plack — **CC0 1.0** — https://commons.wikimedia.org/wiki/File:Teakle_Alley_Baltimore.jpg |
| 필름 선택 샘플 — 풍경 | `assets/samples/landscape*.webp` | "Bear Lake, August 2024", AutumnNY — **CC0 1.0** — https://commons.wikimedia.org/wiki/File:Bear_Lake,_August_2024.jpg |
| 필름 선택 샘플 — 음식 | `assets/samples/food*.webp` | "Healthy Breakfast 1 (Unsplash)", Carissa Gan (carissagan) — **CC0 1.0** — https://commons.wikimedia.org/wiki/File:Healthy_Breakfast_1_(Unsplash).jpg |
| 필름 선택 샘플 — 사람 | `assets/samples/people*.webp` | "Vegetable Seller 3", Wilfredor — **CC0 1.0** — https://commons.wikimedia.org/wiki/File:Vegetable_Seller_3.jpg |
| 스크린샷·목업 미리보기 사진 | `design/source/img/teakle_alley_cc0.jpg` | Wikimedia Commons "Teakle Alley Baltimore", User:Eplack, CC0. 앱에는 포함하지 않음(스크린샷 생성용). |

샘플 사진 4장은 모두 Wikimedia Commons에서 **CC0 1.0 (퍼블릭 도메인 헌정)** 으로 공개된 것만 골랐습니다 (라이선스: https://creativecommons.org/publicdomain/zero/1.0/ , 파일 페이지 'Restrictions' 항목 없음 확인). 원본 1280px 판을 `design/samples_src/`에 두고(`sources.json`에 제목·작가·URL·라이선스 기록), `tool/render_samples.sh`가 3:4로 자르고 270×360으로 줄인 뒤 앱 현상 파이프라인으로 내장 필름 9종을 적용해 WebP로 저장합니다. CC0라 표기 의무는 없지만 앱의 오픈소스 라이선스 화면(`assets/samples/SOURCES.txt`)에도 출처를 적었습니다.

앱 아이콘·로고·스토어 대표 이미지(`design/brand/`)는 PR #1에서 들어온 자체 제작 브랜드 아트워크입니다(외부 자료 없음). 안드로이드 런처 아이콘(`mipmap-*/ic_launcher.png`)과 적응형 아이콘 전경·모노크롬(`mipmap-*/ic_launcher_{foreground,monochrome}.png`, `mipmap-anydpi-v26/ic_launcher.xml`)은 모두 `design/brand/app-icon.png`에서 만들었습니다(`tool/make_adaptive_icon.py`). 필름 필터 9종은 자체 파라미터(상표명 미사용)입니다.

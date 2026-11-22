# Play 스토어 그래픽

Play Console 메인 스토어 등록정보에 올리는 파일입니다. 다시 만들려면 저장소 루트에서:

```bash
python3 tool/build_store_graphics.py              # 아이콘·피처 + 있는 렌더로 스크린샷
python3 tool/build_store_graphics.py --screenshots  # flutter test screenshot_test 후 변환
```

| 파일 | 규격 | 출처 |
|---|---|---|
| `icon-512.png` | 512×512, 32비트 PNG (RGBA) | `design/brand/app-icon.png` (이미 512×512, 확대한 적 없음) |
| `feature-graphic-1024x500.png` | 1024×500, 24비트 PNG (알파 없음) | `design/brand/feature.png` + IBM Plex Sans KR 한국어 태그라인 |
| `screenshots/01_main_35mm_chrome.png` | 1080×2160, 24비트 PNG | 위젯 테스트 렌더 `screenshots/main_35mm_chrome_s26ultra.png` |
| `screenshots/02_film_select.png` | 동일 | `screenshots/film_select_sheet.png` |
| `screenshots/03_editor.png` | 동일 | `screenshots/editor_positive.png` |
| `screenshots/04_75mm_crop.png` | 동일 | `screenshots/main_75mm_hardmono_flip8_crop.png` |

스크린샷 원본은 설계 크기 1080×2400이라 Play 종횡비 제한(최대 2:1)을 넘습니다. 스크립트는 잘리지 않게 비율을 유지한 채 1080×2160 캔버스(`#0E0E0D` 앱 바디색)에 맞춥니다. 1080×1920이 필요하면 `--shot-height 1920`을 씁니다.

카메라 프리뷰는 실기기가 아니라 위젯 테스트의 샘플 사진입니다. 스토어에 올리기 전에는 **실기기 캡처로 바꾸는 것**을 권장합니다. 상표명(특정 필름·카메라 브랜드)은 쓰지 않습니다.

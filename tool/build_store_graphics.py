#!/usr/bin/env python3
"""Play 스토어 등록정보 그래픽 → store/graphics/.

산출물
- icon-512.png: 512×512 32비트 RGBA.
  원본은 design/brand/app-icon.png (이미 512×512, 런처 아이콘 소스).
  팔레트 PNG를 RGBA로만 바꾸고, 확대해서는 안 된다.
- feature-graphic-1024x500.png: 1024×500 24비트 RGB (알파 없음).
  design/brand/feature.png 워드마크·화각 눈금·아이콘을 쓰고,
  IBM Plex Sans KR로 한국어 태그라인을 넣는다.
- (선택) screenshots/*.png: 위젯 테스트로 렌더한 실제 UI를
  Play 규격(짧은 변 1080, 긴 변 ≤ 2160 = 종횡비 2:1, 24비트 RGB)으로 맞춤.

실행: python3 tool/build_store_graphics.py
      python3 tool/build_store_graphics.py --screenshots   # flutter test 후 변환
      python3 tool/build_store_graphics.py --from-existing # screenshots/ 에 있는 렌더를 변환

필요: Pillow. --screenshots 는 Flutter SDK.
상표명(특정 필름·카메라 브랜드)은 그래픽 문구에 쓰지 않는다.
"""
from __future__ import annotations

import argparse
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
BRAND = ROOT / 'design' / 'brand'
FONTS = ROOT / 'assets' / 'fonts'
OUT = ROOT / 'store' / 'graphics'
SHOT_SRC = ROOT / 'screenshots'
SHOT_OUT = OUT / 'screenshots'

# 브랜드 색 (design/brand + FcColors)
BG = (20, 20, 19)          # #141413, 아이콘·피처 그래픽 바탕
UI_BG = (14, 14, 13)       # #0E0E0D, 앱 바디 (스크린샷 레터박스)
CREAM = (241, 235, 214)    # #F1EBD6, 워드마크와 같은 크림
INK = (237, 234, 227)      # #EDEAE3, 본문 잉크
MUTE = (154, 150, 142)     # #9A968E
SIGNAL = (255, 106, 43)    # #FF6A2B (참고, 피처 원본 눈금은 그대로 둠)

TAGLINE_KO = '줌 대신 렌즈를 고르는 필름 카메라'
# 피처 그래픽에서 CAMERA 아래·화각 눈금 위 여백 (원본 실측)
TAGLINE_XY = (66, 252)

# Play 휴대전화 스크린샷: 한 변 320–3840, 종횡비 최대 2:1.
# 위젯 테스트 렌더는 설계 크기 1080×2400 (2.22:1)이라 그대로는 거부된다.
PLAY_SHOT_W = 1080
PLAY_SHOT_H = 2160  # 2:1. 1080×1920보다 레터박스가 적고, 설계 UI를 덜 줄인다.

# (store 파일명, screenshots/ 원본, 설명)
STORE_SHOTS = (
    ('01_main_35mm_chrome.png', 'main_35mm_chrome_s26ultra.png',
     '메인 촬영 화면, 35mm Story, 크롬'),
    ('02_film_select.png', 'film_select_sheet.png',
     '필름 선택 시트 (거리 샘플, 한국어)'),
    ('03_editor.png', 'editor_positive.png',
     '필터 편집기, 포지티브 시작점'),
    ('04_75mm_crop.png', 'main_75mm_hardmono_flip8_crop.png',
     '75mm Portrait, 저장 영역 크롭 프레임, 하드 모노'),
)


def _font(name: str, size: int) -> ImageFont.FreeTypeFont:
    path = FONTS / name
    if not path.is_file():
        raise SystemExit(f'font not found: {path}')
    return ImageFont.truetype(str(path), size)


def build_icon() -> Path:
    src = BRAND / 'app-icon.png'
    if not src.is_file():
        raise SystemExit(f'missing icon source: {src}')
    im = Image.open(src)
    if im.size[0] < 512 or im.size[1] < 512:
        raise SystemExit(
            f'{src} is {im.size}, expected at least 512×512 '
            '(do not upscale a smaller mipmap)'
        )
    # 원본이 이미 512×512이면 리사이즈하지 않는다. 더 크면 중앙 크롭 없이 LANCZOS로만 축소.
    if im.size != (512, 512):
        im = im.resize((512, 512), Image.Resampling.LANCZOS)
    rgba = im.convert('RGBA')
    out = OUT / 'icon-512.png'
    rgba.save(out, format='PNG', optimize=True)
    _assert_png(out, (512, 512), 'RGBA')
    return out


def build_feature() -> Path:
    src = BRAND / 'feature.png'
    if not src.is_file():
        raise SystemExit(f'missing feature source: {src}')
    im = Image.open(src).convert('RGB')
    if im.size != (1024, 500):
        raise SystemExit(f'{src} is {im.size}, expected 1024×500')
    draw = ImageDraw.Draw(im)
    font = _font('IBMPlexSansKR-Regular.ttf', 22)
    # 워드마크와 같은 왼쪽 기준선, CAMERA와 눈금 사이
    draw.text(TAGLINE_XY, TAGLINE_KO, font=font, fill=INK)
    out = OUT / 'feature-graphic-1024x500.png'
    im.save(out, format='PNG', optimize=True)
    _assert_png(out, (1024, 500), 'RGB')
    return out


def _assert_png(path: Path, size: tuple[int, int], mode: str) -> None:
    with Image.open(path) as im:
        if im.size != size:
            raise SystemExit(f'{path.name}: size {im.size}, expected {size}')
        if im.mode != mode:
            raise SystemExit(f'{path.name}: mode {im.mode}, expected {mode}')
        if im.format != 'PNG':
            raise SystemExit(f'{path.name}: format {im.format}, expected PNG')


def fit_screenshot(src: Path, dest: Path, width: int, height: int) -> None:
    """실제 UI 렌더를 Play 규격 캔버스에 비율 유지로 맞춘다 (잘리지 않게)."""
    im = Image.open(src).convert('RGBA')
    canvas = Image.new('RGB', (width, height), UI_BG)
    # 긴 화면(1080×2400)을 2:1 안에 넣으면 좌우에 좁은 여백이 생긴다.
    scale = min(width / im.width, height / im.height)
    nw, nh = int(round(im.width * scale)), int(round(im.height * scale))
    resized = im.resize((nw, nh), Image.Resampling.LANCZOS)
    if resized.mode == 'RGBA':
        bg = Image.new('RGB', resized.size, UI_BG)
        bg.paste(resized, mask=resized.split()[-1])
        resized = bg
    else:
        resized = resized.convert('RGB')
    x = (width - nw) // 2
    y = (height - nh) // 2
    canvas.paste(resized, (x, y))
    dest.parent.mkdir(parents=True, exist_ok=True)
    canvas.save(dest, format='PNG', optimize=True)
    _assert_png(dest, (width, height), 'RGB')


def run_flutter_screenshots() -> None:
    cmd = [
        'flutter', 'test', 'screenshot_test/screens_test.dart',
        '--name',
        r'카메라 화면 main_35mm_chrome_s26ultra'
        r'|필름 선택 시트 film_select_sheet$|'
        r'편집기$|'
        r'카메라 화면 main_75mm_hardmono_flip8_crop',
    ]
    print('running:', ' '.join(cmd), flush=True)
    subprocess.check_call(cmd, cwd=ROOT)


def build_screenshots(from_existing: bool, run_test: bool,
                      width: int, height: int) -> list[Path]:
    if run_test:
        run_flutter_screenshots()
    missing = [src for _, src, _ in STORE_SHOTS if not (SHOT_SRC / src).is_file()]
    if missing:
        if from_existing or not run_test:
            hint = 'run python3 tool/build_store_graphics.py --screenshots'
            raise SystemExit(
                'missing widget-test renders in screenshots/: '
                + ', '.join(missing)
                + f'\n{hint}'
            )
        raise SystemExit('flutter test did not write: ' + ', '.join(missing))
    SHOT_OUT.mkdir(parents=True, exist_ok=True)
    outs = []
    for dest_name, src_name, _ in STORE_SHOTS:
        dest = SHOT_OUT / dest_name
        fit_screenshot(SHOT_SRC / src_name, dest, width, height)
        outs.append(dest)
    return outs


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    p.add_argument('--screenshots', action='store_true',
                   help='flutter test screenshot_test 후 Play 규격으로 변환')
    p.add_argument('--from-existing', action='store_true',
                   help='이미 있는 screenshots/ 렌더만 변환 (테스트 생략)')
    p.add_argument('--shot-height', type=int, default=PLAY_SHOT_H,
                   help=f'스크린샷 높이 (기본 {PLAY_SHOT_H}, 1080×1920은 1920)')
    args = p.parse_args(argv)

    if args.shot_height < PLAY_SHOT_W or args.shot_height > PLAY_SHOT_W * 2:
        raise SystemExit(
            f'--shot-height must be {PLAY_SHOT_W}–{PLAY_SHOT_W * 2} (Play 2:1)'
        )

    OUT.mkdir(parents=True, exist_ok=True)
    icon = build_icon()
    feature = build_feature()
    print(f'wrote {icon.relative_to(ROOT)}  {Image.open(icon).size} {Image.open(icon).mode}')
    print(f'wrote {feature.relative_to(ROOT)}  {Image.open(feature).size} {Image.open(feature).mode}')

    want_shots = args.screenshots or args.from_existing
    # 기본 실행에서도 원본 렌더가 있으면 스크린샷을 만들어 둔다.
    have_src = all((SHOT_SRC / src).is_file() for _, src, _ in STORE_SHOTS)
    if want_shots or have_src:
        shots = build_screenshots(
            from_existing=args.from_existing or (have_src and not args.screenshots),
            run_test=args.screenshots,
            width=PLAY_SHOT_W,
            height=args.shot_height,
        )
        for s in shots:
            with Image.open(s) as im:
                print(f'wrote {s.relative_to(ROOT)}  {im.size} {im.mode}')
    else:
        print('skipping screenshots (no screenshots/ sources; pass --screenshots)')
    return 0


if __name__ == '__main__':
    sys.exit(main())

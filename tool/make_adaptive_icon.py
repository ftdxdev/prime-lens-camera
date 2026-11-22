#!/usr/bin/env python3
"""design/brand/app-icon.png → Android 적응형 아이콘 (API 26+).

- 배경: 단색 #141413 (원본 바탕색) → res/values/ic_launcher_background.xml
- 전경: 바탕색을 투명으로 바꾼(가장자리 알파 복원) 렌즈 마크를 108dp 캔버스 가운데
  안전 영역(지름 66dp) 안에 맞춤 → mipmap-*/ic_launcher_foreground.png
- 모노크롬(Android 13 테마 아이콘): 전경 알파만 쓴 흰색 → mipmap-*/ic_launcher_monochrome.png
실행: python3 tool/make_adaptive_icon.py  (numpy, Pillow)
"""
import numpy as np
from PIL import Image

SRC = 'design/brand/app-icon.png'
RES = 'android/app/src/main/res'
DENS = {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}
SAFE = 66 / 108  # 안전 영역 지름 비율
FILL = 0.94      # 마크 바운딩 박스가 안전 영역의 94%를 차지하게

src = np.array(Image.open(SRC).convert('RGBA')).astype(np.float64)
bg = src[4, 4, :3]
diff = np.abs(src[:, :, :3] - bg).max(axis=2)
alpha = np.clip(diff / 219.0, 0, 1)  # 크림·주황 모두 바탕과 최대 채널 차 ≈ 219
rgb = np.where(alpha[..., None] > 1e-3,
               bg + (src[:, :, :3] - bg) / np.maximum(alpha[..., None], 1e-3), 0)
fg = np.dstack([np.clip(rgb, 0, 255), alpha * 255]).astype(np.uint8)
fg_img = Image.fromarray(fg, 'RGBA')
ys, xs = np.where(alpha > 0.05)
x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
# 정사각 크롭 (마크 중심 기준)
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
half = max(x1 - x0, y1 - y0) / 2
box = (int(round(cx - half)), int(round(cy - half)), int(round(cx + half)), int(round(cy + half)))
mark = fg_img.crop(box)

mono = np.zeros_like(fg)
mono[..., :3] = 255
mono[..., 3] = fg[..., 3]
mono_mark = Image.fromarray(mono, 'RGBA').crop(box)

for name, k in DENS.items():
    size = int(round(108 * k))
    inner = int(round(size * SAFE * FILL))
    for m, fname in ((mark, 'ic_launcher_foreground.png'), (mono_mark, 'ic_launcher_monochrome.png')):
        canvas = Image.new('RGBA', (size, size), (0, 0, 0, 0))
        r = m.resize((inner, inner), Image.LANCZOS)
        off = (size - inner) // 2
        canvas.alpha_composite(r, (off, off))
        canvas.save(f'{RES}/mipmap-{name}/{fname}', optimize=True)
print('bg #%02X%02X%02X' % tuple(int(v) for v in bg))

#!/usr/bin/env bash
# 샘플 썸네일 재생성: Dart 로 앱 파이프라인 렌더 → ffmpeg(libwebp) 로 WebP 변환.
set -euo pipefail
cd "$(dirname "$0")/.."
rm -rf build/samples_png
dart run tool/render_samples.dart
mkdir -p assets/samples
rm -f assets/samples/*.webp
for f in build/samples_png/*.png; do
  n=$(basename "$f" .png)
  q=80; [[ $n == editor_* ]] && q=82
  ffmpeg -loglevel error -y -i "$f" -c:v libwebp -quality $q -compression_level 6 -preset photo "assets/samples/$n.webp"
done
du -ch assets/samples/*.webp | tail -1

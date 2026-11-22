// 필름 선택 시트용 샘플 썸네일을 앱의 현상 파이프라인 그대로 미리 렌더한다.
//
//   dart run tool/render_samples.dart   (그 다음 tool/render_samples.sh 가 WebP 로 변환)
//
// 입력: design/samples_src/{scene}.jpg (Wikimedia Commons CC0, CREDITS.md 참고)
// 출력: build/samples_png/{scene}.png          — 270×360 원본 (커스텀 필터 실시간 렌더용)
//       build/samples_png/{scene}_{film}.png   — 270×360, 내장 필름 9종 적용
//       build/samples_png/editor_{scene}.png   — 675×900 원본 (편집기 기본 샘플, street 만)
import 'dart:io';
import 'dart:typed_data';

import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:image/image.dart' as img;

const scenes = ['street', 'landscape', 'food', 'people'];
const thumbLongEdge = 360;
const editorLongEdge = 900;

img.Image toRgba(img.Image im) =>
    im.convert(format: img.Format.uint8, numChannels: 4, alpha: 255);

void main() {
  final out = Directory('build/samples_png')..createSync(recursive: true);
  for (final scene in scenes) {
    final src = img.decodeJpg(
      File('design/samples_src/$scene.jpg').readAsBytesSync(),
    )!;
    final crop = coverCrop34(img.bakeOrientation(src));
    final base = toRgba(limitLongEdge(crop, thumbLongEdge));
    final px = Uint8List.fromList(base.toUint8List());
    File('${out.path}/$scene.png').writeAsBytesSync(img.encodePng(base));
    for (final p in kBuiltInPresets) {
      final r = processPreviewRgba(px, base.width, base.height, p.params);
      final im = img.Image.fromBytes(
        width: base.width,
        height: base.height,
        bytes: r.buffer,
        numChannels: 4,
      );
      File('${out.path}/${scene}_${p.id}.png')
          .writeAsBytesSync(img.encodePng(im));
    }
    if (scene == 'street') {
      final ed = toRgba(limitLongEdge(crop, editorLongEdge));
      File('${out.path}/editor_$scene.png').writeAsBytesSync(img.encodePng(ed));
    }
    stdout.writeln('$scene ${base.width}x${base.height}');
  }
}

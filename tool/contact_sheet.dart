// 기본 프리셋을 실제 현상 파이프라인으로 샘플 이미지에 적용한 비교표 생성.
// 실행: dart run tool/contact_sheet.dart
import 'dart:io';

import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:image/image.dart' as img;

void main() {
  const w = 360, h = 270, cols = 3;
  final rows = (kBuiltInPresets.length / cols).ceil();
  final sheet = img.Image(
    width: w * cols,
    height: (h + 24) * rows,
    numChannels: 3,
  );
  img.fill(sheet, color: img.ColorRgb8(16, 16, 16));
  for (var i = 0; i < kBuiltInPresets.length; i++) {
    final p = kBuiltInPresets[i];
    final tile = applyFilm(generateSampleImage(width: w, height: h), p.params);
    final x = (i % cols) * w, y = (i ~/ cols) * (h + 24);
    img.compositeImage(sheet, tile, dstX: x, dstY: y);
    img.drawString(sheet, p.id, font: img.arial14, x: x + 6, y: y + h + 4);
  }
  File('screenshots/filters_contact_sheet.png')
      .writeAsBytesSync(img.encodePng(sheet));
  stdout.writeln('ok');
}

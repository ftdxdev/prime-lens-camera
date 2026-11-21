import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:focal_cam/core/film_params.dart';
import 'package:focal_cam/core/image_pipeline.dart';
import 'package:focal_cam/core/presets.dart';
import 'package:image/image.dart' as img;

img.Image solid(int w, int h, int r, int g, int b) {
  final im = img.Image(width: w, height: h, numChannels: 3);
  img.fill(im, color: img.ColorRgb8(r, g, b));
  return im;
}

void main() {
  test('톤 커브: 끝점 고정 + 단조 증가 (극단값 포함)', () {
    for (final s in [-1.0, 0.0, 1.0]) {
      for (final h in [-1.0, 0.0, 1.0]) {
        final lut = buildToneLut(FilmParams(shadows: s, highlights: h));
        expect(lut.first, closeTo(0, 1e-12));
        expect(lut.last, closeTo(1, 1e-12));
        for (var i = 1; i < lut.length; i++) {
          expect(lut[i], greaterThanOrEqualTo(lut[i - 1]));
        }
      }
    }
  });

  test('섀도 올리면 어두운 톤이 밝아진다', () {
    final lut = buildToneLut(const FilmParams(shadows: 0.8));
    expect(lut[200], greaterThan(200 / 1023));
  });

  test('중립 파라미터는 픽셀을 바꾸지 않는다', () {
    final im = generateSampleImage(width: 64, height: 48);
    final before = Uint8List.fromList(im.toUint8List());
    final out = applyFilm(im, FilmParams.neutral);
    expect(out.toUint8List(), before);
  });

  test('흑백 프리셋은 R=G=B', () {
    final im = generateSampleImage(width: 40, height: 30);
    final out = applyFilm(
      im,
      kBuiltInPresets
          .firstWhere((p) => p.id == 'mono')
          .params
          .copyWith(grain: 0),
    );
    for (final p in out) {
      expect(p.r, p.g);
      expect(p.g, p.b);
    }
  });

  test('비네팅은 모서리를 어둡게, 중앙은 유지', () {
    final out = applyFilm(
      solid(101, 101, 180, 180, 180),
      const FilmParams(vignette: 1),
    );
    expect(out.getPixel(50, 50).r, 180);
    expect(out.getPixel(0, 0).r, lessThan(100));
  });

  test('그레인은 결정적(seed 고정)이며 평균 밝기를 크게 바꾸지 않는다', () {
    final a = applyFilm(
      solid(80, 80, 128, 128, 128),
      const FilmParams(grain: 1),
      seed: 3,
    );
    final b = applyFilm(
      solid(80, 80, 128, 128, 128),
      const FilmParams(grain: 1),
      seed: 3,
    );
    expect(a.toUint8List(), b.toUint8List());
    var sum = 0;
    var differs = 0;
    for (final p in a) {
      sum += p.r.toInt();
      if (p.r != 128) differs++;
    }
    expect(sum / (80 * 80), closeTo(128, 6));
    expect(differs, greaterThan(1000));
  });

  test('processJpeg: 크롭 배율만큼 줄어들고 긴 변 제한 적용', () {
    final src = img.encodeJpg(generateSampleImage(width: 400, height: 300));
    final out = processJpeg(
      src,
      const ProcessOptions(params: FilmParams(contrast: 0.2), cropFactor: 2),
    );
    final dec = img.decodeJpg(out)!;
    expect(dec.width, 200);
    expect(dec.height, 150);

    final out2 = processJpeg(
      src,
      const ProcessOptions(params: FilmParams.neutral, maxLongEdge: 100),
    );
    final dec2 = img.decodeJpg(out2)!;
    expect(dec2.width, 100);
    expect(dec2.height, 75);
  });

  test('모든 내장 프리셋이 오류 없이 처리된다', () {
    for (final p in kBuiltInPresets) {
      final im = generateSampleImage(width: 48, height: 36);
      expect(() => applyFilm(im, p.params), returnsNormally, reason: p.id);
    }
  });

  test('프리셋 이름에 상표명이 없다', () {
    const banned = [
      'fuji',
      'velvia',
      'acros',
      'ricoh',
      'gr ',
      'provia',
      'astia',
    ];
    for (final p in kBuiltInPresets) {
      final t = '${p.name} ${p.description}'.toLowerCase();
      for (final b in banned) {
        expect(t.contains(b), isFalse, reason: '${p.id}: $b');
      }
    }
  });
}

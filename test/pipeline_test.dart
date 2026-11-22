import 'dart:math' as math;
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

  group('메모리 안전장치', () {
    test('디코드 배율: 저장 목표보다 작아지지 않는 한 최대로 축소', () {
      // 50MP → 긴 변 4096: 1/2 디코드(4080px, 2% 이내)면 충분
      expect(
        chooseDecodeScale(width: 8160, height: 6120, maxLongEdge: 4096),
        2,
      );
      // 12MP → 4096: 이미 작으므로 그대로
      expect(
        chooseDecodeScale(width: 4000, height: 3000, maxLongEdge: 4096),
        1,
      );
      // 크롭 2배면 가운데를 원본 해상도로 써야 하므로 축소하지 않음
      expect(
        chooseDecodeScale(
          width: 8160,
          height: 6120,
          cropFactor: 2,
          maxLongEdge: 4096,
        ),
        1,
      );
      // 원본 저장: 50MP 는 예산 안 → 1, 200MP 는 예산 초과 → 1/2
      expect(chooseDecodeScale(width: 8160, height: 6120), 1);
      expect(chooseDecodeScale(width: 16320, height: 12240), 2);
      // 예산은 원본 저장이어도 반드시 지킨다
      for (final (w, h) in [(16320, 12240), (12000, 9000), (24000, 18000)]) {
        final sc = chooseDecodeScale(width: w, height: h);
        expect(
          ((w + sc - 1) ~/ sc) * ((h + sc - 1) ~/ sc),
          lessThanOrEqualTo(kMaxDecodePixels),
        );
      }
    });

    Uint8List rotatedJpeg() {
      // 저장은 가로 800×600, EXIF 방향 6(90° 회전) → 보이는 모양은 세로 600×800
      final im = generateSampleImage(width: 800, height: 600);
      im.exif.imageIfd.orientation = 6;
      return Uint8List.fromList(img.encodeJpg(im, quality: 90));
    }

    test('축소 디코드 + 리사이즈 뒤 방향 보정: 세로 150×200, 방향 태그 제거', () {
      final out = processJpeg(
        rotatedJpeg(),
        const ProcessOptions(params: FilmParams(), maxLongEdge: 200),
      );
      final d = img.decodeJpg(out)!;
      expect((d.width, d.height), (150, 200));
      expect(d.exif.imageIfd.hasOrientation, isFalse);
    });

    test('원본 저장이어도 디코드 예산을 넘지 않는다', () {
      final out = processJpeg(
        rotatedJpeg(),
        const ProcessOptions(params: FilmParams(), maxDecodePixels: 10000),
      );
      final d = img.decodeJpg(out)!;
      expect(d.width * d.height, lessThanOrEqualTo(10000));
      expect(d.height, greaterThan(d.width)); // 방향 보정 유지
    });

    test('기본 옵션(4096)과 같은 결과: 작은 사진은 크기 그대로', () {
      final out = processJpeg(
        rotatedJpeg(),
        const ProcessOptions(params: FilmParams(), maxLongEdge: 4096),
      );
      final d = img.decodeJpg(out)!;
      expect((d.width, d.height), (600, 800));
    });

    test('현상 큐: 한 번에 하나씩, 순서대로', () async {
      final q = SerialQueue();
      final log = <String>[];
      var running = 0, maxRunning = 0;
      Future<int> job(int i) async {
        running++;
        maxRunning = math.max(maxRunning, running);
        log.add('start$i');
        await Future<void>.delayed(const Duration(milliseconds: 5));
        log.add('end$i');
        running--;
        return i;
      }

      final fs = [for (var i = 0; i < 3; i++) q.run(() => job(i))];
      expect(q.pending, 3);
      expect(await Future.wait(fs), [0, 1, 2]);
      expect(maxRunning, 1);
      expect(log, ['start0', 'end0', 'start1', 'end1', 'start2', 'end2']);
      expect(q.pending, 0);
      // 실패한 작업이 큐를 막지 않는다
      await expectLater(
        q.run(() async => throw StateError('x')),
        throwsStateError,
      );
      expect(await q.run(() async => 7), 7);
    });
  });
}

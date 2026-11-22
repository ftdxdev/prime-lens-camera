import 'dart:async';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'color_matrix.dart';
import 'film_params.dart';

/// 현상 한 장이 한 번에 디코드할 수 있는 최대 픽셀 수 (메모리 예산).
/// RGB 8bit 기준 약 156MB. 50MP 센서 원본은 그대로, 108·200MP 는 디코드 단계에서 1/2·1/4 로 줄인다.
const int kMaxDecodePixels = 52000000;

/// 디코드 축소 배율을 고를 때 허용하는 목표 대비 부족분 (4080px 도 '4096' 으로 본다).
const double kDecodeScaleSlack = 0.98;

/// 촬영 후 처리 옵션.
class ProcessOptions {
  final FilmParams params;
  final double cropFactor;
  final int? maxLongEdge;
  final int jpegQuality;
  final int seed;

  /// EXIF 에 기록할 촬영 정보 (ImageDescription / UserComment). null 이면 기록 안 함.
  final String? description;

  /// EXIF FocalLengthIn35mmFilm (mm).
  final int? focal35;

  /// 디코드 메모리 예산 (픽셀). 테스트에서 작게 줄여 확인.
  final int maxDecodePixels;
  const ProcessOptions({
    this.maxDecodePixels = kMaxDecodePixels,
    required this.params,
    this.cropFactor = 1,
    this.maxLongEdge,
    this.jpegQuality = 92,
    this.seed = 7,
    this.description,
    this.focal35,
  });
}

/// 원본 EXIF 를 유지하면서 방향·크기·썸네일을 결과에 맞게 고치고 촬영 정보를 쓴다.
img.ExifData buildExif(img.ExifData source, ProcessOptions o, int w, int h) {
  final exif = img.ExifData.from(source);
  exif.directories.remove('ifd1'); // 원본 썸네일 (크롭 전) 제거
  final ifd0 = exif.imageIfd;
  ifd0.data.remove(0x0112); // Orientation (이미 회전 반영)
  ifd0[0x0131] = img.IfdValueAscii('Prime Lens Camera');
  if (o.description != null) {
    ifd0[0x010E] = img.IfdValueAscii(o.description!);
  }
  final ex = exif.exifIfd;
  ex.data.remove(0xA002);
  ex.data.remove(0xA003);
  ex[0xA002] = img.IfdValueLong(w);
  ex[0xA003] = img.IfdValueLong(h);
  if (o.focal35 != null) ex[0xA405] = img.IfdValueShort(o.focal35!);
  if (o.description != null) {
    // UserComment: 8바이트 문자셋 머리 + ASCII 본문
    ex[0x9286] = img.IfdValueUndefined.list([
      ...'ASCII\u0000\u0000\u0000'.codeUnits,
      ...o.description!.codeUnits.map((c) => c < 128 ? c : 0x3F),
    ]);
  }
  return exif;
}

/// 톤 커브 LUT (입력 0..1을 [size] 단계로, 출력 0..1).
/// 하이라이트/섀도 조정은 양 끝점을 고정한 다항식으로 단조성을 유지한다.
Float64List buildToneLut(FilmParams p, {int size = 1024}) {
  final lut = Float64List(size);
  const k = 0.9; // |k| <= 1 이면 단조 증가 보장
  for (var i = 0; i < size; i++) {
    final x = i / (size - 1);
    final inv = 1 - x;
    var y = x + p.shadows * k * x * inv * inv + p.highlights * k * x * x * inv;
    lut[i] = y.clamp(0.0, 1.0);
  }
  return lut;
}

/// 결정적(seeded) 해시 노이즈 -1..1
double _hashNoise(int x, int y, int seed) {
  var h = x * 374761393 + y * 668265263 + seed * 2147483647;
  h = (h ^ (h >> 13)) * 1274126177;
  h = h ^ (h >> 16);
  return ((h & 0xFFFF) / 32767.5) - 1.0;
}

/// 휘도 그리드를 만들고 박스 블러(3회)로 저주파 성분을 얻는다 (클래리티용).
class _LumaGrid {
  final int gw, gh;
  final Float64List v;
  _LumaGrid(this.gw, this.gh, this.v);

  double sample(double fx, double fy) {
    final x = (fx * (gw - 1)).clamp(0.0, gw - 1.0);
    final y = (fy * (gh - 1)).clamp(0.0, gh - 1.0);
    final x0 = x.floor(), y0 = y.floor();
    final x1 = math.min(x0 + 1, gw - 1), y1 = math.min(y0 + 1, gh - 1);
    final tx = x - x0, ty = y - y0;
    final a = v[y0 * gw + x0], b = v[y0 * gw + x1];
    final c = v[y1 * gw + x0], d = v[y1 * gw + x1];
    return (a * (1 - tx) + b * tx) * (1 - ty) + (c * (1 - tx) + d * tx) * ty;
  }

  static _LumaGrid build(Uint8List px, int w, int h, int ch) {
    final gw = math.max(2, math.min(96, w ~/ 8));
    final gh = math.max(2, (gw * h / w).round());
    final acc = Float64List(gw * gh);
    final cnt = Int32List(gw * gh);
    final stepX = math.max(1, w ~/ (gw * 4));
    final stepY = math.max(1, h ~/ (gh * 4));
    for (var y = 0; y < h; y += stepY) {
      final gy = (y * gh ~/ h);
      for (var x = 0; x < w; x += stepX) {
        final i = (y * w + x) * ch;
        final l =
            (0.2126 * px[i] + 0.7152 * px[i + 1] + 0.0722 * px[i + 2]) / 255;
        final gi = gy * gw + (x * gw ~/ w);
        acc[gi] += l;
        cnt[gi]++;
      }
    }
    var g = Float64List(gw * gh);
    for (var i = 0; i < g.length; i++) {
      g[i] = cnt[i] == 0 ? 0.5 : acc[i] / cnt[i];
    }
    for (var pass = 0; pass < 3; pass++) {
      final t = Float64List(gw * gh);
      for (var y = 0; y < gh; y++) {
        for (var x = 0; x < gw; x++) {
          var s = 0.0;
          var n = 0;
          for (var dy = -1; dy <= 1; dy++) {
            for (var dx = -1; dx <= 1; dx++) {
              final xx = x + dx, yy = y + dy;
              if (xx < 0 || yy < 0 || xx >= gw || yy >= gh) continue;
              s += g[yy * gw + xx];
              n++;
            }
          }
          t[y * gw + x] = s / n;
        }
      }
      g = t;
    }
    return _LumaGrid(gw, gh, g);
  }
}

/// RGB(A) 8비트 버퍼에 필름 룩을 제자리(in-place) 적용.
/// [channels]는 3 또는 4.
void applyFilmToBuffer(
  Uint8List px,
  int w,
  int h,
  int channels,
  FilmParams p, {
  int seed = 7,
}) {
  final m = ColorMatrix.fromParams(p).m;
  final lut = buildToneLut(p);
  final lutMax = lut.length - 1;
  final clarity = p.clarity;
  final grid = clarity.abs() > 0.001
      ? _LumaGrid.build(px, w, h, channels)
      : null;
  final grainAmt = p.grain * 0.14;
  final grainCell = math.max(
    1.0,
    p.grainSize * math.max(w, h) / 2400.0,
  ); // 해상도에 비례한 입자 크기
  final vig = p.vignette;
  final cx = (w - 1) / 2, cy = (h - 1) / 2;
  final invDiag = 1 / math.sqrt(cx * cx + cy * cy + 1e-9);

  for (var y = 0; y < h; y++) {
    final fy = h > 1 ? y / (h - 1) : 0.5;
    final dy = (y - cy);
    final gy = y / grainCell;
    final gy0 = gy.floor();
    final ty = gy - gy0;
    for (var x = 0; x < w; x++) {
      final i = (y * w + x) * channels;
      final r0 = px[i] / 255, g0 = px[i + 1] / 255, b0 = px[i + 2] / 255;

      var r = m[0] * r0 + m[1] * g0 + m[2] * b0 + m[4];
      var g = m[5] * r0 + m[6] * g0 + m[7] * b0 + m[9];
      var b = m[10] * r0 + m[11] * g0 + m[12] * b0 + m[14];

      r = lut[(r.clamp(0.0, 1.0) * lutMax).round()];
      g = lut[(g.clamp(0.0, 1.0) * lutMax).round()];
      b = lut[(b.clamp(0.0, 1.0) * lutMax).round()];

      if (grid != null) {
        final lSrc = 0.2126 * r0 + 0.7152 * g0 + 0.0722 * b0;
        final fx = w > 1 ? x / (w - 1) : 0.5;
        final detail = (lSrc - grid.sample(fx, fy)) * clarity * 0.9;
        r += detail;
        g += detail;
        b += detail;
      }

      if (grainAmt > 0) {
        final gx = x / grainCell;
        final gx0 = gx.floor();
        final tx = gx - gx0;
        final n00 = _hashNoise(gx0, gy0, seed);
        final n10 = _hashNoise(gx0 + 1, gy0, seed);
        final n01 = _hashNoise(gx0, gy0 + 1, seed);
        final n11 = _hashNoise(gx0 + 1, gy0 + 1, seed);
        final n =
            (n00 * (1 - tx) + n10 * tx) * (1 - ty) +
            (n01 * (1 - tx) + n11 * tx) * ty;
        final l = (0.2126 * r + 0.7152 * g + 0.0722 * b).clamp(0.0, 1.0);
        final weight = 0.35 + 2.6 * l * (1 - l); // 중간톤에서 강하게
        final d = n * grainAmt * weight;
        r += d;
        g += d;
        b += d;
      }

      if (vig > 0) {
        final dx = (x - cx);
        final rr = math.sqrt(dx * dx + dy * dy) * invDiag; // 0 중심 .. 1 모서리
        final t = ((rr - 0.35) / 0.65).clamp(0.0, 1.0);
        final s = t * t * (3 - 2 * t);
        final f = 1 - vig * 0.65 * s;
        r *= f;
        g *= f;
        b *= f;
      }

      px[i] = (r.clamp(0.0, 1.0) * 255).round();
      px[i + 1] = (g.clamp(0.0, 1.0) * 255).round();
      px[i + 2] = (b.clamp(0.0, 1.0) * 255).round();
    }
  }
}

/// image 패키지 이미지(uint8 RGB/RGBA)에 적용.
img.Image applyFilm(img.Image src, FilmParams p, {int seed = 7}) {
  var im = src;
  if (im.format != img.Format.uint8 || im.numChannels < 3 || im.hasPalette) {
    im = im.convert(format: img.Format.uint8, numChannels: 3);
  }
  applyFilmToBuffer(
    im.toUint8List(),
    im.width,
    im.height,
    im.numChannels,
    p,
    seed: seed,
  );
  return im;
}

/// 중앙 크롭 (cropFactor 배 만큼 좁힌다).
img.Image centerCrop(img.Image im, double cropFactor) {
  if (cropFactor <= 1.001) return im;
  final w = (im.width / cropFactor).round();
  final h = (im.height / cropFactor).round();
  return img.copyCrop(
    im,
    x: (im.width - w) ~/ 2,
    y: (im.height - h) ~/ 2,
    width: w,
    height: h,
  );
}

/// 가운데를 3:4 세로로 잘라낸다 (cover). 필름 시트 썸네일·샘플 렌더 공용.
img.Image coverCrop34(img.Image im) {
  const target = 3 / 4;
  final ar = im.width / im.height;
  if (ar > target) {
    final w = (im.height * target).round();
    return img.copyCrop(
      im,
      x: (im.width - w) ~/ 2,
      y: 0,
      width: w,
      height: im.height,
    );
  } else if (ar < target) {
    final h = (im.width / target).round();
    return img.copyCrop(
      im,
      x: 0,
      y: (im.height - h) ~/ 2,
      width: im.width,
      height: h,
    );
  }
  return im;
}

img.Image limitLongEdge(img.Image im, int? maxLongEdge) {
  if (maxLongEdge == null) return im;
  final long = math.max(im.width, im.height);
  if (long <= maxLongEdge) return im;
  final s = maxLongEdge / long;
  return img.copyResize(
    im,
    width: (im.width * s).round(),
    height: (im.height * s).round(),
    interpolation: img.Interpolation.average,
  );
}

/// JPEG 디코드 축소 배율(1·2·4·8) 선택.
/// - 저장 목표(크롭 후 긴 변 [maxLongEdge])보다 작아지지 않는 한 가장 크게 줄여 디코드한다
///   (DCT 단계 축소라 빠르고 메모리가 배율²만큼 준다).
/// - 원본 저장([maxLongEdge] null)이어도 [maxDecodePixels] 를 넘으면 넘지 않을 때까지 줄인다.
int chooseDecodeScale({
  required int width,
  required int height,
  double cropFactor = 1,
  int? maxLongEdge,
  int maxDecodePixels = kMaxDecodePixels,
}) {
  var scale = 1;
  final long = math.max(width, height) / math.max(1.0, cropFactor);
  if (maxLongEdge != null) {
    for (final s in const [2, 4, 8]) {
      if (long / s >= maxLongEdge * kDecodeScaleSlack) {
        scale = s;
      } else {
        break;
      }
    }
  }
  int px(int s) => ((width + s - 1) ~/ s) * ((height + s - 1) ~/ s);
  while (scale < 8 && maxDecodePixels > 0 && px(scale) > maxDecodePixels) {
    scale *= 2;
  }
  return scale;
}

/// 헤더만 읽어 크기 확인 (픽셀 디코드 없음). 모르면 null.
(int, int)? probeImageSize(Uint8List bytes) {
  try {
    final info = img.findDecoderForData(bytes)?.startDecode(bytes);
    if (info == null || info.width <= 0 || info.height <= 0) return null;
    return (info.width, info.height);
  } catch (_) {
    return null;
  }
}

/// 메모리 예산 안에서 디코드: JPEG 은 [chooseDecodeScale] 배율로 축소 디코드.
img.Image decodeWithinBudget(Uint8List bytes, ProcessOptions o) {
  final size = probeImageSize(bytes);
  final isJpeg = bytes.length > 2 && bytes[0] == 0xFF && bytes[1] == 0xD8;
  if (size != null && isJpeg) {
    final scale = chooseDecodeScale(
      width: size.$1,
      height: size.$2,
      cropFactor: o.cropFactor,
      maxLongEdge: o.maxLongEdge,
      maxDecodePixels: o.maxDecodePixels,
    );
    final im = img.JpegDecoder(scale: scale, maxPixels: 0).decode(bytes);
    if (im == null) throw const FormatException('이미지를 읽을 수 없어요');
    return im;
  }
  if (size != null &&
      o.maxDecodePixels > 0 &&
      size.$1 * size.$2 > o.maxDecodePixels * 4) {
    // JPEG 이 아닌데 지나치게 큼 (축소 디코드 불가) → 앱이 죽기 전에 거절
    throw StateError('image too large: ${size.$1}x${size.$2}');
  }
  final im = img.decodeImage(bytes);
  if (im == null) throw const FormatException('이미지를 읽을 수 없어요');
  return im;
}

/// 전체 파이프라인: (축소) 디코드 → 크롭 → 리사이즈 → 방향 보정 → 필름 룩 → JPEG.
/// 방향 보정(회전 복사)을 줄인 뒤에 해서 큰 사본이 생기지 않게 한다.
/// 아이솔레이트에서 호출하도록 설계 (순수 Dart).
Uint8List processJpeg(Uint8List bytes, ProcessOptions o) {
  var im = decodeWithinBudget(bytes, o);
  final srcExif = img.ExifData.from(im.exif);
  final orientation = im.exif.imageIfd.hasOrientation
      ? im.exif.imageIfd.orientation ?? 1
      : 1;
  im = centerCrop(im, o.cropFactor);
  im = limitLongEdge(im, o.maxLongEdge);
  if (orientation != 1) {
    im.exif = img.ExifData.from(srcExif);
    im = img.bakeOrientation(im);
  }
  im = applyFilm(im, o.params, seed: o.seed);
  im.exif = buildExif(srcExif, o, im.width, im.height);
  return img.encodeJpg(im, quality: o.jpegQuality);
}

/// 편집기 미리보기용: 작은 RGBA 버퍼에서 바로 처리.
Uint8List processPreviewRgba(Uint8List rgba, int w, int h, FilmParams p) {
  final copy = Uint8List.fromList(rgba);
  applyFilmToBuffer(copy, w, h, 4, p);
  return copy;
}

/// 사진이 없을 때 편집기에서 쓰는 합성 샘플 이미지 (하늘/피부/식물/회색 램프).
img.Image generateSampleImage({int width = 720, int height = 540}) {
  final im = img.Image(width: width, height: height, numChannels: 3);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final fy = y / height, fx = x / width;
      int r, g, b;
      if (fy < 0.45) {
        // 하늘 그라데이션
        final t = fy / 0.45;
        r = (70 + 140 * t).round();
        g = (130 + 90 * t).round();
        b = (210 + 30 * t).round();
        // 해 (하이라이트)
        final dx = fx - 0.8, dy = fy - 0.15;
        final d = math.sqrt(dx * dx + dy * dy);
        if (d < 0.08) {
          final k = 1 - d / 0.08;
          r = (r + (255 - r) * k).round();
          g = (g + (250 - g) * k).round();
          b = (b + (235 - b) * k).round();
        }
      } else if (fy < 0.75) {
        // 색 패치: 피부, 빨강, 노랑, 초록, 청록, 파랑
        const patches = [
          [224, 172, 140],
          [190, 50, 45],
          [235, 200, 60],
          [70, 140, 60],
          [40, 150, 160],
          [45, 70, 160],
        ];
        final c = patches[(fx * patches.length).floor().clamp(0, 5)];
        final shade = 0.75 + 0.25 * (1 - (fy - 0.45) / 0.3);
        r = (c[0] * shade).round();
        g = (c[1] * shade).round();
        b = (c[2] * shade).round();
      } else {
        // 회색 램프 (섀도→하이라이트)
        final v = (fx * 255).round();
        r = g = b = v;
      }
      im.setPixelRgb(x, y, r.clamp(0, 255), g.clamp(0, 255), b.clamp(0, 255));
    }
  }
  return im;
}

// ---- 아이솔레이트 진입점 ----
// 주의: 위젯 State 의 async 메서드 안에서 Isolate.run 클로저를 만들면 `this`(전송 불가)가
// 캡처될 수 있으므로, 인자만 캡처하는 최상위 함수로 감싼다.

/// 작업을 한 번에 하나씩 실행 (연사해도 큰 디코드가 동시에 겹치지 않게).
class SerialQueue {
  Future<void> _tail = Future<void>.value();
  int _pending = 0;

  /// 대기·실행 중인 작업 수.
  int get pending => _pending;

  Future<T> run<T>(Future<T> Function() job) {
    _pending++;
    final c = Completer<T>();
    _tail = _tail.then((_) async {
      try {
        c.complete(await job());
      } catch (e, st) {
        c.completeError(e, st);
      } finally {
        _pending--;
      }
    });
    return c.future;
  }
}

/// 촬영본 현상 큐 (앱 전체 1개).
final SerialQueue developQueue = SerialQueue();

/// 현상: 큐에서 차례로, 원본 바이트는 복사 없이(TransferableTypedData) 아이솔레이트로 넘긴다.
Future<Uint8List> processJpegInIsolate(Uint8List bytes, ProcessOptions o) =>
    developQueue.run(() {
      final t = TransferableTypedData.fromList([bytes]);
      return Isolate.run(() => processJpeg(t.materialize().asUint8List(), o));
    });

Future<Uint8List> processPreviewInIsolate(
  Uint8List rgba,
  int w,
  int h,
  FilmParams p,
) => Isolate.run(() => processPreviewRgba(rgba, w, h, p));

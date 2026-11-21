// 사진 → 작은 RGBA 버퍼 로드, 필름별 썸네일 캐시 (필름 선택 시트, 편집기 공용).
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import '../core/image_pipeline.dart';
import '../core/presets.dart';

class Rgba {
  final Uint8List px;
  final int w, h;
  const Rgba(this.px, this.w, this.h);
}

/// [bytes] 가 null 이면 내장 샘플 이미지. [longEdge] 로 줄이고, [portrait34] 면 3:4 세로로 가운데 자른다.
Rgba loadRgba(Uint8List? bytes, {int longEdge = 900, bool portrait34 = false}) {
  img.Image im;
  if (bytes == null) {
    im = generateSampleImage();
  } else {
    final d = img.decodeImage(bytes);
    if (d == null) throw const FormatException('decode');
    im = d.exif.imageIfd.hasOrientation && d.exif.imageIfd.orientation != 1
        ? img.bakeOrientation(d)
        : d;
  }
  if (portrait34) {
    // cover 3:4
    final target = 3 / 4;
    final ar = im.width / im.height;
    if (ar > target) {
      final w = (im.height * target).round();
      im = img.copyCrop(
        im,
        x: (im.width - w) ~/ 2,
        y: 0,
        width: w,
        height: im.height,
      );
    } else if (ar < target) {
      final h = (im.width / target).round();
      im = img.copyCrop(
        im,
        x: 0,
        y: (im.height - h) ~/ 2,
        width: im.width,
        height: h,
      );
    }
  }
  im = limitLongEdge(im, longEdge);
  im = im.convert(format: img.Format.uint8, numChannels: 4, alpha: 255);
  return Rgba(Uint8List.fromList(im.toUint8List()), im.width, im.height);
}

Future<Rgba> loadRgbaInIsolate(
  Uint8List? bytes, {
  int longEdge = 900,
  bool portrait34 = false,
}) => Isolate.run(
  () => loadRgba(bytes, longEdge: longEdge, portrait34: portrait34),
);

Future<ui.Image> rgbaToImage(Uint8List px, int w, int h) {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

/// 필름 선택 시트 썸네일: 최근 사진(없으면 샘플)을 줄여 필름별로 현상해 캐시.
/// 실시간 11분할 프리뷰 대신 정지 이미지 (G 결정, 스펙 11장 Q3 2·3순위).
class ThumbCache extends ChangeNotifier {
  ThumbCache._();
  static final ThumbCache instance = ThumbCache._();

  /// 테스트용 별도 인스턴스.
  @visibleForTesting
  ThumbCache.test();

  String? _sourceKey;
  Rgba? _base;
  Future<void>? _baseLoading;
  final Map<String, ui.Image> _images = {};
  final Set<String> _pending = {};
  bool _working = false;

  /// 테스트·스크린샷용: 이 버퍼를 원본으로 쓴다.
  Rgba? demoSource;

  static String _key(Preset p) => '${p.id}|${p.params.hashCode}';

  ui.Image? imageFor(Preset p) => _images[_key(p)];

  bool get hasSource => _base != null;

  /// [recentPath] 가 바뀌면 캐시를 비우고 다시 만든다.
  Future<void> ensure(String? recentPath, List<Preset> presets) async {
    final key = demoSource != null ? 'demo' : (recentPath ?? 'sample');
    if (key != _sourceKey) {
      _sourceKey = key;
      _base = null;
      _images.clear();
      _baseLoading = _loadBase(key, recentPath);
    }
    await _baseLoading;
    for (final p in presets) {
      final k = _key(p);
      if (!_images.containsKey(k)) _pending.add(k);
    }
    await _drain(presets);
  }

  Future<void> _loadBase(String key, String? path) async {
    Rgba b;
    if (demoSource != null) {
      b = demoSource!;
    } else {
      Uint8List? bytes;
      if (path != null) {
        try {
          bytes = await File(path).readAsBytes();
        } catch (_) {}
      }
      try {
        b = await loadRgbaInIsolate(bytes, longEdge: 280, portrait34: true);
      } catch (_) {
        b = await loadRgbaInIsolate(null, longEdge: 280, portrait34: true);
      }
    }
    if (_sourceKey == key) _base = b;
  }

  Future<void> _drain(List<Preset> presets) async {
    if (_working) return;
    _working = true;
    try {
      while (_pending.isNotEmpty) {
        final b = _base;
        if (b == null) break;
        final k = _pending.first;
        _pending.remove(k);
        final p = presets.where((e) => _key(e) == k).firstOrNull;
        if (p == null) continue;
        final out = await processPreviewInIsolate(b.px, b.w, b.h, p.params);
        _images[k] = await rgbaToImage(out, b.w, b.h);
        notifyListeners();
      }
    } finally {
      _working = false;
    }
  }

  /// 테스트용 초기화.
  @visibleForTesting
  void reset() {
    _sourceKey = null;
    _base = null;
    _baseLoading = null;
    _images.clear();
    _pending.clear();
    demoSource = null;
  }

  /// 원본 버퍼에서 바로 계산 (동기, 테스트·스크린샷용).
  @visibleForTesting
  Future<void> renderSync(List<Preset> presets) async {
    final b = demoSource ?? loadRgba(null, longEdge: 280, portrait34: true);
    _sourceKey = demoSource != null ? 'demo' : 'sample';
    _base = b;
    _baseLoading = Future.value();
    for (final p in presets) {
      final out = processPreviewRgba(b.px, b.w, b.h, p.params);
      _images[_key(p)] = await rgbaToImage(out, b.w, b.h);
    }
    notifyListeners();
  }
}

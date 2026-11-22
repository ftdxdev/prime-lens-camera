// 사진 → 작은 RGBA 버퍼 로드, 필름별 썸네일 캐시 (필름 선택 시트, 편집기 공용).
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import '../core/image_pipeline.dart';
import '../core/presets.dart';
import 'samples.dart';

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
  if (portrait34) im = coverCrop34(im);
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

/// 필름 선택 시트 썸네일: 샘플 장면 원본 또는 최근 사진을 줄여 필름별로 현상해 캐시.
/// (내장 필름 × 샘플 장면은 미리 렌더한 에셋을 쓰고, 여기서는 커스텀·내 사진만.)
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
  final Map<String, Preset> _want = {};
  bool _working = false;

  /// 테스트·스크린샷용: 이 버퍼를 원본으로 쓴다.
  Rgba? demoSource;

  static String _key(Preset p) => '${p.id}|${p.params.hashCode}';

  ui.Image? imageFor(Preset p) => _images[_key(p)];

  bool get hasSource => _base != null;

  /// 지금 원본 키: `asset:street`, 최근 사진 경로, `sample`, `demo`.
  String? get sourceKey => _sourceKey;

  static String keyFor(
    SampleScene scene,
    String? recentPath, {
    bool demo = false,
  }) {
    if (scene.isSample) return 'asset:${scene.name}';
    if (demo) return 'demo';
    return recentPath ?? 'sample';
  }

  /// 원본(장면 또는 [recentPath])이 바뀌면 캐시를 비우고 다시 만든다.
  /// 샘플 장면이면 [presets] 에는 미리 렌더가 없는 것(커스텀)만 넘기면 된다.
  Future<void> ensure(
    String? recentPath,
    List<Preset> presets, {
    SampleScene scene = SampleScene.mine,
  }) async {
    final key = keyFor(scene, recentPath, demo: demoSource != null);
    if (key != _sourceKey) {
      _sourceKey = key;
      _base = null;
      _images.clear();
      _pending.clear();
      _baseLoading = _loadBase(key, scene, recentPath);
    }
    await _baseLoading;
    if (_sourceKey != key) return;
    for (final p in presets) {
      final k = _key(p);
      _want[k] = p;
      if (!_images.containsKey(k)) _pending.add(k);
    }
    await _drain();
  }

  Future<void> _loadBase(String key, SampleScene scene, String? path) async {
    Rgba b;
    if (scene.isSample) {
      try {
        final data = await rootBundle.load(scene.baseAsset);
        b = await loadRgbaInIsolate(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          longEdge: kSampleThumbH,
          portrait34: true,
        );
      } catch (_) {
        b = await loadRgbaInIsolate(null, longEdge: 280, portrait34: true);
      }
    } else if (demoSource != null) {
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

  Future<void> _drain() async {
    if (_working) return;
    _working = true;
    try {
      while (_pending.isNotEmpty) {
        final b = _base;
        if (b == null) break;
        final k = _pending.first;
        _pending.remove(k);
        final p = _want[k];
        if (p == null) continue;
        final out = await processPreviewInIsolate(b.px, b.w, b.h, p.params);
        if (!identical(b, _base)) continue; // 원본이 바뀜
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
    _want.clear();
    demoSource = null;
  }

  /// 원본 버퍼에서 바로 계산 (동기, 테스트·스크린샷용).
  @visibleForTesting
  Future<void> renderSync(
    List<Preset> presets, {
    SampleScene scene = SampleScene.mine,
    Rgba? base,
  }) async {
    final b =
        base ?? demoSource ?? loadRgba(null, longEdge: 280, portrait34: true);
    _sourceKey = keyFor(scene, null, demo: demoSource != null);
    _base = b;
    _baseLoading = Future.value();
    for (final p in presets) {
      final out = processPreviewRgba(b.px, b.w, b.h, p.params);
      _images[_key(p)] = await rgbaToImage(out, b.w, b.h);
    }
    notifyListeners();
  }
}

import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/film_params.dart';
import '../core/image_pipeline.dart';
import '../core/presets.dart';
import '../data/app_state.dart';

class _Rgba {
  final Uint8List px;
  final int w, h;
  const _Rgba(this.px, this.w, this.h);
}

_Rgba _loadRgba(Uint8List? bytes) {
  img.Image im;
  if (bytes == null) {
    im = generateSampleImage();
  } else {
    final d = img.decodeImage(bytes);
    if (d == null) throw const FormatException('decode');
    im = d.exif.imageIfd.hasOrientation && d.exif.imageIfd.orientation != 1
        ? img.bakeOrientation(d)
        : d;
    im = limitLongEdge(im, 900);
  }
  im = im.convert(format: img.Format.uint8, numChannels: 4, alpha: 255);
  return _Rgba(Uint8List.fromList(im.toUint8List()), im.width, im.height);
}

Future<_Rgba> _loadRgbaInIsolate(Uint8List? bytes) =>
    Isolate.run(() => _loadRgba(bytes));

Future<ui.Image> _toUiImage(Uint8List px, int w, int h) {
  final c = Completer<ui.Image>();
  ui.decodeImageFromPixels(px, w, h, ui.PixelFormat.rgba8888, c.complete);
  return c.future;
}

/// 프리셋 편집기: 슬라이더 + 실제 현상 파이프라인으로 그린 미리보기.
class EditorScreen extends StatefulWidget {
  final AppState state;
  final Preset initial;
  const EditorScreen({super.key, required this.state, required this.initial});

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late FilmParams _p = widget.initial.params;
  late final TextEditingController _name = TextEditingController(
      text: widget.initial.builtIn ? '내 ${widget.initial.name}' : widget.initial.name);
  _Rgba? _src;
  ui.Image? _original;
  ui.Image? _rendered;
  bool _rendering = false;
  bool _dirty = false;
  bool _showOriginal = false;
  String _sourceLabel = '';

  @override
  void initState() {
    super.initState();
    final last = widget.state.recent.isNotEmpty ? widget.state.recent.first : null;
    _loadSource(last == null ? null : File(last), last == null ? '샘플 이미지' : '최근 사진');
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadSource(File? f, String label) async {
    try {
      final bytes = f == null ? null : await f.readAsBytes();
      final src = await _loadRgbaInIsolate(bytes);
      final orig = await _toUiImage(src.px, src.w, src.h);
      if (!mounted) return;
      setState(() {
        _src = src;
        _original = orig;
        _sourceLabel = label;
      });
      _render();
    } catch (e, st) {
      debugPrint('editor source load failed: $e\n$st');
      if (f != null) {
        _loadSource(null, '샘플 이미지');
      }
    }
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x != null) _loadSource(File(x.path), '선택한 사진');
  }

  Future<void> _render() async {
    final src = _src;
    if (src == null) return;
    if (_rendering) {
      _dirty = true;
      return;
    }
    _rendering = true;
    do {
      _dirty = false;
      final p = _p;
      final out = await processPreviewInIsolate(src.px, src.w, src.h, p);
      final im = await _toUiImage(out, src.w, src.h);
      if (!mounted) return;
      setState(() => _rendered = im);
    } while (_dirty);
    _rendering = false;
  }

  void _set(FilmParams p) {
    setState(() => _p = p);
    _render();
  }

  Future<void> _save() async {
    final name = _name.text.trim().isEmpty ? '내 필터' : _name.text.trim();
    final id = widget.initial.builtIn ? AppState.newId() : widget.initial.id;
    await widget.state.upsertCustom(Preset(id: id, name: name, params: _p));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('"$name" 저장됨')));
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('필터 삭제'),
        content: Text('"${widget.initial.name}" 필터를 삭제할까요?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('취소')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('삭제')),
        ],
      ),
    );
    if (ok == true) {
      await widget.state.deleteCustom(widget.initial.id);
      if (mounted) Navigator.of(context).pop();
    }
  }

  bool get _isSavedCustom =>
      !widget.initial.builtIn &&
      widget.state.customPresets.any((c) => c.id == widget.initial.id);

  @override
  Widget build(BuildContext context) {
    final shown = _showOriginal ? _original : (_rendered ?? _original);
    return Scaffold(
      backgroundColor: const Color(0xFF111111),
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text('필터 편집'),
        actions: [
          if (_isSavedCustom)
            IconButton(
                tooltip: '삭제',
                onPressed: _delete,
                icon: const Icon(Icons.delete_outline)),
          TextButton(
            onPressed: _save,
            child: const Text('저장',
                style: TextStyle(
                    color: Color(0xFFFFD54F), fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: Column(children: [
        AspectRatio(
          aspectRatio: 4 / 3,
          child: GestureDetector(
            onTapDown: (_) => setState(() => _showOriginal = true),
            onTapUp: (_) => setState(() => _showOriginal = false),
            onTapCancel: () => setState(() => _showOriginal = false),
            child: Container(
              color: Colors.black,
              child: Stack(fit: StackFit.expand, children: [
                if (shown != null)
                  RawImage(image: shown, fit: BoxFit.contain)
                else
                  const Center(
                      child: CircularProgressIndicator(color: Colors.white38)),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Text(
                      _showOriginal ? '원본' : '$_sourceLabel · 누르면 원본 비교',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11)),
                ),
                Positioned(
                  right: 4,
                  bottom: 0,
                  child: TextButton.icon(
                    onPressed: _pick,
                    icon: const Icon(Icons.photo_library_outlined,
                        size: 16, color: Colors.white70),
                    label: const Text('사진 선택',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ),
                ),
              ]),
            ),
          ),
        ),
        Expanded(
          child: Theme(
            data: ThemeData(
              brightness: Brightness.dark,
              colorScheme: ColorScheme.fromSeed(
                  seedColor: const Color(0xFFFFD54F),
                  brightness: Brightness.dark),
            ),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: _controls(),
            ),
          ),
        ),
      ]),
    );
  }

  List<Widget> _controls() {
    final p = _p;
    return [
      TextField(
        controller: _name,
        decoration: const InputDecoration(
            labelText: '필터 이름', isDense: true),
      ),
      const SizedBox(height: 8),
      Row(children: [
        const Text('시작점', style: TextStyle(color: Colors.white54)),
        const SizedBox(width: 8),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final b in kBuiltInPresets)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    label: Text(b.name),
                    onPressed: () => _set(b.params),
                  ),
                ),
            ]),
          ),
        ),
      ]),
      _section('기본'),
      _slider('노출', p.exposure, -2, 2, (v) => _set(p.copyWith(exposure: v))),
      _slider('대비', p.contrast, -1, 1, (v) => _set(p.copyWith(contrast: v))),
      if (!p.mono)
        _slider('채도', p.saturation, -1, 1,
            (v) => _set(p.copyWith(saturation: v))),
      _slider('색온도', p.warmth, -1, 1, (v) => _set(p.copyWith(warmth: v))),
      _slider('틴트', p.tint, -1, 1, (v) => _set(p.copyWith(tint: v))),
      _section('톤'),
      _slider('하이라이트', p.highlights, -1, 1,
          (v) => _set(p.copyWith(highlights: v))),
      _slider('섀도', p.shadows, -1, 1, (v) => _set(p.copyWith(shadows: v))),
      _slider('페이드', p.fade, 0, 1, (v) => _set(p.copyWith(fade: v))),
      _slider('클래리티', p.clarity, -1, 1, (v) => _set(p.copyWith(clarity: v))),
      _section('질감'),
      _slider('그레인', p.grain, 0, 1, (v) => _set(p.copyWith(grain: v))),
      _slider('입자 크기', p.grainSize, 1, 3,
          (v) => _set(p.copyWith(grainSize: v))),
      _slider('비네팅', p.vignette, 0, 1, (v) => _set(p.copyWith(vignette: v))),
      _section('흑백'),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('흑백'),
        value: p.mono,
        onChanged: (v) => _set(p.copyWith(mono: v)),
      ),
      if (p.mono)
        Wrap(spacing: 6, children: [
          for (final f in MonoFilter.values)
            ChoiceChip(
              label: Text(f.label),
              selected: p.monoFilter == f,
              onSelected: (_) => _set(p.copyWith(monoFilter: f)),
            ),
        ]),
      if (!p.mono) ...[
        _section('컬러 그레이딩'),
        _hueSlider('섀도 색상', p.shadowHue,
            (v) => _set(p.copyWith(shadowHue: v))),
        _slider('섀도 색 양', p.shadowTintAmount, 0, 1,
            (v) => _set(p.copyWith(shadowTintAmount: v))),
        _hueSlider('하이라이트 색상', p.highlightHue,
            (v) => _set(p.copyWith(highlightHue: v))),
        _slider('하이라이트 색 양', p.highlightTintAmount, 0, 1,
            (v) => _set(p.copyWith(highlightTintAmount: v))),
      ],
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: () => _set(const FilmParams()),
        child: const Text('모두 초기화'),
      ),
    ];
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 2),
        child: Text(t,
            style: const TextStyle(
                color: Color(0xFFFFD54F),
                fontWeight: FontWeight.w700,
                fontSize: 13)),
      );

  Widget _slider(String label, double v, double min, double max,
      ValueChanged<double> on) {
    return Row(children: [
      SizedBox(
          width: 96,
          child: Text(label, style: const TextStyle(color: Colors.white))),
      Expanded(
        child: Slider(
          value: v.clamp(min, max),
          min: min,
          max: max,
          onChanged: on,
        ),
      ),
      SizedBox(
        width: 40,
        child: Text(v.toStringAsFixed(2),
            textAlign: TextAlign.right,
            style: const TextStyle(color: Colors.white54, fontSize: 12)),
      ),
    ]);
  }

  Widget _hueSlider(String label, double v, ValueChanged<double> on) {
    final color = HSVColor.fromAHSV(1, v % 360, 0.7, 1).toColor();
    return Row(children: [
      SizedBox(
          width: 96,
          child: Text(label, style: const TextStyle(color: Colors.white))),
      Expanded(
        child: Slider(
          value: v.clamp(0, 360),
          min: 0,
          max: 360,
          activeColor: color,
          onChanged: on,
        ),
      ),
      Container(
          width: 16,
          height: 16,
          margin: const EdgeInsets.only(left: 12, right: 12),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    ]);
  }
}

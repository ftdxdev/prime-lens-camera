import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/film_params.dart';
import '../core/image_pipeline.dart';
import '../core/presets.dart';
import '../data/app_state.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'thumbs.dart';
import 'widgets/fc_controls.dart';
import 'widgets/ruler_slider.dart';

const kEditorTabs = ['기본', '톤', '질감', '흑백', '컬러'];

/// 필터 편집기 (스펙 5.3): 5개 탭 + 눈금자 슬라이더 + 실제 현상 파이프라인 미리보기.
class EditorScreen extends StatefulWidget {
  final AppState state;
  final Preset initial;

  /// 데모·스크린샷용 원본 버퍼 (없으면 최근 사진 → 샘플).
  final Rgba? demoSource;
  final int initialTab;
  const EditorScreen({
    super.key,
    required this.state,
    required this.initial,
    this.demoSource,
    this.initialTab = 0,
  });

  @override
  State<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends State<EditorScreen> {
  late FilmParams _p = widget.initial.params;
  late FilmParams _saved = widget.initial.params;
  late Preset _base = widget.initial.builtIn
      ? widget.initial
      : kBuiltInPresets.firstWhere(
          (b) => b.params == widget.initial.params,
          orElse: () => kBuiltInPresets.first,
        );
  late final TextEditingController _name = TextEditingController(
    text: widget.initial.builtIn
        ? '내 ${widget.initial.name}'
        : widget.initial.name,
  );
  late int _tab = widget.initialTab;
  Rgba? _src;
  ui.Image? _original;
  ui.Image? _rendered;
  bool _rendering = false;
  bool _dirty = false;
  bool _showOriginal = false;
  bool _saving = false;
  String _sourceLabel = '';

  bool get _changed => _p != _saved;

  @override
  void initState() {
    super.initState();
    if (widget.demoSource != null) {
      _setSource(widget.demoSource!, '샘플 이미지');
      return;
    }
    final last = widget.state.recent.isNotEmpty
        ? widget.state.recent.first
        : null;
    _loadSource(
      last == null ? null : File(last),
      last == null ? '샘플 이미지' : '최근 사진',
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _setSource(Rgba src, String label) async {
    final orig = await rgbaToImage(src.px, src.w, src.h);
    if (!mounted) return;
    setState(() {
      _src = src;
      _original = orig;
      _sourceLabel = label;
    });
    _render();
  }

  Future<void> _loadSource(File? f, String label) async {
    try {
      final bytes = f == null ? null : await f.readAsBytes();
      final src = await loadRgbaInIsolate(bytes);
      await _setSource(src, label);
    } catch (e, st) {
      debugPrint('editor source load failed: $e\n$st');
      if (f != null) _loadSource(null, '샘플 이미지');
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
      final im = await rgbaToImage(out, src.w, src.h);
      if (!mounted) return;
      setState(() => _rendered = im);
    } while (_dirty);
    _rendering = false;
  }

  void _set(FilmParams p) {
    setState(() => _p = p);
    _render();
  }

  Future<void> _reset() async {
    final ok = await fcConfirm(
      context,
      title: '모두 초기화',
      body: '"${_base.name}" 시작값으로 되돌릴까요?',
      ok: '초기화',
    );
    if (ok) _set(_base.params);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim().isEmpty ? '내 필터' : _name.text.trim();
    final id = widget.initial.builtIn ? AppState.newId() : widget.initial.id;
    _saving = true;
    await widget.state.upsertCustom(
      Preset(
        id: id,
        name: name,
        description: widget.initial.description,
        params: _p,
      ),
    );
    _saved = _p;
    if (!mounted) return;
    FcInfoBand.show(context, '"$name" 저장됨');
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await fcConfirm(
      context,
      title: '필터 삭제',
      body: '"${widget.initial.name}" 필터를 삭제할까요?',
      ok: '삭제',
    );
    if (ok) {
      await widget.state.deleteCustom(widget.initial.id);
      _saved = _p;
      if (mounted) Navigator.of(context).pop();
    }
  }

  Future<void> _maybeLeave() async {
    if (!_changed || _saving) {
      Navigator.of(context).pop();
      return;
    }
    final ok = await fcConfirm(
      context,
      title: '저장하지 않고 나갈까요?',
      body: '바꾼 값은 사라져요.',
      ok: '나가기',
    );
    if (ok && mounted) {
      _saved = _p;
      Navigator.of(context).pop();
    }
  }

  bool get _isSavedCustom =>
      !widget.initial.builtIn &&
      widget.state.customPresets.any((c) => c.id == widget.initial.id);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_changed || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _maybeLeave();
      },
      child: Scaffold(
        backgroundColor: FcColors.bg,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _topBar(),
              SizedBox(height: 288, child: _preview()),
              _nameRow(),
              const SizedBox(height: 4),
              _tabs(),
              Expanded(
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  padding: const EdgeInsets.only(bottom: 32),
                  children: _controls(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() => SizedBox(
    height: 48,
    child: Row(
      children: [
        FcIconButton(FcIconData.back, onTap: _maybeLeave, label: '뒤로'),
        const SizedBox(width: 8),
        Semantics(
          header: true,
          child: const Text('필터 편집', style: FcText.title),
        ),
        const Spacer(),
        if (_isSavedCustom)
          FcIconButton(
            FcIconData.delete,
            onTap: _delete,
            label: '필터 삭제',
            color: FcColors.mute,
          ),
        FcPress(
          width: 64,
          onTap: _reset,
          semanticLabel: '초기화',
          child: Text('초기화', style: FcText.body.copyWith(color: FcColors.mute)),
        ),
        FcPress(
          width: 64,
          onTap: _save,
          semanticLabel: '저장',
          child: Text(
            '저장',
            style: FcText.body.copyWith(
              color: FcColors.signal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    ),
  );

  Widget _preview() {
    final shown = _showOriginal ? _original : (_rendered ?? _original);
    return GestureDetector(
      onLongPressStart: (_) {
        FcHaptics.tick();
        setState(() => _showOriginal = true);
      },
      onLongPressEnd: (_) => setState(() => _showOriginal = false),
      onLongPressCancel: () => setState(() => _showOriginal = false),
      child: Semantics(
        image: true,
        label: '미리보기',
        hint: '길게 눌러 원본 비교',
        child: Container(
          color: FcColors.surface1,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (shown != null) RawImage(image: shown, fit: BoxFit.cover),
              Positioned(
                right: 12,
                top: 8,
                child: Semantics(
                  button: true,
                  label: '사진 바꾸기',
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pick,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Container(
                        height: 32,
                        color: FcColors.readoutPlate,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const FcIcon(FcIconData.image, size: 16),
                            const SizedBox(width: 6),
                            Text('사진 바꾸기', style: FcText.caption),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: ExcludeSemantics(
                  child: Container(
                    color: FcColors.readoutPlate,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Text(
                      _showOriginal ? '원본' : '$_sourceLabel · 길게 눌러 원본 비교',
                      style: FcText.micro.copyWith(
                        color: _showOriginal ? FcColors.signal : FcColors.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _nameRow() => SizedBox(
    height: 64,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 176,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('이름', style: FcText.micro.copyWith(color: FcColors.mute)),
                Container(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: FcColors.line2)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _name,
                          style: FcText.input,
                          cursorColor: FcColors.signal,
                          decoration: const InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(vertical: 6),
                          ),
                        ),
                      ),
                      const FcIcon(
                        FcIconData.edit,
                        size: 14,
                        color: FcColors.mute,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          SizedBox(
            width: 140,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('시작점', style: FcText.micro.copyWith(color: FcColors.mute)),
                const SizedBox(height: 4),
                Semantics(
                  button: true,
                  label: '시작점',
                  value: _base.name,
                  excludeSemantics: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _pickBase,
                    child: Container(
                      height: 32,
                      padding: const EdgeInsets.only(left: 12, right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        border: Border.all(color: FcColors.line2),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text(_base.name, style: FcText.body)),
                          const FcIcon(
                            FcIconData.expandMore,
                            size: 18,
                            color: FcColors.mute,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _pickBase() async {
    final d = FcMotion.of(context, FcMotion.sheet);
    final p = await showModalBottomSheet<Preset>(
      context: context,
      backgroundColor: FcColors.surface1,
      barrierColor: FcColors.scrim,
      elevation: 0,
      shape: const RoundedRectangleBorder(),
      isScrollControlled: true,
      sheetAnimationStyle: AnimationStyle(
        duration: d,
        reverseDuration: d,
        curve: Curves.linear,
      ),
      builder: (c) => SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(width: 24, height: 3, color: FcColors.line2),
            Container(
              height: 48,
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: const Text('시작점', style: FcText.title),
            ),
            for (final b in kBuiltInPresets)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => Navigator.of(c).pop(b),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Container(
                        width: 2,
                        height: 16,
                        color: b.id == _base.id ? FcColors.signal : null,
                      ),
                      const SizedBox(width: 14),
                      Text(
                        b.name,
                        style: FcText.body.copyWith(
                          fontWeight: b.id == _base.id
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (p != null) {
      FcHaptics.tick();
      setState(() => _base = p);
      _set(p.params);
    }
  }

  Widget _tabs() => Container(
    height: 44,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: FcColors.line)),
    ),
    child: Row(
      children: [
        for (var i = 0; i < kEditorTabs.length; i++)
          Expanded(
            child: Semantics(
              selected: i == _tab,
              button: true,
              label: '${kEditorTabs[i]} 탭',
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i != _tab) FcHaptics.tick();
                  setState(() => _tab = i);
                },
                child: SizedBox(
                  height: 44,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        kEditorTabs[i],
                        style: FcText.body.copyWith(
                          color: i == _tab ? FcColors.ink : FcColors.mute,
                          fontWeight: i == _tab
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      if (i == _tab)
                        Positioned(
                          bottom: 0,
                          child: Container(
                            width: 28,
                            height: 2,
                            color: FcColors.signal,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );

  Widget _slider(
    String label,
    double v,
    double min,
    double max,
    double reset,
    ValueChanged<double> on, {
    String Function(double)? format,
    bool hue = false,
  }) => RulerSlider(
    label: label,
    value: v.clamp(min, max),
    min: min,
    max: max,
    resetValue: reset,
    format: format,
    hueBand: hue,
    onChanged: on,
  );

  List<Widget> _controls() {
    final p = _p;
    final b = _base.params;
    String deg(double v) => '${v.round()}°';
    switch (_tab) {
      case 0:
        return [
          _slider(
            '노출',
            p.exposure,
            -2,
            2,
            b.exposure,
            (v) => _set(p.copyWith(exposure: v)),
          ),
          _slider(
            '대비',
            p.contrast,
            -1,
            1,
            b.contrast,
            (v) => _set(p.copyWith(contrast: v)),
          ),
          _slider(
            '채도',
            p.saturation,
            -1,
            1,
            b.saturation,
            (v) => _set(p.copyWith(saturation: v)),
          ),
          _slider(
            '색온도',
            p.warmth,
            -1,
            1,
            b.warmth,
            (v) => _set(p.copyWith(warmth: v)),
          ),
          _slider(
            '틴트',
            p.tint,
            -1,
            1,
            b.tint,
            (v) => _set(p.copyWith(tint: v)),
          ),
        ];
      case 1:
        return [
          _slider(
            '하이라이트',
            p.highlights,
            -1,
            1,
            b.highlights,
            (v) => _set(p.copyWith(highlights: v)),
          ),
          _slider(
            '섀도',
            p.shadows,
            -1,
            1,
            b.shadows,
            (v) => _set(p.copyWith(shadows: v)),
          ),
          _slider(
            '페이드',
            p.fade,
            0,
            1,
            b.fade,
            (v) => _set(p.copyWith(fade: v)),
          ),
        ];
      case 2:
        return [
          _slider(
            '클래리티',
            p.clarity,
            -1,
            1,
            b.clarity,
            (v) => _set(p.copyWith(clarity: v)),
          ),
          _slider(
            '그레인 양',
            p.grain,
            0,
            1,
            b.grain,
            (v) => _set(p.copyWith(grain: v)),
          ),
          _slider(
            '입자 크기',
            p.grainSize,
            1,
            3,
            b.grainSize,
            (v) => _set(p.copyWith(grainSize: v)),
          ),
          _slider(
            '비네팅',
            p.vignette,
            0,
            1,
            b.vignette,
            (v) => _set(p.copyWith(vignette: v)),
          ),
        ];
      case 3:
        return [
          MergeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                FcHaptics.light();
                _set(p.copyWith(mono: !p.mono));
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
                child: Row(
                  children: [
                    const Expanded(child: Text('흑백', style: FcText.body)),
                    FcSwitch(
                      value: p.mono,
                      onChanged: (v) => _set(p.copyWith(mono: v)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              '컬러 필터',
              style: FcText.micro.copyWith(color: FcColors.mute),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Opacity(
              opacity: p.mono ? 1 : 0.38,
              child: Row(
                children: [
                  for (final f in MonoFilter.values)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: p.monoFilter == f,
                        label: '컬러 필터 ${f.label}',
                        excludeSemantics: true,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: p.mono
                              ? () {
                                  FcHaptics.tick();
                                  _set(p.copyWith(monoFilter: f));
                                }
                              : null,
                          child: Container(
                            height: 40,
                            margin: const EdgeInsets.only(right: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: p.monoFilter == f
                                    ? FcColors.signal
                                    : FcColors.line2,
                                width: p.monoFilter == f ? 2 : 1,
                              ),
                            ),
                            child: Text(
                              f.label,
                              style: FcText.body.copyWith(
                                fontWeight: p.monoFilter == f
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ];
      default:
        return [
          _slider(
            '섀도 색상',
            p.shadowHue,
            0,
            360,
            b.shadowHue,
            (v) => _set(p.copyWith(shadowHue: v)),
            format: deg,
            hue: true,
          ),
          _slider(
            '섀도 색 양',
            p.shadowTintAmount,
            0,
            1,
            b.shadowTintAmount,
            (v) => _set(p.copyWith(shadowTintAmount: v)),
          ),
          _slider(
            '하이라이트 색상',
            p.highlightHue,
            0,
            360,
            b.highlightHue,
            (v) => _set(p.copyWith(highlightHue: v)),
            format: deg,
            hue: true,
          ),
          _slider(
            '하이라이트 색 양',
            p.highlightTintAmount,
            0,
            1,
            b.highlightTintAmount,
            (v) => _set(p.copyWith(highlightTintAmount: v)),
          ),
        ];
    }
  }
}

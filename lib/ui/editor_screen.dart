import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/film_params.dart';
import '../core/image_pipeline.dart';
import '../core/presets.dart';
import '../data/app_state.dart';
import '../l10n/l10n.dart';
import 'samples.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'thumbs.dart';
import 'widgets/fc_controls.dart';
import 'widgets/ruler_slider.dart';

List<String> editorTabs(L l) => [
  l.tabBasic,
  l.tabTone,
  l.tabTexture,
  l.tabMono,
  l.tabColor,
];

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
  L get l => l10n(context);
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
        ? l.myPrefix(presetName(l, widget.initial))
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
  String Function(L) _sourceLabel = _noLabel;
  static String _noLabel(L _) => '';

  bool get _changed => _p != _saved;

  @override
  void initState() {
    super.initState();
    if (widget.demoSource != null) {
      _setSource(widget.demoSource!, (l) => l.sampleImage);
      return;
    }
    final last = widget.state.recent.isNotEmpty
        ? widget.state.recent.first
        : null;
    _loadSource(
      last == null ? null : File(last),
      last == null ? (l) => l.sampleImage : (l) => l.recentPhoto,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _setSource(Rgba src, String Function(L) label) async {
    final orig = await rgbaToImage(src.px, src.w, src.h);
    if (!mounted) return;
    setState(() {
      _src = src;
      _original = orig;
      _sourceLabel = label;
    });
    _render();
  }

  Future<void> _loadSource(File? f, String Function(L) label) async {
    try {
      final bytes = f == null ? await _sampleBytes() : await f.readAsBytes();
      final src = await loadRgbaInIsolate(bytes);
      await _setSource(src, label);
    } catch (e, st) {
      debugPrint('editor source load failed: $e\n$st');
      if (f != null) _loadSource(null, (l) => l.sampleImage);
    }
  }

  /// 편집기 기본 샘플: 번들 CC0 거리 사진 (없으면 합성 샘플).
  static Future<Uint8List?> _sampleBytes() async {
    try {
      final d = await rootBundle.load(kEditorSampleAsset);
      return d.buffer.asUint8List(d.offsetInBytes, d.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  Future<void> _pick() async {
    final x = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (x != null) _loadSource(File(x.path), (l) => l.pickedPhoto);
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
      title: l.resetAllTitle,
      body: l.resetAllBody(presetName(l, _base)),
      ok: l.reset,
    );
    if (ok) _set(_base.params);
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _name.text.trim().isEmpty
        ? l.myFilterDefault
        : _name.text.trim();
    final id = widget.initial.builtIn ? AppState.newId() : widget.initial.id;
    _saving = true;
    await widget.state.upsertCustom(
      Preset(
        id: id,
        name: name,
        description: presetDescription(l, widget.initial),
        params: _p,
      ),
    );
    _saved = _p;
    if (!mounted) return;
    FcInfoBand.show(context, l.savedNamed(name));
    await Future<void>.delayed(const Duration(milliseconds: 1500));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await fcConfirm(
      context,
      title: l.deleteFilterTitle,
      body: l.deleteFilterBody(widget.initial.name),
      ok: l.delete,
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
      title: l.leaveTitle,
      body: l.leaveBody,
      ok: l.leave,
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
        FcIconButton(FcIconData.back, onTap: _maybeLeave, label: l.back),
        const SizedBox(width: 8),
        Semantics(header: true, child: Text(l.editFilter, style: FcText.title)),
        const Spacer(),
        if (_isSavedCustom)
          FcIconButton(
            FcIconData.delete,
            onTap: _delete,
            label: l.deleteFilterTitle,
            color: FcColors.mute,
          ),
        FcPress(
          width: 64,
          onTap: _reset,
          semanticLabel: l.reset,
          child: Text(
            l.reset,
            style: FcText.body.copyWith(color: FcColors.mute),
          ),
        ),
        FcPress(
          width: 64,
          onTap: _save,
          semanticLabel: l.save,
          child: Text(
            l.save,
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
        label: l.preview,
        hint: l.holdToCompare,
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
                  label: l.changePhoto,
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
                            Text(l.changePhoto, style: FcText.caption),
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
                      _showOriginal
                          ? l.original
                          : '${_sourceLabel(l)} · ${l.holdToCompare}',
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
                Text(
                  l.name,
                  style: FcText.micro.copyWith(color: FcColors.mute),
                ),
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
                Text(
                  l.startFrom,
                  style: FcText.micro.copyWith(color: FcColors.mute),
                ),
                const SizedBox(height: 4),
                Semantics(
                  button: true,
                  label: l.startFrom,
                  value: presetName(l, _base),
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
                          Expanded(
                            child: Text(
                              presetName(l, _base),
                              style: FcText.body,
                            ),
                          ),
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
              child: Text(l.startFrom, style: FcText.title),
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
                        presetName(l, b),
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
        for (var i = 0; i < 5; i++)
          Expanded(
            child: Semantics(
              selected: i == _tab,
              button: true,
              label: l.tabSem(editorTabs(l)[i]),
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
                        editorTabs(l)[i],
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
            l.exposure,
            p.exposure,
            -2,
            2,
            b.exposure,
            (v) => _set(p.copyWith(exposure: v)),
          ),
          _slider(
            l.contrast,
            p.contrast,
            -1,
            1,
            b.contrast,
            (v) => _set(p.copyWith(contrast: v)),
          ),
          _slider(
            l.saturation,
            p.saturation,
            -1,
            1,
            b.saturation,
            (v) => _set(p.copyWith(saturation: v)),
          ),
          _slider(
            l.warmth,
            p.warmth,
            -1,
            1,
            b.warmth,
            (v) => _set(p.copyWith(warmth: v)),
          ),
          _slider(
            l.tint,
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
            l.highlights,
            p.highlights,
            -1,
            1,
            b.highlights,
            (v) => _set(p.copyWith(highlights: v)),
          ),
          _slider(
            l.shadows,
            p.shadows,
            -1,
            1,
            b.shadows,
            (v) => _set(p.copyWith(shadows: v)),
          ),
          _slider(
            l.fade,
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
            l.clarity,
            p.clarity,
            -1,
            1,
            b.clarity,
            (v) => _set(p.copyWith(clarity: v)),
          ),
          _slider(
            l.grainAmount,
            p.grain,
            0,
            1,
            b.grain,
            (v) => _set(p.copyWith(grain: v)),
          ),
          _slider(
            l.grainSize,
            p.grainSize,
            1,
            3,
            b.grainSize,
            (v) => _set(p.copyWith(grainSize: v)),
          ),
          _slider(
            l.vignette,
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
                    Expanded(child: Text(l.mono, style: FcText.body)),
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
              l.colorFilter,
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
                        label: l.colorFilterSem(monoLabel(l, f)),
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
                              monoLabel(l, f),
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
            l.shadowHue,
            p.shadowHue,
            0,
            360,
            b.shadowHue,
            (v) => _set(p.copyWith(shadowHue: v)),
            format: deg,
            hue: true,
          ),
          _slider(
            l.shadowAmount,
            p.shadowTintAmount,
            0,
            1,
            b.shadowTintAmount,
            (v) => _set(p.copyWith(shadowTintAmount: v)),
          ),
          _slider(
            l.highlightHue,
            p.highlightHue,
            0,
            360,
            b.highlightHue,
            (v) => _set(p.copyWith(highlightHue: v)),
            format: deg,
            hue: true,
          ),
          _slider(
            l.highlightAmount,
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

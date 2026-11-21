import 'dart:io';

import 'package:camera/camera.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import '../core/image_pipeline.dart';
import '../core/presets.dart';
import '../data/app_state.dart';
import 'editor_screen.dart';
import 'gallery_screen.dart';
import 'settings_screen.dart';
import 'widgets/film_overlay.dart';

class CameraScreen extends StatefulWidget {
  final AppState state;

  /// 스크린샷/데모용: 지정하면 실제 카메라 대신 이 위젯을 프리뷰로 쓴다.
  final Widget? demoPreview;
  final double demoMinZoom;
  final double demoMaxZoom;
  const CameraScreen(
      {super.key,
      required this.state,
      this.demoPreview,
      this.demoMinZoom = 1,
      this.demoMaxZoom = 2});

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver {
  AppState get s => widget.state;

  List<CameraDescription> _cameras = [];
  CameraController? _ctrl;
  CameraDescription? _current;
  bool _front = false;
  String? _error;
  bool _busy = false;
  int _processing = 0;
  double _minZoom = 1, _maxZoom = 1;
  final Map<String, (double, double)> _zoomRanges = {};
  ZoomPlan? _plan;
  FlashMode _flash = FlashMode.off;
  Offset? _focusPoint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.addListener(_onState);
    _lastCalib = s.calibration;
    if (widget.demoPreview != null) {
      _minZoom = widget.demoMinZoom;
      _maxZoom = widget.demoMaxZoom;
      _plan = _demoPlan();
    } else {
      _init();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    s.removeListener(_onState);
    _ctrl?.dispose();
    super.dispose();
  }

  Object? _lastCalib;
  void _onState() {
    if (!identical(s.calibration, _lastCalib)) {
      _lastCalib = s.calibration;
      _applyFocal();
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    final c = _ctrl;
    if (st == AppLifecycleState.inactive || st == AppLifecycleState.paused) {
      if (c != null) {
        _ctrl = null;
        if (mounted) setState(() {});
        c.dispose();
      }
    } else if (st == AppLifecycleState.resumed && _ctrl == null) {
      if (_current != null) _open(_current!);
    }
  }

  Future<void> _init() async {
    try {
      _cameras = await availableCameras();
    } on CameraException catch (e) {
      setState(() => _error = '카메라를 찾을 수 없어요 (${e.code})');
      return;
    }
    if (_cameras.isEmpty) {
      setState(() => _error = '사용 가능한 카메라가 없어요');
      return;
    }
    // 보정(기기 표/자동 감지)을 먼저 끝내고, 기본 후면 카메라를 열어 줌 범위를 알아낸다.
    try {
      await s.recalibrate();
    } catch (e) {
      debugPrint('calibration failed: $e');
    }
    _lastCalib = s.calibration;
    final backs = _backCams();
    await _open(backs.isNotEmpty ? backs.first : _cameras.first);
  }

  List<CameraDescription> _backCams() => _cameras
      .where((c) => c.lensDirection == CameraLensDirection.back)
      .toList();

  /// 열 수 있는 후면 카메라들의 렌즈 정보 (35mm 환산 + 줌 범위).
  List<(CameraDescription, LensInfo)> _backLenses() {
    final backs = _backCams();
    if (backs.isEmpty) return [];
    final cal = s.calibration;
    final known = backs.where((c) => c.lensType != CameraLensType.unknown).toList();

    (double, double) range(String id, double defMin, double defMax) {
      final r = _zoomRanges[id];
      if (r != null) return r;
      final raw = cal?.raw.where((c) => c.id == id).firstOrNull;
      return (raw?.zoomMin ?? defMin, raw?.zoomMax ?? defMax);
    }

    // iOS 등: 플러그인이 렌즈 종류를 알려준다 → 물리 렌즈별 카메라.
    if (backs.length > 1 && known.isNotEmpty) {
      final teles = s.lenses.where((l) => l.kind == LensKind.tele).toList();
      var teleIdx = 0;
      return [
        for (final c in known)
          () {
            final kind = switch (c.lensType) {
              CameraLensType.ultraWide => LensKind.ultraWide,
              CameraLensType.telephoto => LensKind.tele,
              _ => LensKind.wide,
            };
            double eq;
            if (kind == LensKind.wide) {
              eq = s.wideEq;
            } else if (kind == LensKind.tele && teles.isNotEmpty) {
              eq = teles[(teleIdx++).clamp(0, teles.length - 1)].eq;
            } else {
              eq = s.lenses.where((l) => l.kind == kind).firstOrNull?.eq ??
                  cal?.eqForCameraId(c.name) ??
                  (kind == LensKind.ultraWide ? s.wideEq * 0.5 : s.wideEq * 3);
            }
            final (mn, mx) = range(c.name, 1, 10);
            return (
              c,
              LensInfo(
                  id: c.name,
                  eqFocal: eq,
                  minZoom: mn,
                  maxZoom: mx,
                  primary: kind == LensKind.wide)
            );
          }(),
      ];
    }

    // 안드로이드: 첫 후면 카메라 = 논리 카메라(줌으로 렌즈 자동 전환), 나머지는 자동 감지 값으로.
    final primaryRaw = cal?.raw.where((c) => c.id == backs.first.name).firstOrNull;
    final autoPrimaryEq = primaryRaw?.eq;
    final out = <(CameraDescription, LensInfo)>[];
    for (var i = 0; i < backs.length; i++) {
      final c = backs[i];
      final isPrimary = i == 0;
      double? eq;
      if (isPrimary) {
        eq = s.wideEq;
      } else {
        final a = cal?.eqForCameraId(c.name);
        if (a != null && autoPrimaryEq != null && autoPrimaryEq > 0) {
          eq = a * s.wideEq / autoPrimaryEq;
        }
      }
      if (eq == null) continue;
      final (mn, mx) = range(c.name, 1, isPrimary ? 10 : 1);
      out.add((
        c,
        LensInfo(
          id: c.name,
          eqFocal: eq,
          minZoom: mn,
          maxZoom: mx,
          primary: isPrimary,
          logical: isPrimary &&
              (primaryRaw == null || primaryRaw.logical || (primaryRaw.zoomMin ?? 1) < 1),
        )
      ));
    }
    return out;
  }

  /// 목표 화각에 쓸 카메라와 그 렌즈 정보.
  (CameraDescription, LensInfo) _cameraFor(int focal) {
    if (_front) {
      final f = _cameras.firstWhere(
          (c) => c.lensDirection == CameraLensDirection.front,
          orElse: () => _cameras.first);
      final eq = s.calibration?.eqForCameraId(f.name) ?? 24;
      final (mn, mx) = _zoomRanges[f.name] ?? (1.0, 4.0);
      return (f, LensInfo(id: f.name, eqFocal: eq, minZoom: mn, maxZoom: mx, primary: true));
    }
    final lenses = _backLenses();
    if (lenses.isEmpty) {
      final c = _cameras.first;
      return (c, LensInfo(id: c.name, eqFocal: s.wideEq, minZoom: _minZoom, maxZoom: _maxZoom, primary: true));
    }
    final chosen =
        FocalMapper.selectCamera(lenses.map((e) => e.$2).toList(), focal.toDouble());
    return lenses.firstWhere((e) => e.$2.id == chosen.id);
  }

  ZoomPlan _demoPlan() => FocalMapper.planWithCalibration(
        targetEq: s.focal.toDouble(),
        camera: LensInfo(
            id: 'demo',
            eqFocal: s.wideEq,
            minZoom: _minZoom,
            maxZoom: _maxZoom,
            primary: true,
            logical: true),
        lenses: s.lenses,
      );

  Future<void> _open(CameraDescription cam) async {
    final old = _ctrl;
    _ctrl = null;
    if (mounted) setState(() {});
    await old?.dispose();
    final c = CameraController(
      cam,
      ResolutionPreset.max,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await c.initialize();
      _minZoom = await c.getMinZoomLevel();
      _maxZoom = await c.getMaxZoomLevel();
      _zoomRanges[cam.name] = (_minZoom, _maxZoom);
      await c.setFlashMode(_flash).catchError((_) {});
    } on CameraException catch (e) {
      await c.dispose();
      setState(() => _error = e.code == 'CameraAccessDenied'
          ? '카메라 권한이 필요해요. 설정에서 권한을 허용해 주세요.'
          : '카메라를 열 수 없어요 (${e.code})');
      return;
    }
    if (!mounted) {
      await c.dispose();
      return;
    }
    _current = cam;
    _ctrl = c;
    _error = null;
    await _applyFocal();
    setState(() {});
  }

  bool _switching = false;
  Future<void> _applyFocal() async {
    if (widget.demoPreview != null) {
      setState(() => _plan = _demoPlan());
      return;
    }
    final c = _ctrl;
    if (c == null || !c.value.isInitialized || _switching) return;
    final (cam, lens) = _cameraFor(s.focal);
    if (cam != _current) {
      _switching = true;
      try {
        await _open(cam);
      } finally {
        _switching = false;
      }
      return;
    }
    final camLens = LensInfo(
      id: lens.id,
      eqFocal: lens.eqFocal,
      minZoom: _minZoom,
      maxZoom: _maxZoom,
      primary: lens.primary,
      logical: lens.logical,
    );
    final plan = FocalMapper.planWithCalibration(
      targetEq: s.focal.toDouble(),
      camera: camLens,
      lenses: _front ? const [] : s.lenses,
    );
    try {
      await c.setZoomLevel(plan.zoom);
    } catch (_) {}
    if (mounted) setState(() => _plan = plan);
  }

  Future<void> _selectFocal(int f) async {
    await s.setFocal(f);
    await _applyFocal();
  }

  Future<void> _shoot() async {
    final c = _ctrl;
    if (c == null || _busy || !c.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final shot = await c.takePicture();
      setState(() {
        _busy = false;
        _processing++;
      });
      _develop(shot, s.selected, _plan?.cropFactor ?? 1);
    } catch (e) {
      setState(() => _busy = false);
      _toast('촬영 실패: $e');
    }
  }

  /// 촬영본을 아이솔레이트에서 현상 → 앱 폴더 저장 → 갤러리 저장.
  Future<void> _develop(XFile shot, Preset preset, double crop) async {
    try {
      final bytes = await shot.readAsBytes();
      final opts = ProcessOptions(
        params: preset.params,
        cropFactor: crop,
        maxLongEdge: s.maxLongEdge,
        jpegQuality: s.jpegQuality,
        seed: DateTime.now().millisecond,
      );
      final out = await processJpegInIsolate(bytes, opts);
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/photos');
      await dir.create(recursive: true);
      final ts = DateTime.now();
      String two(int v) => v.toString().padLeft(2, '0');
      final name =
          'FC_${ts.year}${two(ts.month)}${two(ts.day)}_${two(ts.hour)}${two(ts.minute)}${two(ts.second)}_${preset.id}';
      final file = File('${dir.path}/$name.jpg');
      await file.writeAsBytes(out, flush: true);
      await s.addRecent(file.path);
      try {
        if (!await Gal.hasPermission(toAlbum: true)) {
          await Gal.requestPermission(toAlbum: true);
        }
        await Gal.putImage(file.path, album: '포칼캠');
      } catch (e) {
        _toast('갤러리 저장 실패 (앱 안에는 저장됨): $e');
      }
      try {
        await File(shot.path).delete();
      } catch (_) {}
    } catch (e) {
      _toast('현상 실패: $e');
    } finally {
      if (mounted) setState(() => _processing--);
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _flip() async {
    _front = !_front;
    await _open(_cameraFor(s.focal).$1);
  }

  Future<void> _cycleFlash() async {
    const order = [FlashMode.off, FlashMode.auto, FlashMode.always];
    _flash = order[(order.indexOf(_flash) + 1) % order.length];
    try {
      await _ctrl?.setFlashMode(_flash);
    } catch (_) {}
    setState(() {});
  }

  Future<void> _onTapPreview(TapUpDetails d, BoxConstraints box) async {
    final c = _ctrl;
    if (c == null) return;
    final p = Offset(d.localPosition.dx / box.maxWidth,
        d.localPosition.dy / box.maxHeight);
    setState(() => _focusPoint = d.localPosition);
    try {
      await c.setFocusPoint(p);
      await c.setExposurePoint(p);
    } catch (_) {}
    Future.delayed(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => _focusPoint = null);
    });
  }

  void _openEditor([Preset? p]) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => EditorScreen(state: s, initial: p ?? s.selected),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final preset = s.selected;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            _topBar(),
            Expanded(child: _previewArea(preset)),
            _focalBar(),
            _presetStrip(),
            _bottomBar(),
          ],
        ),
      ),
    );
  }

  Widget _topBar() {
    final flashIcon = switch (_flash) {
      FlashMode.off => Icons.flash_off,
      FlashMode.auto => Icons.flash_auto,
      _ => Icons.flash_on,
    };
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          IconButton(
            tooltip: '플래시',
            onPressed: _cycleFlash,
            icon: Icon(flashIcon, color: Colors.white),
          ),
          IconButton(
            tooltip: '그리드',
            onPressed: () => s.setShowGrid(!s.showGrid),
            icon: Icon(s.showGrid ? Icons.grid_on : Icons.grid_off,
                color: Colors.white),
          ),
          const Spacer(),
          Text('포칼캠',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontWeight: FontWeight.w600,
                  letterSpacing: 2)),
          const Spacer(),
          IconButton(
            tooltip: '필터 편집',
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.tune, color: Colors.white),
          ),
          IconButton(
            tooltip: '설정',
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => SettingsScreen(state: s))),
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
          ),
        ],
      ),
    );
  }

  Widget _previewArea(Preset preset) {
    final c = _ctrl;
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.no_photography_outlined,
                color: Colors.white54, size: 48),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: _init, child: const Text('다시 시도')),
          ]),
        ),
      );
    }
    final demo = widget.demoPreview;
    if (demo == null && (c == null || !c.value.isInitialized)) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white54));
    }
    final plan = _plan;
    return Center(
      child: AspectRatio(
        aspectRatio: demo != null ? 3 / 4 : 1 / c!.value.aspectRatio,
        child: LayoutBuilder(builder: (context, box) {
          return GestureDetector(
            onTapUp: (d) => _onTapPreview(d, box),
            child: Stack(fit: StackFit.expand, children: [
              ClipRect(
                child: FilmLook(
                    params: preset.params,
                    child: demo ?? CameraPreview(c!)),
              ),
              CustomPaint(
                painter: FrameLinesPainter(
                  grid: s.showGrid,
                  frameFraction:
                      plan == null ? 1 : FocalMapper.frameFraction(plan),
                ),
              ),
              Positioned(
                left: 12,
                top: 12,
                child: _badge(plan),
              ),
              if (_focusPoint != null)
                Positioned(
                  left: _focusPoint!.dx - 30,
                  top: _focusPoint!.dy - 30,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                        border: Border.all(color: const Color(0xFFFFD54F)),
                        borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              if (_processing > 0)
                Positioned(
                  right: 12,
                  top: 12,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(12)),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(
                              strokeWidth: 1.5, color: Colors.white)),
                      SizedBox(width: 6),
                      Text('현상 중',
                          style: TextStyle(color: Colors.white, fontSize: 12)),
                    ]),
                  ),
                ),
            ]),
          );
        }),
      ),
    );
  }

  Widget _badge(ZoomPlan? plan) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: Colors.black54, borderRadius: BorderRadius.circular(4)),
      child: Text(focalBadgeText(s.focal, plan, s.selected.name),
          style: const TextStyle(
              color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _focalBar() {
    return SizedBox(
      height: 52,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (final f in kFocalLengths)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: _FocalChip(
                label: '$f',
                selected: s.focal == f,
                onTap: () => _selectFocal(f),
              ),
            ),
        ],
      ),
    );
  }

  Widget _presetStrip() {
    final list = s.allPresets;
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: list.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          if (i == list.length) {
            return _PresetTile(
              name: '+ 새 필터',
              selected: false,
              onTap: () => _openEditor(Preset(
                  id: AppState.newId(),
                  name: '내 필터',
                  params: s.selected.params)),
            );
          }
          final p = list[i];
          return _PresetTile(
            name: p.name,
            custom: !p.builtIn,
            selected: p.id == s.selectedId,
            onTap: () => s.select(p.id),
            onLongPress: () => _openEditor(p),
          );
        },
      ),
    );
  }

  Widget _bottomBar() {
    final last = s.recent.isNotEmpty ? s.recent.first : null;
    return SizedBox(
      height: 104,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          GestureDetector(
            onTap: last == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => GalleryScreen(state: s))),
            child: Container(
              width: 52,
              height: 52,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white38),
                color: Colors.white10,
              ),
              child: last == null
                  ? const Icon(Icons.photo_outlined, color: Colors.white38)
                  : Image.file(File(last),
                      fit: BoxFit.cover, cacheWidth: 160, key: ValueKey(last)),
            ),
          ),
          GestureDetector(
            onTap: _shoot,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
              ),
              padding: const EdgeInsets.all(5),
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _busy ? Colors.white54 : Colors.white,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '카메라 전환',
            iconSize: 30,
            onPressed: _cameras.length > 1 ? _flip : null,
            icon: const Icon(Icons.flip_camera_android, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _FocalChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FocalChip(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 50,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFD54F) : Colors.white10,
          borderRadius: BorderRadius.circular(17),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.black : Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
    );
  }
}

class _PresetTile extends StatelessWidget {
  final String name;
  final bool selected;
  final bool custom;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  const _PresetTile({
    required this.name,
    required this.selected,
    required this.onTap,
    this.custom = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
              color: selected ? const Color(0xFFFFD54F) : Colors.white24,
              width: selected ? 1.5 : 1),
          color: selected ? Colors.white12 : Colors.transparent,
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(name,
              style: TextStyle(
                  color: selected ? const Color(0xFFFFD54F) : Colors.white,
                  fontWeight: FontWeight.w600)),
          if (custom)
            const Text('내 필터',
                style: TextStyle(color: Colors.white38, fontSize: 10)),
        ]),
      ),
    );
  }
}

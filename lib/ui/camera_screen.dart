import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../core/calibration.dart';
import '../core/shutter_policy.dart';
import '../core/focal.dart';
import '../core/image_pipeline.dart';
import '../core/presets.dart';
import '../data/app_state.dart';
import '../data/device_service.dart';
import '../l10n/l10n.dart';
import 'editor_screen.dart';
import 'film_sheet.dart';
import 'gallery_screen.dart';
import 'pro_sheet.dart';
import 'settings_screen.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'widgets/fc_controls.dart';
import 'widgets/film_overlay.dart';
import 'widgets/film_plate.dart';
import 'widgets/focal_ring.dart';
import 'widgets/in_route_sheet.dart';
import 'widgets/info_strip.dart';
import 'widgets/shutter_button.dart';

/// [CameraScreen] 이 설정·편집 화면 뒤로 밀릴 때 볼륨 키 가로채기를 끈다.
final RouteObserver<ModalRoute<void>> cameraRouteObserver =
    RouteObserver<ModalRoute<void>>();

class CameraScreen extends StatefulWidget {
  final AppState state;

  /// 스크린샷/데모용: 지정하면 실제 카메라 대신 이 위젯을 프리뷰로 쓴다.
  final Widget? demoPreview;
  final double demoMinZoom;
  final double demoMaxZoom;

  /// 데모용: 초점 표시 위치, 셔터 데크 썸네일.
  final Offset? demoFocus;
  final Widget? demoThumbnail;
  const CameraScreen({
    super.key,
    required this.state,
    this.demoPreview,
    this.demoMinZoom = 1,
    this.demoMaxZoom = 2,
    this.demoFocus,
    this.demoThumbnail,
  });

  @override
  State<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends State<CameraScreen>
    with WidgetsBindingObserver, RouteAware {
  AppState get s => widget.state;
  L get l => l10n(context);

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
  int _focusSerial = 0;
  Timer? _focusTimer;
  Timer? _failTimer;
  Timer? _slowTimer;
  bool _slowOpen = false;
  bool _blackout = false;
  bool _failed = false;
  bool _flipping = false;
  bool _firing = false;
  bool _filmSheetOpen = false;
  bool _proOpen = false;
  ProReason? _proReason;
  Offset? _swipeStart, _swipeLast;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    s.addListener(_onState);
    if (Platform.isAndroid) {
      _volumeChannel.setMethodCallHandler((call) async {
        if (call.method == 'shutter' &&
            fireVolumeShutter(
              intercepting: _interceptVolumeKeys,
              sheetOpen: _sheetOpen,
              repeat: false,
            )) {
          _fire();
        }
      });
    } else {
      HardwareKeyboard.instance.addHandler(_onKey);
    }
    _lastCalib = s.calibration;
    if (widget.demoPreview != null) {
      _minZoom = widget.demoMinZoom;
      _maxZoom = widget.demoMaxZoom;
      _plan = _demoPlan();
      _focusPoint = widget.demoFocus;
    } else {
      _init();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    cameraRouteObserver.unsubscribe(this);
    if (Platform.isAndroid) {
      _volumeChannel.setMethodCallHandler(null);
      _setNativeVolumeKeys(false);
    } else {
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    s.removeListener(_onState);
    _focusTimer?.cancel();
    _failTimer?.cancel();
    _slowTimer?.cancel();
    _ctrl?.dispose();
    super.dispose();
  }

  static const _volumeChannel = MethodChannel('com.aac.primelens/volume');

  /// 설정·편집 등 다른 라우트가 위에 있으면 볼륨 키는 시스템 음량으로 되돌린다.
  bool _currentRoute = false;
  bool? _nativeEnabled;
  bool get _foreground {
    final st = WidgetsBinding.instance.lifecycleState;
    // null: 아직 콜백 전(테스트·첫 프레임). inactive: 알림창·스크린샷 — 촬영은 가능.
    return st == null ||
        st == AppLifecycleState.resumed ||
        st == AppLifecycleState.inactive;
  }

  bool get _cameraReady =>
      widget.demoPreview != null ||
      (_ctrl != null && _ctrl!.value.isInitialized);

  bool get _sheetOpen => _filmSheetOpen || _proOpen;

  bool get _interceptVolumeKeys => interceptVolumeKeys(
    settingEnabled: s.volumeKeyShutter,
    isCurrentRoute:
        mounted && (ModalRoute.of(context)?.isCurrent ?? _currentRoute),
    foreground: _foreground,
    cameraReady: _cameraReady,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) {
      cameraRouteObserver.unsubscribe(this);
      cameraRouteObserver.subscribe(this, route);
    }
    _currentRoute = ModalRoute.isCurrentOf(context) ?? true;
    _syncVolumeKeys();
  }

  @override
  void didPush() {
    _currentRoute = true;
    _syncVolumeKeys();
  }

  @override
  void didPopNext() {
    _currentRoute = true;
    _syncVolumeKeys();
  }

  @override
  void didPushNext() {
    _currentRoute = false;
    _syncVolumeKeys();
  }

  @override
  void didPop() {
    _currentRoute = false;
    _syncVolumeKeys();
  }

  void _syncVolumeKeys() {
    if (!Platform.isAndroid) return;
    final enabled = _interceptVolumeKeys;
    if (_nativeEnabled == enabled) return;
    _nativeEnabled = enabled;
    _setNativeVolumeKeys(enabled);
  }

  Future<void> _setNativeVolumeKeys(bool enabled) async {
    try {
      await _volumeChannel.invokeMethod<void>('enable', enabled);
    } on MissingPluginException {
      // Widget tests run without the Android activity.
    }
  }

  Object? _lastCalib;
  void _onState() {
    _syncVolumeKeys();
    if (!identical(s.calibration, _lastCalib)) {
      _lastCalib = s.calibration;
      _applyFocal();
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    _syncVolumeKeys();
    final c = _ctrl;
    // inactive 는 알림 드롭다운·시스템 스크린샷처럼 앱이 보이는 동안에도 온다.
    // 그때 컨트롤러를 버리면 뷰파인더가 검정으로 남는다. 백그라운드에서만 정리.
    if (st == AppLifecycleState.paused ||
        st == AppLifecycleState.hidden ||
        st == AppLifecycleState.detached) {
      if (c != null) {
        _ctrl = null;
        _syncVolumeKeys();
        if (mounted) setState(() {});
        c.dispose();
      }
    } else if (st == AppLifecycleState.resumed && _ctrl == null) {
      if (_current != null) _open(_current!);
    }
  }

  Future<void> _init() async {
    _slowTimer?.cancel();
    _slowOpen = false;
    _slowTimer = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _slowOpen = true);
    });
    try {
      _cameras = await availableCameras();
    } on CameraException catch (e) {
      setState(() => _error = l.errNoCamera(e.code));
      return;
    }
    if (_cameras.isEmpty) {
      setState(() => _error = l.errNoCameras);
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
    final known = backs
        .where((c) => c.lensType != CameraLensType.unknown)
        .toList();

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
              eq =
                  s.lenses.where((l) => l.kind == kind).firstOrNull?.eq ??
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
                primary: kind == LensKind.wide,
              ),
            );
          }(),
      ];
    }

    // 안드로이드: 첫 후면 카메라 = 논리 카메라(줌으로 렌즈 자동 전환), 나머지는 자동 감지 값으로.
    final primaryRaw = cal?.raw
        .where((c) => c.id == backs.first.name)
        .firstOrNull;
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
          logical:
              isPrimary &&
              (primaryRaw == null ||
                  primaryRaw.logical ||
                  (primaryRaw.zoomMin ?? 1) < 1),
        ),
      ));
    }
    return out;
  }

  /// 목표 화각에 쓸 카메라와 그 렌즈 정보.
  (CameraDescription, LensInfo) _cameraFor(int focal) {
    if (_front) {
      final f = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras.first,
      );
      final eq = s.calibration?.eqForCameraId(f.name) ?? 24;
      final (mn, mx) = _zoomRanges[f.name] ?? (1.0, 4.0);
      return (
        f,
        LensInfo(
          id: f.name,
          eqFocal: eq,
          minZoom: mn,
          maxZoom: mx,
          primary: true,
        ),
      );
    }
    final lenses = _backLenses();
    if (lenses.isEmpty) {
      final c = _cameras.first;
      return (
        c,
        LensInfo(
          id: c.name,
          eqFocal: s.wideEq,
          minZoom: _minZoom,
          maxZoom: _maxZoom,
          primary: true,
        ),
      );
    }
    final chosen = FocalMapper.selectCamera(
      lenses.map((e) => e.$2).toList(),
      focal.toDouble(),
    );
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
      logical: true,
    ),
    lenses: s.lenses,
  );

  Future<void> _open(CameraDescription cam) async {
    final old = _ctrl;
    _ctrl = null;
    _syncVolumeKeys();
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
      setState(
        () => _error = e.code == 'CameraAccessDenied'
            ? l.errPermission
            : l.errOpen(e.code),
      );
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
    _syncVolumeKeys();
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
    // 전면 카메라: 화각 링 비활성 → 렌즈 그대로 (줌 1, 크롭 없음)
    final plan = FocalMapper.planWithCalibration(
      targetEq: _front
          ? camLens.eqFocal * math.max(1.0, _minZoom)
          : s.focal.toDouble(),
      camera: camLens,
      lenses: _front ? const [] : s.lenses,
    );
    try {
      await c.setZoomLevel(plan.zoom);
    } catch (_) {}
    if (mounted) setState(() => _plan = plan);
  }

  Future<void> _selectFocal(int f) async {
    if (s.focalLocked(f)) {
      _openPro(ProReasonLens(f));
      return;
    }
    await s.setFocal(f);
    await _applyFocal();
  }

  /// 셔터 발사 (버튼 onTapUp / 볼륨 키): heavyImpact + 셔터음 + 60ms 블랙아웃 → takePicture.
  void _fire() {
    final c = _ctrl;
    final demo = widget.demoPreview != null;
    if (_firing || _busy || (!demo && (c == null || !c.value.isInitialized))) {
      return;
    }
    _firing = true;
    FcHaptics.heavy();
    if (s.shutterSoundOn) {
      DeviceService.playShutterSound(enforced: s.shutterEnforced);
    }
    if (MediaQuery.maybeDisableAnimationsOf(context) != true) {
      setState(() => _blackout = true);
      Timer(FcMotion.blackout, () {
        if (mounted) setState(() => _blackout = false);
      });
    }
    if (demo) {
      _firing = false;
    } else {
      _shoot();
    }
  }

  Future<void> _shoot() async {
    final c = _ctrl;
    if (c == null || _busy || !c.value.isInitialized) return;
    setState(() => _busy = true);
    final plan = _plan;
    final preset = s.selected;
    try {
      final shot = await c.takePicture();
      if (mounted) {
        setState(() {
          _busy = false;
          _firing = false;
          _processing++;
        });
      } else {
        _busy = false;
        _firing = false;
      }
      _develop(shot, preset, plan);
    } catch (e) {
      _firing = false;
      setState(() => _busy = false);
      _fail();
    }
  }

  void _fail() {
    FcHaptics.error();
    _failTimer?.cancel();
    setState(() => _failed = true);
    _failTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _failed = false);
    });
  }

  ShotMeta _meta(Preset preset, ZoomPlan? plan) => ShotMeta(
    focal: _front ? (plan?.effectiveFocal.round() ?? s.focal) : s.focal,
    effectiveFocal: plan?.effectiveFocal.round() ?? s.focal,
    lens: _front ? '전면' : (plan?.lens?.kind.label ?? ''),
    digital: plan?.digital ?? 1,
    crop: plan?.cropFactor ?? 1,
    presetId: preset.id,
    presetName: presetName(l, preset),
    takenAt: DateTime.now(),
  );

  /// 촬영본을 아이솔레이트에서 현상(+EXIF 기록) → 앱 폴더 저장 → 색인 → 갤러리 저장.
  Future<void> _develop(XFile shot, Preset preset, ZoomPlan? plan) async {
    try {
      final meta = _meta(preset, plan);
      final bytes = await shot.readAsBytes();
      final opts = ProcessOptions(
        params: preset.params,
        cropFactor: plan?.cropFactor ?? 1,
        maxLongEdge: s.maxLongEdge,
        jpegQuality: s.jpegQuality,
        seed: DateTime.now().millisecond,
        description: meta.exifDescription,
        focal35: meta.effectiveFocal,
      );
      final out = await processJpegInIsolate(bytes, opts);
      final dir = Directory(
        '${(await getApplicationDocumentsDirectory()).path}/photos',
      );
      await dir.create(recursive: true);
      final ts = meta.takenAt;
      String two(int v) => v.toString().padLeft(2, '0');
      final name =
          'PL_${ts.year}${two(ts.month)}${two(ts.day)}_${two(ts.hour)}${two(ts.minute)}${two(ts.second)}_${preset.id}';
      final file = File('${dir.path}/$name.jpg');
      await file.writeAsBytes(out, flush: true);
      await s.addRecent(file.path, meta: meta);
      if (mounted) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          l.saved,
          TextDirection.ltr,
        );
      }
      await _copyToGallery(file.path);
      try {
        await File(shot.path).delete();
      } catch (_) {}
    } catch (e) {
      debugPrint('develop failed: $e');
      _fail();
    } finally {
      if (mounted) setState(() => _processing--);
    }
  }

  Future<void> _copyToGallery(String path) async {
    try {
      if (!await Gal.hasPermission(toAlbum: true)) {
        await Gal.requestPermission(toAlbum: true);
      }
      await Gal.putImage(path, album: kAlbum);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l.gallerySaveFailed),
          action: SnackBarAction(
            label: l.retry,
            onPressed: () => _copyToGallery(path),
          ),
        ),
      );
    }
  }

  Future<void> _flip() async {
    if (_cameras.length < 2) return;
    _front = !_front;
    setState(() => _flipping = true);
    await _open(_cameraFor(s.focal).$1);
    await Future<void>.delayed(FcMotion.blackout);
    if (mounted) setState(() => _flipping = false);
  }

  Future<void> _cycleFlash() async {
    FcHaptics.light();
    const order = [FlashMode.off, FlashMode.auto, FlashMode.always];
    _flash = order[(order.indexOf(_flash) + 1) % order.length];
    try {
      await _ctrl?.setFlashMode(_flash);
    } catch (_) {}
    setState(() {});
  }

  Future<void> _onTapPreview(TapUpDetails d, Size box) async {
    FcHaptics.light();
    final p = Offset(
      d.localPosition.dx / box.width,
      d.localPosition.dy / box.height,
    );
    _focusTimer?.cancel();
    setState(() {
      _focusPoint = d.localPosition;
      _focusSerial++;
    });
    _focusTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _focusPoint = null);
    });
    final c = _ctrl;
    if (c == null) return;
    try {
      await c.setFocusPoint(p);
      await c.setExposurePoint(p);
    } catch (_) {}
  }

  void _openPro([ProReason? reason]) {
    setState(() {
      _filmSheetOpen = false;
      _proReason = reason;
      _proOpen = true;
    });
  }

  /// 좌우 스와이프·화살표: 지금 쓸 수 있는 필름만 순환 (잠긴 필름에서 시트가 튀어나오지 않게).
  void _cycleFilm(int dir) {
    final list = s.usablePresets;
    if (list.isEmpty) return;
    final i = list.indexWhere((p) => p.id == s.selectedId);
    final next = list[((i < 0 ? 0 : i) + dir) % list.length];
    FcHaptics.tick();
    s.select(next.id);
  }

  void _openEditor([Preset? p]) {
    if (s.editorLocked) {
      _openPro(const ProReasonEditor());
      return;
    }
    Navigator.of(context).push(
      FcPageRoute(
        builder: (_) => EditorScreen(state: s, initial: p ?? s.selected),
      ),
    );
  }

  void _newFilter() => _openEditor(
    Preset(
      id: AppState.newId(),
      name: l.myFilterDefault,
      params: s.selected.params,
    ),
  );

  void _openSheet() => setState(() => _filmSheetOpen = true);

  bool _onKey(KeyEvent e) {
    if (e.logicalKey != LogicalKeyboardKey.audioVolumeUp &&
        e.logicalKey != LogicalKeyboardKey.audioVolumeDown) {
      return false;
    }
    final intercept = _interceptVolumeKeys;
    if (!intercept) return false; // 설정·편집·카메라 미준비: 시스템 음량
    if (fireVolumeShutter(
          intercepting: intercept,
          sheetOpen: _sheetOpen,
          repeat: e is KeyRepeatEvent,
        ) &&
        e is KeyDownEvent) {
      _fire();
    }
    return true; // 촬영 화면에서는 음량이 바뀌지 않도록 소비 (반복·업 포함)
  }

  // ---------------- 화면 ----------------

  @override
  Widget build(BuildContext context) {
    final preset = s.selected;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: FcColors.bg,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: FcColors.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: FcColors.bg,
        body: PopScope(
          canPop: !_filmSheetOpen && !_proOpen,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            setState(() {
              if (_proOpen) {
                _proOpen = false;
                _proReason = null;
              } else {
                _filmSheetOpen = false;
              }
            });
          },
          child: Stack(
            children: [
              SafeArea(
                bottom: false,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final w = c.maxWidth;
                    final vfH = w * 4 / 3;
                    const top = 48.0, strip = 32.0, ring = 64.0, plate = 48.0;
                    var deck = 110.0;
                    var extra =
                        c.maxHeight - (top + vfH + strip + ring + plate + deck);
                    var overlayStrip = false;
                    if (extra < 0) {
                      // 낮은 화면: 셔터 데크 96 까지 줄이고, 그래도 모자라면 정보 스트립을 뷰파인더 안쪽에 겹친다.
                      final cut = math.min(14.0, -extra);
                      deck -= cut;
                      extra += cut;
                      if (extra < 0) {
                        overlayStrip = true;
                        extra += strip;
                      }
                      if (extra < 0) extra = 0;
                    }
                    final infoStrip = InfoStrip(
                      target: s.focal,
                      plan: _plan,
                      front: _front,
                      processing: _processing,
                      failed: _failed,
                      shotsToday: s.shotsToday,
                      background: overlayStrip ? FcColors.readoutPlate : null,
                    );
                    return Column(
                      children: [
                        _topBar(),
                        SizedBox(height: extra / 3),
                        SizedBox(
                          width: w,
                          height: vfH,
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: _viewfinder(preset, Size(w, vfH)),
                              ),
                              if (overlayStrip)
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  child: infoStrip,
                                ),
                            ],
                          ),
                        ),
                        if (!overlayStrip) infoStrip,
                        SizedBox(
                          height: ring,
                          child: FocalRing(
                            values: kFocalLengths,
                            selected: s.focal,
                            enabled: !_front,
                            limitedValue: (_plan?.limitedWide ?? false)
                                ? s.focal
                                : null,
                            onChanged: _selectFocal,
                            lockedValues: {
                              for (final v in kFocalLengths)
                                if (s.focalLocked(v)) v,
                            },
                            onLocked: (v) => _openPro(ProReasonLens(v)),
                          ),
                        ),
                        FilmPlate(
                          name: presetName(l, preset),
                          mine: !preset.builtIn,
                          onOpen: _openSheet,
                          onEdit: () => _openEditor(),
                          onPrev: () => _cycleFilm(-1),
                          onNext: () => _cycleFilm(1),
                        ),
                        SizedBox(height: extra * 2 / 3),
                        SizedBox(height: deck, child: _deck(w)),
                      ],
                    );
                  },
                ),
              ),
              if (_filmSheetOpen)
                InRouteBottomSheet(
                  height: MediaQuery.sizeOf(context).height * 0.665,
                  onDismiss: () => setState(() => _filmSheetOpen = false),
                  child: Material(
                    color: FcColors.surface1,
                    child: FilmSheet(
                      state: s,
                      onSelect: (p) {
                        FcHaptics.tick();
                        s.select(p.id);
                        setState(() => _filmSheetOpen = false);
                      },
                      onEdit: (p) {
                        setState(() => _filmSheetOpen = false);
                        _openEditor(p);
                      },
                      onNew: () {
                        setState(() => _filmSheetOpen = false);
                        _newFilter();
                      },
                      onClose: () => setState(() => _filmSheetOpen = false),
                      onLocked: (p) => _openPro(ProReasonFilm(p)),
                    ),
                  ),
                ),
              if (_proOpen)
                InRouteBottomSheet(
                  onDismiss: () => setState(() {
                    _proOpen = false;
                    _proReason = null;
                  }),
                  child: Material(
                    color: FcColors.surface1,
                    child: ProSheet(
                      state: s,
                      reason: _proReason,
                      onClose: () => setState(() {
                        _proOpen = false;
                        _proReason = null;
                      }),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final (icon, text) = switch (_flash) {
      FlashMode.off => (FcIconData.flashOff, 'OFF'),
      FlashMode.auto => (FcIconData.flashAuto, 'AUTO'),
      _ => (FcIconData.flashOn, 'ON'),
    };
    final flashValue = switch (_flash) {
      FlashMode.off => l.flashOff,
      FlashMode.auto => l.flashAuto,
      _ => l.flashOn,
    };
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: 4),
          FcPress(
            width: 72,
            onTap: _front ? null : _cycleFlash,
            semanticLabel: l.flash,
            semanticValue: flashValue,
            semanticHint: l.tapToChange,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FcIcon(icon, size: 20),
                const SizedBox(width: 4),
                Text(
                  text,
                  style: FcText.readout.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: _flash == FlashMode.always
                        ? FcColors.signal
                        : FcColors.ink,
                  ),
                ),
              ],
            ),
          ),
          FcPress(
            onTap: () {
              FcHaptics.light();
              s.setShowGrid(!s.showGrid);
            },
            semanticLabel: l.grid,
            toggled: s.showGrid,
            child: FcIcon(
              s.showGrid ? FcIconData.grid : FcIconData.gridOff,
              color: s.showGrid ? FcColors.ink : FcColors.mute,
            ),
          ),
          Expanded(
            child: ExcludeSemantics(
              child: Center(
                child: Text(
                  l.brandEngrave,
                  style: FcText.engrave.copyWith(letterSpacing: 3),
                ),
              ),
            ),
          ),
          FcIconButton(
            FcIconData.tune,
            onTap: () => _openEditor(),
            label: l.editFilter,
          ),
          FcIconButton(
            FcIconData.settings,
            onTap: () => Navigator.of(context)
                .push(FcPageRoute(builder: (_) => SettingsScreen(state: s))),
            label: l.settings,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }

  Widget _viewfinder(Preset preset, Size size) {
    final c = _ctrl;
    final demo = widget.demoPreview;
    final plan = _plan;
    Widget? preview;
    if (_error != null) {
      return Container(
        color: FcColors.bg,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const FcIcon(FcIconData.noPhoto, size: 32, color: FcColors.mute),
            const SizedBox(height: 12),
            Text(
              _error!,
              textAlign: TextAlign.center,
              style: FcText.body.copyWith(color: FcColors.mute),
            ),
            const SizedBox(height: 12),
            FcOutlineButton(
              l.retry,
              onTap: () {
                setState(() => _error = null);
                _init();
              },
            ),
          ],
        ),
      );
    }
    if (demo != null) {
      preview = demo;
    } else if (c != null && c.value.isInitialized && !_flipping) {
      final ps = c.value.previewSize;
      // 세로 화면: 프리뷰 가로/세로를 바꿔 cover 로 채움
      final pw = ps == null ? 3.0 : math.min(ps.width, ps.height);
      final ph = ps == null ? 4.0 : math.max(ps.width, ps.height);
      preview = FittedBox(
        fit: BoxFit.cover,
        clipBehavior: Clip.hardEdge,
        child: SizedBox(width: pw, height: ph, child: CameraPreview(c)),
      );
    }
    final frac = plan == null || _front ? 1.0 : FocalMapper.frameFraction(plan);
    return Semantics(
      label: l.viewfinder,
      hint: l.viewfinderHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: preview == null ? null : (d) => _onTapPreview(d, size),
        onHorizontalDragStart: (d) => _swipeStart = d.globalPosition,
        onHorizontalDragUpdate: (d) => _swipeLast = d.globalPosition,
        onHorizontalDragEnd: (d) {
          final st = _swipeStart, last = _swipeLast;
          _swipeStart = _swipeLast = null;
          if (st == null || last == null) return;
          final dx = last.dx - st.dx, dy = (last.dy - st.dy).abs();
          final v = d.primaryVelocity ?? 0;
          if (dx.abs() >= 48 && v.abs() >= 300 && dy < 32) {
            _cycleFilm(dx < 0 ? 1 : -1);
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: FcColors.bg),
            if (preview != null)
              ClipRect(
                child: FilmLook(params: preset.params, child: preview),
              ),
            IgnorePointer(
              child: CustomPaint(
                painter: FrameLinesPainter(
                  grid: s.showGrid && preview != null,
                  corners: s.frameCornersOn || preview == null,
                  frameFraction: frac,
                  cropFactor: plan?.cropFactor ?? 1,
                  cropLabel: l.saveArea(
                    (plan?.cropFactor ?? 1).toStringAsFixed(2),
                  ),
                ),
              ),
            ),
            if (preview == null && _slowOpen)
              Center(
                child: Text(
                  l.preparing,
                  style: FcText.caption.copyWith(color: FcColors.mute),
                ),
              ),
            if (_focusPoint != null)
              Positioned(
                left: _focusPoint!.dx - 36,
                top: _focusPoint!.dy - 36,
                width: 72,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_focusSerial),
                  tween: Tween(begin: 72, end: 64),
                  duration: FcMotion.of(context, FcMotion.focusIn),
                  curve: Curves.easeOut,
                  builder: (_, v, _) => Padding(
                    padding: EdgeInsets.only(top: (72 - v) / 2),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: FocusMark(size: v),
                    ),
                  ),
                ),
              ),
            if (_blackout) const ColoredBox(color: FcColors.bg),
          ],
        ),
      ),
    );
  }

  Widget _deck(double w) {
    final last = s.recent.isNotEmpty ? s.recent.first : null;
    Widget thumb;
    if (widget.demoThumbnail != null) {
      thumb = widget.demoThumbnail!;
    } else if (last != null) {
      thumb = Image.file(
        File(last),
        fit: BoxFit.cover,
        cacheWidth: 160,
        gaplessPlayback: true,
      );
    } else {
      thumb = const Center(
        child: FcIcon(FcIconData.image, size: 18, color: FcColors.mute),
      );
    }
    return Stack(
      children: [
        Positioned(
          left: 64 - 28,
          top: 48 - 28,
          width: 56,
          height: 56,
          child: Semantics(
            button: true,
            label: last == null && widget.demoThumbnail == null
                ? l.noRecentPhotos
                : l.recentPhotos,
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context)
                  .push(FcPageRoute(builder: (_) => GalleryScreen(state: s))),
              child: Center(
                child: Container(
                  width: 48,
                  height: 48,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    border: Border.all(color: FcColors.line2),
                  ),
                  child: thumb,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: w / 2 - 40,
          top: 48 - 40,
          child: ShutterButton(onFire: _fire, busy: _busy),
        ),
        Positioned(
          left: w - 64 - 24,
          top: 48 - 24,
          child: FcPress(
            onTap: _cameras.length > 1 || widget.demoPreview != null
                ? _flip
                : null,
            semanticLabel: l.switchCamera,
            semanticValue: _front ? l.front : l.back_,
            child: const FcIcon(FcIconData.cameraSwitch, size: 24),
          ),
        ),
      ],
    );
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import '../core/pro.dart';
import '../core/shutter_policy.dart';
import 'device_service.dart';
import '../core/presets.dart';
import 'pro_service.dart';

/// 저장 해상도 옵션 (긴 변 기준 픽셀, null = 원본).
const List<int?> kResolutionOptions = [null, 4096, 2048];

/// 기본 저장 해상도: 긴 변 4096px (약 12.6MP @3:4). 저가 폰 메모리·현상 시간 안전값.
/// '원본'은 설정에서 누구나(무료 포함) 고를 수 있다 — 성능 옵션이라 Pro 로 팔지 않는다.
const int kDefaultMaxLongEdge = 4096;

/// 앱 전역 상태: 프리셋·설정·최근 사진. shared_preferences 에 JSON 으로 저장.
class AppState extends ChangeNotifier {
  static const _kCustom = 'custom_presets_v1';
  static const _kSelected = 'selected_preset';
  static const _kBase = 'base_focal';
  static const _kFocal = 'focal';
  static const _kRes = 'max_long_edge';
  static const _kQuality = 'jpeg_quality';
  static const _kGrid = 'show_grid';
  static const _kRecent = 'recent_photos';
  static const _kManual = 'manual_override';
  static const _kHaptics = 'haptics_on';
  static const _kCorners = 'frame_corners_on';
  static const _kVolume = 'volume_key_shutter';
  static const _kShotsToday = 'shots_today';
  static const _kShotsDate = 'shots_date';
  static const _kIndex = 'shot_index_v1';

  /// 테스트에서 날짜를 바꿀 수 있게.
  static DateTime Function() clock = DateTime.now;

  final SharedPreferences _prefs;

  /// Pro 1회 구매 상태 (구매·복원). 기본은 스토어 없음(테스트·데모).
  late final ProService pro;

  AppState(
    this._prefs, {
    ProStore store = const UnavailableProStore(),
    bool? allowDebugPro,
  }) {
    pro = ProService(_prefs, store: store, allowDebugOverride: allowDebugPro);
    _load();
    _wasPro = pro.isPro;
    pro.addListener(_onPro);
  }

  bool _wasPro = false;

  /// Pro 여부 (UI 잠금 판단).
  bool get isPro => pro.isPro;

  bool focalLocked(int mm) => ProGate.focalLocked(mm, pro: isPro);
  bool filmLocked(Preset p) => ProGate.filmLocked(p, pro: isPro);
  bool get editorLocked => ProGate.editorLocked(pro: isPro);

  /// 지금 쓸 수 있는 필름 (좌우 스와이프 순환용).
  List<Preset> get usablePresets => [
    for (final p in allPresets)
      if (!filmLocked(p)) p,
  ];

  void _onPro() {
    final now = pro.isPro;
    if (now != _wasPro) {
      _wasPro = now;
      if (!now) _clampToFree();
    }
    notifyListeners();
  }

  /// Pro 가 아니면 잠긴 화각·필름이 선택돼 있지 않도록 무료 기본값으로 되돌린다 (환불·디버그 해제).
  void _clampToFree() {
    if (focalLocked(focal)) {
      focal = 35;
      _prefs.setInt(_kFocal, focal);
    }
    if (filmLocked(selected)) {
      selectedId = 'std';
      _prefs.setString(_kSelected, selectedId);
    }
  }

  @override
  void dispose() {
    pro.removeListener(_onPro);
    pro.dispose();
    super.dispose();
  }

  List<Preset> customPresets = [];
  String selectedId = 'std';
  double baseFocal = 26;
  int focal = 35;
  int? maxLongEdge;
  int jpegQuality = 92;
  bool showGrid = true;
  List<String> recent = [];

  /// 햅틱 (설정, 기본 켬). [FcHaptics.enabled] 에 반영은 UI 쪽에서.
  bool hapticsOn = true;

  /// 프레임 라인 코너 표시 (기본 켬).
  bool frameCornersOn = true;

  /// 볼륨 키 셔터 (기본 켬).
  bool volumeKeyShutter = true;

  /// 앱 설정에서 셔터음을 끄는 옵션은 없다.
  /// - 강제 지역/기기(한국·일본, mustPlayShutterSound): 기본 카메라와 같은 크기로 항상 냄.
  /// - 그 외: 벨소리 모드에서만 기본 카메라와 같은 크기로, 무음·진동에서는 무음.
  /// 지역 판단은 lib/core/shutter_policy.dart.
  bool get shutterSoundOn => true;

  /// 셔터음 지역. 시작할 때는 기기 언어 설정으로 추정하고, 네이티브 단서가 오면 [setShutterRegion] 으로 바뀐다.
  ShutterRegion shutterRegion = ShutterRegion.unknown;

  ShutterSoundMode get shutterSoundMode => shutterRegion.mode;
  bool get shutterEnforced => shutterSoundMode == ShutterSoundMode.enforced;

  void setShutterRegion(ShutterRegion r) {
    if (r.country == shutterRegion.country &&
        r.source == shutterRegion.source &&
        r.deviceForcesShutter == shutterRegion.deviceForcesShutter) {
      return;
    }
    shutterRegion = r;
    notifyListeners();
  }

  /// 네이티브 단서로 지역을 다시 판단한다. 단서가 하나도 없으면 지금 추정을 유지.
  Future<void> refreshShutterRegion(Future<RegionHints> Function() load) async {
    final r = resolveShutterRegion(await load());
    // 국가는 몰라도 기기가 셔터음을 강제하면 반영한다.
    if (r.source != RegionSource.unknown || r.deviceForcesShutter == true) {
      setShutterRegion(r);
    }
  }

  int _shotsToday = 0;
  String _shotsDate = '';

  /// 사진별 촬영 정보 (경로 → 메타). 앱 쪽 JSON 색인.
  Map<String, ShotMeta> shotIndex = {};

  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 오늘 이 앱으로 찍은 장수 (자정에 초기화).
  int get shotsToday => _shotsDate == dateKey(clock()) ? _shotsToday : 0;

  /// 카운터 표기: 두 자리, 100 이상은 99+.
  static String counterText(int n) =>
      n >= 100 ? '99+' : n.toString().padLeft(2, '0');

  /// 수동 보정 강제 (기기 표/자동 감지 무시하고 [baseFocal] 사용).
  bool manualOverride = false;

  /// 기기별 렌즈 보정 결과 (앱 시작 후 비동기로 채워짐).
  CameraCalibration? calibration;

  /// 줌 1.0 의 35mm 환산: 보정 결과 우선, 없으면 수동 값.
  double get wideEq => calibration?.wideEq ?? baseFocal;

  List<LensSpec> get lenses => calibration?.lenses ?? const [];

  void setCalibration(CameraCalibration c) {
    calibration = c;
    notifyListeners();
  }

  bool _calibrationStarted = false;

  /// 기기 표 → 자동 감지 → 수동 순으로 보정값을 (다시) 계산.
  Future<void> recalibrate() async {
    _calibrationStarted = true;
    final c = await DeviceService.calibrate(
      manualWideEq: baseFocal,
      forceManual: manualOverride,
    );
    setCalibration(c);
  }

  Future<void> setManualOverride(bool v) async {
    manualOverride = v;
    notifyListeners();
    await _prefs.setBool(_kManual, v);
    if (_calibrationStarted) await recalibrate();
  }

  List<Preset> get allPresets => [...kBuiltInPresets, ...customPresets];

  Preset get selected => allPresets.firstWhere(
    (p) => p.id == selectedId,
    orElse: () => kBuiltInPresets.first,
  );

  void _load() {
    final raw = _prefs.getString(_kCustom);
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List).cast<Map>();
        customPresets = list
            .map((e) => Preset.fromJson(e.cast<String, dynamic>()))
            .toList();
      } catch (e) {
        debugPrint('preset load failed: $e');
      }
    }
    selectedId = _prefs.getString(_kSelected) ?? 'std';
    baseFocal = _prefs.getDouble(_kBase) ?? 26;
    focal = _prefs.getInt(_kFocal) ?? 35;
    if (!kFocalLengths.contains(focal)) focal = 35;
    final res = _prefs.getInt(_kRes) ?? kDefaultMaxLongEdge;
    maxLongEdge = res == 0 ? null : res;
    jpegQuality = _prefs.getInt(_kQuality) ?? 92;
    showGrid = _prefs.getBool(_kGrid) ?? true;
    manualOverride = _prefs.getBool(_kManual) ?? false;
    hapticsOn = _prefs.getBool(_kHaptics) ?? true;
    frameCornersOn = _prefs.getBool(_kCorners) ?? true;
    volumeKeyShutter = _prefs.getBool(_kVolume) ?? true;
    if (!pro.isPro) _clampToFree();
    _shotsToday = _prefs.getInt(_kShotsToday) ?? 0;
    _shotsDate = _prefs.getString(_kShotsDate) ?? '';
    final idx = _prefs.getString(_kIndex);
    if (idx != null) {
      try {
        final m = (jsonDecode(idx) as Map).cast<String, dynamic>();
        shotIndex = m.map(
          (k, v) => MapEntry(
            k,
            ShotMeta.fromJson((v as Map).cast<String, dynamic>()),
          ),
        );
      } catch (e) {
        debugPrint('index load failed: $e');
      }
    }
    recent = (_prefs.getStringList(_kRecent) ?? [])
        .where((p) => File(p).existsSync())
        .toList();
  }

  Future<void> _saveCustom() => _prefs.setString(
    _kCustom,
    jsonEncode(customPresets.map((p) => p.toJson()).toList()),
  );

  Future<void> select(String id) async {
    selectedId = id;
    notifyListeners();
    await _prefs.setString(_kSelected, id);
  }

  /// 커스텀 프리셋 저장(추가 또는 수정). 내장 프리셋 id 는 덮어쓸 수 없다.
  Future<Preset> upsertCustom(Preset p) async {
    var preset = p.copyWith(builtIn: false);
    if (preset.builtIn || kBuiltInPresets.any((b) => b.id == preset.id)) {
      preset = preset.copyWith(id: newId());
    }
    final i = customPresets.indexWhere((c) => c.id == preset.id);
    if (i >= 0) {
      customPresets[i] = preset;
    } else {
      customPresets.add(preset);
    }
    selectedId = preset.id;
    notifyListeners();
    await _saveCustom();
    await _prefs.setString(_kSelected, selectedId);
    return preset;
  }

  Future<void> deleteCustom(String id) async {
    customPresets.removeWhere((c) => c.id == id);
    if (selectedId == id) selectedId = 'std';
    notifyListeners();
    await _saveCustom();
    await _prefs.setString(_kSelected, selectedId);
  }

  static String newId() => 'c${DateTime.now().microsecondsSinceEpoch}';

  Future<void> setFocal(int f) async {
    focal = f;
    notifyListeners();
    await _prefs.setInt(_kFocal, f);
  }

  Future<void> setBaseFocal(double v) async {
    baseFocal = v;
    notifyListeners();
    await _prefs.setDouble(_kBase, v);
    if (_calibrationStarted &&
        (manualOverride || calibration?.source == CalibrationSource.manual)) {
      await recalibrate();
    }
  }

  Future<void> setMaxLongEdge(int? v) async {
    maxLongEdge = v;
    notifyListeners();
    await _prefs.setInt(_kRes, v ?? 0);
  }

  Future<void> setJpegQuality(int q) async {
    jpegQuality = q;
    notifyListeners();
    await _prefs.setInt(_kQuality, q);
  }

  Future<void> setShowGrid(bool v) async {
    showGrid = v;
    notifyListeners();
    await _prefs.setBool(_kGrid, v);
  }

  Future<void> setHaptics(bool v) async {
    hapticsOn = v;
    notifyListeners();
    await _prefs.setBool(_kHaptics, v);
  }

  Future<void> setFrameCorners(bool v) async {
    frameCornersOn = v;
    notifyListeners();
    await _prefs.setBool(_kCorners, v);
  }

  Future<void> setVolumeKeyShutter(bool v) async {
    volumeKeyShutter = v;
    notifyListeners();
    await _prefs.setBool(_kVolume, v);
  }

  /// 새 사진 추가. [meta] 가 있으면 색인에 저장하고 오늘 장수 +1.
  Future<void> addRecent(String path, {ShotMeta? meta}) async {
    recent.insert(0, path);
    if (recent.length > 30) {
      final drop = recent.sublist(30);
      recent = recent.sublist(0, 30);
      for (final p in drop) {
        shotIndex.remove(p);
        try {
          File(p).deleteSync();
        } catch (_) {}
      }
    }
    final today = dateKey(clock());
    _shotsToday = (_shotsDate == today ? _shotsToday : 0) + 1;
    _shotsDate = today;
    if (meta != null) shotIndex[path] = meta;
    notifyListeners();
    await _prefs.setStringList(_kRecent, recent);
    await _prefs.setInt(_kShotsToday, _shotsToday);
    await _prefs.setString(_kShotsDate, _shotsDate);
    await _saveIndex();
  }

  Future<void> _saveIndex() => _prefs.setString(
    _kIndex,
    jsonEncode(shotIndex.map((k, v) => MapEntry(k, v.toJson()))),
  );

  Future<void> removeRecent(String path) async {
    recent.remove(path);
    shotIndex.remove(path);
    await _saveIndex();
    try {
      File(path).deleteSync();
    } catch (_) {}
    notifyListeners();
    await _prefs.setStringList(_kRecent, recent);
  }
}

/// 사진 한 장의 촬영 정보 (EXIF 에도 같은 내용을 쓴다).
class ShotMeta {
  final int focal; // 선택한 화각 (mm)
  final int effectiveFocal; // 실제 환산 화각
  final String lens; // 렌즈 이름 (초광각/광각/망원/전면)
  final double digital; // 디지털 배율
  final double crop; // 저장 크롭 배율
  final String presetId;
  final String presetName;
  final DateTime takenAt;

  const ShotMeta({
    required this.focal,
    required this.effectiveFocal,
    required this.lens,
    required this.digital,
    required this.crop,
    required this.presetId,
    required this.presetName,
    required this.takenAt,
  });

  Map<String, dynamic> toJson() => {
    'focal': focal,
    'eff': effectiveFocal,
    'lens': lens,
    'digital': digital,
    'crop': crop,
    'preset': presetId,
    'presetName': presetName,
    'at': takenAt.toIso8601String(),
  };

  factory ShotMeta.fromJson(Map<String, dynamic> j) => ShotMeta(
    focal: (j['focal'] as num?)?.toInt() ?? 0,
    effectiveFocal: (j['eff'] as num?)?.toInt() ?? 0,
    lens: j['lens'] as String? ?? '',
    digital: (j['digital'] as num?)?.toDouble() ?? 1,
    crop: (j['crop'] as num?)?.toDouble() ?? 1,
    presetId: j['preset'] as String? ?? '',
    presetName: j['presetName'] as String? ?? '',
    takenAt: DateTime.tryParse(j['at'] as String? ?? '') ?? DateTime(2000),
  );

  /// EXIF ImageDescription/UserComment 용 한 줄 (ASCII 만 안전하므로 id 사용).
  String get exifDescription =>
      'Prime Lens Camera ${effectiveFocal}mm (target ${focal}mm) lens=$lensAscii x${digital.toStringAsFixed(2)} crop=${crop.toStringAsFixed(2)} film=$presetId';

  String get lensAscii => switch (lens) {
    '초광각' => 'ultrawide',
    '광각' => 'wide',
    '망원' => 'tele',
    '전면' => 'front',
    _ => lens.isEmpty ? 'unknown' : lens,
  };
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/calibration.dart';
import '../core/focal.dart';
import 'device_service.dart';
import '../core/presets.dart';

/// 저장 해상도 옵션 (긴 변 기준 픽셀, null = 원본).
const List<int?> kResolutionOptions = [null, 4096, 2048];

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
  AppState(this._prefs) {
    _load();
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

  /// 셔터음은 국내 정책상 항상 켬 (끄기 옵션 없음).
  bool get shutterSoundOn => true;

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
    final res = _prefs.getInt(_kRes) ?? 0;
    maxLongEdge = res == 0 ? null : res;
    jpegQuality = _prefs.getInt(_kQuality) ?? 92;
    showGrid = _prefs.getBool(_kGrid) ?? true;
    manualOverride = _prefs.getBool(_kManual) ?? false;
    hapticsOn = _prefs.getBool(_kHaptics) ?? true;
    frameCornersOn = _prefs.getBool(_kCorners) ?? true;
    volumeKeyShutter = _prefs.getBool(_kVolume) ?? true;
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

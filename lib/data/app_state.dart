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
        manualWideEq: baseFocal, forceManual: manualOverride);
    setCalibration(c);
  }

  Future<void> setManualOverride(bool v) async {
    manualOverride = v;
    notifyListeners();
    await _prefs.setBool(_kManual, v);
    if (_calibrationStarted) await recalibrate();
  }

  List<Preset> get allPresets => [...kBuiltInPresets, ...customPresets];

  Preset get selected => allPresets.firstWhere((p) => p.id == selectedId,
      orElse: () => kBuiltInPresets.first);

  void _load() {
    final raw = _prefs.getString(_kCustom);
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List).cast<Map>();
        customPresets =
            list.map((e) => Preset.fromJson(e.cast<String, dynamic>())).toList();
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
    recent = (_prefs.getStringList(_kRecent) ?? [])
        .where((p) => File(p).existsSync())
        .toList();
  }

  Future<void> _saveCustom() => _prefs.setString(
      _kCustom, jsonEncode(customPresets.map((p) => p.toJson()).toList()));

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
    if (_calibrationStarted && (manualOverride ||
        calibration?.source == CalibrationSource.manual)) {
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

  Future<void> addRecent(String path) async {
    recent.insert(0, path);
    if (recent.length > 30) {
      final drop = recent.sublist(30);
      recent = recent.sublist(0, 30);
      for (final p in drop) {
        try {
          File(p).deleteSync();
        } catch (_) {}
      }
    }
    notifyListeners();
    await _prefs.setStringList(_kRecent, recent);
  }

  Future<void> removeRecent(String path) async {
    recent.remove(path);
    try {
      File(path).deleteSync();
    } catch (_) {}
    notifyListeners();
    await _prefs.setStringList(_kRecent, recent);
  }
}

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/focal.dart';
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

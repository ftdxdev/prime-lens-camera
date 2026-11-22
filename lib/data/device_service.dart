import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/calibration.dart';

/// 기기 정보·카메라 특성을 네이티브(Kotlin/Swift)에서 읽어 보정값을 만든다.
class DeviceService {
  static const MethodChannel _ch = MethodChannel('com.aac.primelens/device');
  static DeviceProfileTable? _table;

  static Future<DeviceProfileTable> loadTable() async {
    return _table ??= DeviceProfileTable.parse(
      await rootBundle.loadString('assets/device_profiles.json'),
    );
  }

  static Future<DeviceInfo> deviceInfo() async {
    try {
      final m = await _ch.invokeMapMethod<String, dynamic>('getDeviceInfo');
      if (m != null) {
        return DeviceInfo(
          platform: (m['platform'] as String?) ?? _platform(),
          model: (m['model'] as String?) ?? '알 수 없음',
          manufacturer: (m['manufacturer'] as String?) ?? '',
        );
      }
    } catch (e) {
      debugPrint('getDeviceInfo failed: $e');
    }
    return DeviceInfo(platform: _platform(), model: '알 수 없음');
  }

  static Future<List<CameraChars>> cameraChars() async {
    try {
      final list = await _ch.invokeListMethod<dynamic>(
        'getCameraCharacteristics',
      );
      return (list ?? const [])
          .map((e) => CameraChars.fromMap(e as Map))
          .toList();
    } catch (e) {
      debugPrint('getCameraCharacteristics failed: $e');
      return const [];
    }
  }

  static Future<CameraCalibration> calibrate({
    required double manualWideEq,
    bool forceManual = false,
  }) async {
    final results = await Future.wait([
      deviceInfo(),
      cameraChars(),
      loadTable().then<DeviceProfileTable?>((t) => t).catchError((Object e) {
        debugPrint('device table load failed: $e');
        return null;
      }),
    ]);
    return CameraCalibration.resolve(
      device: results[0] as DeviceInfo,
      chars: results[1] as List<CameraChars>,
      table: results[2] as DeviceProfileTable?,
      manualWideEq: manualWideEq,
      forceManual: forceManual,
    );
  }

  /// 시스템 셔터음 (안드로이드 MediaActionSound / iOS 시스템 사운드). 실패해도 조용히 넘어간다.
  static Future<void> playShutterSound() async {
    try {
      await _ch.invokeMethod<bool>('playShutterSound');
    } catch (e) {
      debugPrint('playShutterSound failed: $e');
    }
  }

  static String _platform() {
    if (kIsWeb) return 'other';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    return 'other';
  }
}

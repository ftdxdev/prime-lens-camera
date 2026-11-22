import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// 번들 셔터음: 짧고(<250ms) 조용한지(피크 ≤ −12 dBFS) 확인 — v0.4.0 "기본 카메라보다 작게".
void main() {
  test('셔터음 WAV: 44.1kHz mono 16bit, 250ms 이하, 피크 −12 dBFS 이하', () {
    final b = File('assets/sounds/shutter.wav').readAsBytesSync();
    final d = ByteData.sublistView(b);
    expect(String.fromCharCodes(b.sublist(0, 4)), 'RIFF');
    expect(d.getUint16(22, Endian.little), 1); // mono
    expect(d.getUint32(24, Endian.little), 44100);
    expect(d.getUint16(34, Endian.little), 16);
    final dataLen = d.getUint32(40, Endian.little);
    final n = dataLen ~/ 2;
    expect(n / 44100, lessThan(0.25));
    var peak = 0;
    for (var i = 0; i < n; i++) {
      peak = math.max(peak, d.getInt16(44 + i * 2, Endian.little).abs());
    }
    final dbfs = 20 * math.log(peak / 32768) / math.ln10;
    expect(dbfs, lessThanOrEqualTo(-12));
    expect(dbfs, greaterThan(-30)); // 너무 작아서 안 들리면 안 됨
  });

  test('pubspec 에 셔터음 에셋 등록', () {
    final pub = File('pubspec.yaml').readAsStringSync();
    expect(pub, contains('assets/sounds/shutter.wav'));
    expect(pub, contains('assets/sounds/shutter_kr.wav'));
  });

  test('한국용 셔터음 WAV: 같은 파형, +8 dB (AOSP 기본 셔터음 크기), 클리핑 없음', () {
    double peakDb(String path) {
      final b = File(path).readAsBytesSync();
      final d = ByteData.sublistView(b);
      expect(d.getUint32(24, Endian.little), 44100);
      final n = d.getUint32(40, Endian.little) ~/ 2;
      expect(n / 44100, lessThan(0.25));
      var peak = 0;
      for (var i = 0; i < n; i++) {
        peak = math.max(peak, d.getInt16(44 + i * 2, Endian.little).abs());
      }
      return 20 * math.log(peak / 32768) / math.ln10;
    }

    final soft = peakDb('assets/sounds/shutter.wav');
    final kr = peakDb('assets/sounds/shutter_kr.wav');
    expect(kr - soft, closeTo(8, 0.2));
    expect(kr, lessThanOrEqualTo(-5)); // 여유 헤드룸, 찢어지는 소리 방지
  });

  test('셔터음 설명 = 실제 동작 (한국 밖: 시스템 음량·무음 모드를 따름)', () {
    // 한국 밖 — 안드로이드: 시스템 효과음 스트림, iOS: ambient 카테고리 → 둘 다 무음 모드에서 조용해짐.
    // 한국 동작은 shutter_region_test.dart.
    final kt = File(
      'android/app/src/main/kotlin/com/aac/primelens/MainActivity.kt',
    ).readAsStringSync();
    expect(kt, contains('USAGE_ASSISTANCE_SONIFICATION'));
    final swift = File('ios/Runner/AppDelegate.swift').readAsStringSync();
    expect(swift, contains('.ambient'));
    final ko =
        jsonDecode(File('lib/l10n/app_ko.arb').readAsStringSync()) as Map;
    final en =
        jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map;
    expect(ko['shutterSoundSub'], contains('무음'));
    expect(ko['shutterSoundSub'], isNot(contains('끌 수 없')));
    expect(en['shutterSoundSub'], contains('silent'));
    expect(en['shutterSoundSub'], isNot(contains('always on')));
  });
}

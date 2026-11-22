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
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('assets/sounds/shutter.wav'),
    );
  });
}

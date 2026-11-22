import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// 출시 자료 점검: 적응형 아이콘, iOS 권한 문구(영·한).
void main() {
  test('안드로이드 적응형 아이콘: XML + 밀도별 전경·모노크롬 108dp', () {
    const res = 'android/app/src/main/res';
    final xml = File('$res/mipmap-anydpi-v26/ic_launcher.xml')
        .readAsStringSync();
    expect(xml, contains('<adaptive-icon'));
    expect(xml, contains('@mipmap/ic_launcher_foreground'));
    expect(xml, contains('@color/ic_launcher_background'));
    expect(xml, contains('<monochrome'));
    for (final (d, k) in [
      ('mdpi', 1.0),
      ('hdpi', 1.5),
      ('xhdpi', 2.0),
      ('xxhdpi', 3.0),
      ('xxxhdpi', 4.0),
    ]) {
      for (final f in ['ic_launcher_foreground', 'ic_launcher_monochrome']) {
        final im = img.decodePng(
          File('$res/mipmap-$d/$f.png').readAsBytesSync(),
        )!;
        expect(im.width, (108 * k).round(), reason: '$d/$f');
        expect(im.height, im.width);
        // 안전 영역(66dp) 밖 모서리는 투명
        expect(im.getPixel(2, 2).a, 0, reason: '$d/$f corner');
      }
      // 레거시 아이콘도 유지 (API 24·25)
      expect(File('$res/mipmap-$d/ic_launcher.png').existsSync(), isTrue);
    }
  });

  test('iOS 권한 문구: en/ko InfoPlist.strings 가 Info.plist 의 키를 모두 덮는다', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    final keys = RegExp(r'<key>(NS\w+UsageDescription)</key>')
        .allMatches(plist)
        .map((m) => m.group(1)!)
        .toSet();
    expect(keys, isNotEmpty);
    for (final lang in ['en', 'ko']) {
      final strings = File('ios/Runner/$lang.lproj/InfoPlist.strings')
          .readAsStringSync();
      for (final k in keys) {
        expect(strings, contains('"$k"'), reason: '$lang $k');
      }
    }
    final en = File('ios/Runner/en.lproj/InfoPlist.strings').readAsStringSync();
    expect(RegExp(r'[가-힣]').hasMatch(en), isFalse);
    final pbx = File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
    expect(pbx, contains('en.lproj/InfoPlist.strings'));
    expect(pbx, contains('InfoPlist.strings in Resources'));
  });
}

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/app_state.dart';
import '../l10n/l10n.dart';
import 'theme/fc_icons.dart';
import 'theme/fc_tokens.dart';
import 'widgets/fc_controls.dart';

/// 앱 안의 최근 사진 보기 (스펙 5.4). 갤러리에도 'Prime Lens' 앨범으로 저장됨.
class GalleryScreen extends StatefulWidget {
  final AppState state;
  const GalleryScreen({super.key, required this.state});

  /// 하단 데이터 각인 줄: `35mm  크롬  2026.11.22  14:03`.
  static String dataLine(ShotMeta? m, String path) {
    final t = m?.takenAt ?? _fromName(path);
    final date = t == null ? '' : dateText(t);
    if (m == null) return date;
    return '${m.effectiveFocal}mm  ${m.presetName}  $date';
  }

  /// 공유 문구: `Prime Lens Camera · 35mm Story · 크롬`.
  static String shareText(L l, ShotMeta? m) {
    if (m == null) return l.appName;
    final alias = focalAlias(l, m.focal);
    return l
        .shareText(alias, l.appName, m.presetName, '${m.effectiveFocal}')
        .replaceAll('  ', ' ');
  }

  static String dateText(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${t.year}.${two(t.month)}.${two(t.day)}  ${two(t.hour)}:${two(t.minute)}';
  }

  static DateTime? _fromName(String path) {
    final r = RegExp(r'(?:PL|FC)_(\d{4})(\d{2})(\d{2})_(\d{2})(\d{2})(\d{2})')
        .firstMatch(path);
    if (r == null) return null;
    int g(int i) => int.parse(r.group(i)!);
    return DateTime(g(1), g(2), g(3), g(4), g(5), g(6));
  }

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  int _index = 0;
  L get l => l10n(context);
  bool _chrome = true;

  Future<void> _delete(String path) async {
    final ok = await fcConfirm(
      context,
      title: l.deletePhotoTitle,
      body: l.deletePhotoBody(kAlbum),
      ok: l.deletePhotoOk,
    );
    if (!ok) return;
    await widget.state.removeRecent(path);
    FcHaptics.light();
    if (!mounted) return;
    setState(() {
      if (_index >= widget.state.recent.length) {
        _index = (widget.state.recent.length - 1).clamp(0, 1 << 30);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final list = widget.state.recent;
    final pad = MediaQuery.paddingOf(context);
    const barBg = Color(0xB80E0E0D);
    if (list.isEmpty) {
      return Scaffold(
        backgroundColor: FcColors.bg,
        appBar: AppBar(
          leading: FcIconButton(
            FcIconData.back,
            onTap: () => Navigator.of(context).maybePop(),
            label: l.back,
          ),
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.noPhotosYet,
                style: FcText.body.copyWith(color: FcColors.mute),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(l.goShoot),
              ),
            ],
          ),
        ),
      );
    }
    final path = list[_index.clamp(0, list.length - 1)];
    final m = widget.state.shotIndex[path];
    return Scaffold(
      backgroundColor: FcColors.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => setState(() => _chrome = !_chrome),
              child: PageView.builder(
                itemCount: list.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => InteractiveViewer(
                  maxScale: 4,
                  child: Center(
                    child: Image.file(File(list[i]), fit: BoxFit.contain),
                  ),
                ),
              ),
            ),
          ),
          if (_chrome) ...[
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: Container(
                color: barBg,
                padding: EdgeInsets.only(top: pad.top),
                height: 48 + pad.top,
                child: Row(
                  children: [
                    const SizedBox(width: 4),
                    FcIconButton(
                      FcIconData.back,
                      onTap: () => Navigator.of(context).maybePop(),
                      label: l.back,
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${(_index + 1).toString().padLeft(2, '0')} / ${list.length.toString().padLeft(2, '0')}',
                          style: FcText.readout13,
                        ),
                      ),
                    ),
                    FcIconButton(
                      FcIconData.delete,
                      onTap: () => _delete(path),
                      label: l.deleteFromApp,
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: barBg,
                padding: EdgeInsets.only(bottom: pad.bottom, left: 16),
                height: 56 + pad.bottom,
                child: Row(
                  children: [
                    Expanded(
                      child: m == null
                          ? Text(
                              GalleryScreen.dataLine(null, path),
                              style: FcText.readout,
                            )
                          : Text.rich(
                              TextSpan(
                                children: [
                                  TextSpan(
                                    text: '${m.effectiveFocal}mm  ',
                                    style: FcText.readout.copyWith(
                                      color: FcColors.ink,
                                    ),
                                  ),
                                  TextSpan(
                                    text: '${m.presetName}  ',
                                    style: FcText.readout.copyWith(
                                      color: FcColors.ink,
                                    ),
                                  ),
                                  TextSpan(
                                    text: GalleryScreen.dateText(m.takenAt),
                                    style: FcText.readout,
                                  ),
                                ],
                              ),
                            ),
                    ),
                    FcIconButton(
                      FcIconData.share,
                      onTap: () => SharePlus.instance.share(
                        ShareParams(
                          files: [XFile(path)],
                          text: GalleryScreen.shareText(l, m),
                        ),
                      ),
                      label: l.share,
                    ),
                    const SizedBox(width: 4),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

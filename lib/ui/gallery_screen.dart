import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../data/app_state.dart';

/// 앱 안의 최근 사진 보기 (갤러리에도 '포칼캠' 앨범으로 저장됨).
class GalleryScreen extends StatefulWidget {
  final AppState state;
  const GalleryScreen({super.key, required this.state});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final list = widget.state.recent;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(list.isEmpty ? '최근 사진' : '${_index + 1} / ${list.length}'),
        actions: [
          if (list.isNotEmpty)
            IconButton(
              tooltip: '앱에서 삭제',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                await widget.state.removeRecent(list[_index]);
                if (!mounted) return;
                setState(() {
                  if (_index >= widget.state.recent.length) {
                    _index = (widget.state.recent.length - 1).clamp(0, 1 << 30);
                  }
                });
              },
            ),
        ],
      ),
      body: list.isEmpty
          ? const Center(
              child: Text('아직 사진이 없어요',
                  style: TextStyle(color: Colors.white54)))
          : PageView.builder(
              itemCount: list.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (_, i) => InteractiveViewer(
                child: Center(child: Image.file(File(list[i]))),
              ),
            ),
    );
  }
}

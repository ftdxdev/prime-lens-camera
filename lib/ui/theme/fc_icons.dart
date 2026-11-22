// 각진 선 아이콘 (24 그리드, 선 1.5dp, square cap, miter, 채움 없음) — 스펙 4장.
// 경로는 design/source/gen.py 의 ICON 사전을 옮기고 필요한 것을 추가했다.
import 'package:material_ui/material_ui.dart';

import 'fc_tokens.dart';

enum FcIconData {
  flashOff,
  flashAuto,
  flashOn,
  grid,
  gridOff,
  tune,
  settings,
  cameraSwitch,
  back,
  close,
  expandLess,
  expandMore,
  chevronLeft,
  chevronRight,
  image,
  edit,
  add,
  delete,
  share,
  noPhoto,
  lock,
}

const _bolt = 'M13 3 6 13h5l-1 8 7-10h-5l1-8z';
const _gridP = 'M4 4h16v16H4z M9.33 4v16M14.66 4v16M4 9.33h16M4 14.66h16';
const Map<FcIconData, String> _paths = {
  FcIconData.flashOff: '$_bolt M4 4l16 16',
  FcIconData.flashAuto:
      'M11 3 4 13h5l-1 8 7-10h-5l1-8z M16 21l2.5-7 2.5 7 M16.9 18.6h3.2',
  FcIconData.flashOn: _bolt,
  FcIconData.grid: _gridP,
  FcIconData.gridOff: '$_gridP M2 2l20 20',
  FcIconData.tune: 'M4 7h9M17 7h3M4 17h3M11 17h9 M13 5h4v4h-4z M7 15h4v4H7z',
  FcIconData.settings: 'M21.42 10.77 L21.42 13.23 L18.95 13.87 L18.24 15.59 L19.53 17.79 L17.79 19.53 L15.59 18.24 L13.87 18.95 L13.23 21.42 L10.77 21.42 L10.13 18.95 L8.41 18.24 L6.21 19.53 L4.47 17.79 L5.76 15.59 L5.05 13.87 L2.58 13.23 L2.58 10.77 L5.05 10.13 L5.76 8.41 L4.47 6.21 L6.21 4.47 L8.41 5.76 L10.13 5.05 L10.77 2.58 L13.23 2.58 L13.87 5.05 L15.59 5.76 L17.79 4.47 L19.53 6.21 L18.24 8.41 L18.95 10.13Z',
  FcIconData.cameraSwitch:
      'M5 9a7 7 0 0 1 12.5-2.5M19 15a7 7 0 0 1-12.5 2.5 M18 3v4h-4M6 21v-4h4',
  FcIconData.back: 'M20 12H5M11 6l-6 6 6 6',
  FcIconData.close: 'M6 6l12 12M18 6 6 18',
  FcIconData.expandLess: 'M7 14l5-5 5 5',
  FcIconData.expandMore: 'M7 10l5 5 5-5',
  FcIconData.chevronLeft: 'M14 6l-6 6 6 6',
  FcIconData.chevronRight: 'M10 6l6 6-6 6',
  FcIconData.image: 'M4 5h16v14H4z M4 16l5-5 4 4 2-2 5 5',
  FcIconData.edit: 'M5 19h3L19 8l-3-3L5 16v3z',
  FcIconData.add: 'M12 5v14M5 12h14',
  FcIconData.delete: 'M5 7h14M10 7V4h4v3M7 7l1 13h8l1-13M10 11v6M14 11v6',
  FcIconData.share: 'M12 4v11M8 8l4-4 4 4M5 13v7h14v-7',
  FcIconData.noPhoto: 'M3 8h4l2-3h6l2 3h4v11H3z M3 3l18 18',
  FcIconData.lock: 'M6 11h12v9H6z M9 11V8a3 3 0 0 1 6 0v3 M12 15v2',
};

const Map<FcIconData, List<(double, double, double)>> _circles = {
  FcIconData.settings: [(12, 12, 3)],
  FcIconData.image: [(15.5, 9.5, 1.2)],
  FcIconData.noPhoto: [(12, 13, 3.5)],
};

class FcIcon extends StatelessWidget {
  final FcIconData icon;
  final double size;
  final Color color;
  const FcIcon(
    this.icon, {
    super.key,
    this.size = 20,
    this.color = FcColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _IconPainter(icon, color),
      ),
    );
  }
}

class _IconPainter extends CustomPainter {
  final FcIconData icon;
  final Color color;
  _IconPainter(this.icon, this.color);

  static final Map<FcIconData, Path> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.save();
    canvas.scale(s);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth =
          1.5 /
          s // 화면 기준 1.5dp
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    canvas.drawPath(_cache[icon] ??= parseSvgPath(_paths[icon]!), paint);
    for (final c in _circles[icon] ?? const <(double, double, double)>[]) {
      canvas.drawCircle(Offset(c.$1, c.$2), c.$3, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconPainter old) =>
      old.icon != icon || old.color != color;
}

/// 작은 SVG path 파서 (M L H V A Z, 대/소문자, 암시적 반복).
Path parseSvgPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MmLlHhVvAaZz]|-?\d*\.?\d+(?:e-?\d+)?')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();
  var i = 0;
  var cmd = 'M';
  double x = 0, y = 0, sx = 0, sy = 0;
  bool isCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  while (i < tokens.length) {
    if (isCmd(tokens[i])) {
      cmd = tokens[i++];
      if (cmd == 'Z' || cmd == 'z') {
        path.close();
        x = sx;
        y = sy;
        continue;
      }
    }
    final rel = cmd == cmd.toLowerCase();
    switch (cmd.toUpperCase()) {
      case 'M':
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = rel ? 'l' : 'L'; // 이어지는 좌표는 선
      case 'L':
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.lineTo(x, y);
      case 'H':
        final nx = n();
        x = rel ? x + nx : nx;
        path.lineTo(x, y);
      case 'V':
        final ny = n();
        y = rel ? y + ny : ny;
        path.lineTo(x, y);
      case 'A':
        final rx = n(), ry = n(), rot = n();
        final large = n() != 0, sweep = n() != 0;
        final nx = n(), ny = n();
        x = rel ? x + nx : nx;
        y = rel ? y + ny : ny;
        path.arcToPoint(
          Offset(x, y),
          radius: Radius.elliptical(rx, ry),
          rotation: rot,
          largeArc: large,
          clockwise: sweep,
        );
      default:
        i++;
    }
  }
  return path;
}

import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/color_matrix.dart';
import '../../core/film_params.dart';
import '../../l10n/l10n.dart';
import '../theme/fc_tokens.dart';

/// 라이브 프리뷰에 필름 룩을 근사 적용: 색 행렬 + 그레인/비네팅 오버레이.
class FilmLook extends StatelessWidget {
  final FilmParams params;
  final Widget child;
  const FilmLook({super.key, required this.params, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        ColorFiltered(
          colorFilter: ColorFilter.matrix(
            ColorMatrix.previewFromParams(params).toFlutter(),
          ),
          child: child,
        ),
        if (params.grain > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: _GrainLayer(amount: params.grain, size: params.grainSize),
            ),
          ),
        if (params.vignette > 0)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.85,
                    colors: [
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: params.vignette * 0.6),
                    ],
                    stops: const [0, 0.5, 1],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _GrainLayer extends StatefulWidget {
  final double amount;
  final double size;
  const _GrainLayer({required this.amount, required this.size});

  @override
  State<_GrainLayer> createState() => _GrainLayerState();
}

class _GrainLayerState extends State<_GrainLayer> {
  ui.Image? _tex;

  @override
  void initState() {
    super.initState();
    grainTexture().then((t) {
      if (mounted) setState(() => _tex = t);
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = _tex;
    if (t == null) return const SizedBox.shrink();
    return CustomPaint(painter: _GrainPainter(t, widget.amount, widget.size));
  }
}

class _GrainPainter extends CustomPainter {
  final ui.Image tex;
  final double amount;
  final double grainSize;
  _GrainPainter(this.tex, this.amount, this.grainSize);

  @override
  void paint(Canvas canvas, Size size) {
    final s = grainSize.clamp(1.0, 3.0) * 0.45;
    final m = Float64List.fromList([
      s, 0, 0, 0, //
      0, s, 0, 0, //
      0, 0, 1, 0, //
      0, 0, 0, 1, //
    ]);
    final paint = Paint()
      ..shader = ImageShader(tex, TileMode.repeated, TileMode.repeated, m)
      ..blendMode = BlendMode.overlay
      ..color = Colors.white.withValues(alpha: (amount * 0.55).clamp(0.0, 1.0));
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(_GrainPainter old) =>
      old.amount != amount || old.grainSize != grainSize || old.tex != tex;
}

Future<ui.Image>? _grainFuture;

/// 256x256 회색 노이즈 텍스처 (한 번만 생성).
Future<ui.Image> grainTexture() {
  return _grainFuture ??= () {
    const n = 256;
    final rnd = math.Random(42);
    final px = Uint8List(n * n * 4);
    for (var i = 0; i < n * n; i++) {
      final v = (128 + (rnd.nextDouble() - 0.5) * 2 * 60).round().clamp(0, 255);
      px[i * 4] = v;
      px[i * 4 + 1] = v;
      px[i * 4 + 2] = v;
      px[i * 4 + 3] = 255;
    }
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(px, n, n, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }();
}

/// 뷰파인더 오버레이 (스펙 5.1): 프레임 라인 코너, 3분할 그리드, 중앙 십자, 크롭 프레임.
class FrameLinesPainter extends CustomPainter {
  final bool grid;
  final bool corners;

  /// 0..1. 1보다 작으면 실제 저장될 영역을 프레임으로 표시.
  final double frameFraction;

  /// 크롭 배율 (라벨 `저장 영역 ×1.47`).
  final double cropFactor;

  /// 크롭 라벨 문구 (null 이면 `저장 영역 ×1.47`).
  final String? cropLabel;
  FrameLinesPainter({
    required this.grid,
    required this.frameFraction,
    this.corners = true,
    this.cropFactor = 1,
    this.cropLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (grid) {
      final line = Paint()
        ..color = Colors.white.withValues(alpha: 0.38)
        ..strokeWidth = 0.75;
      for (var i = 1; i < 3; i++) {
        final x = size.width * i / 3, y = size.height * i / 3;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
      final c = size.center(Offset.zero);
      final cross = Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..strokeWidth = 1;
      canvas.drawLine(c.translate(-7, 0), c.translate(7, 0), cross);
      canvas.drawLine(c.translate(0, -7), c.translate(0, 7), cross);
    }
    if (corners) {
      const inset = 12.0, arm = 18.0;
      final p = Paint()
        ..color = Colors.white.withValues(alpha: 0.9)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.square;
      final w = size.width, h = size.height;
      final path = Path()
        ..moveTo(inset, inset + arm)
        ..lineTo(inset, inset)
        ..lineTo(inset + arm, inset)
        ..moveTo(w - inset - arm, inset)
        ..lineTo(w - inset, inset)
        ..lineTo(w - inset, inset + arm)
        ..moveTo(w - inset, h - inset - arm)
        ..lineTo(w - inset, h - inset)
        ..lineTo(w - inset - arm, h - inset)
        ..moveTo(inset + arm, h - inset)
        ..lineTo(inset, h - inset)
        ..lineTo(inset, h - inset - arm);
      canvas.drawPath(path, p);
    }
    if (frameFraction < 0.999) {
      final w = size.width * frameFraction, h = size.height * frameFraction;
      final r = Rect.fromCenter(
        center: size.center(Offset.zero),
        width: w,
        height: h,
      );
      final outside = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(r);
      canvas.drawPath(outside, Paint()..color = const Color(0x8C0E0E0D)); // 55%
      canvas.drawRect(
        r,
        Paint()
          ..color = FcColors.signal
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: cropLabel ?? koL.saveArea(cropFactor.toStringAsFixed(2)),
          style: FcText.engrave.copyWith(
            color: FcColors.signal,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final plate = Rect.fromLTWH(
        r.left,
        r.top - tp.height - 6,
        tp.width + 8,
        tp.height + 4,
      );
      canvas.drawRect(plate, Paint()..color = FcColors.readoutPlate);
      tp.paint(canvas, Offset(plate.left + 4, plate.top + 2));
    }
  }

  @override
  bool shouldRepaint(FrameLinesPainter old) =>
      old.grid != grid ||
      old.frameFraction != frameFraction ||
      old.corners != corners ||
      old.cropFactor != cropFactor;
}

/// 초점 표시: 64dp 사각의 네 모서리 (팔 12, 1.5dp, signal) + 아래 `AE·AF`.
class FocusMark extends StatelessWidget {
  final double size;
  const FocusMark({super.key, this.size = 64});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(size: Size.square(size), painter: _FocusPainter()),
          const SizedBox(height: 6),
          Container(
            color: FcColors.readoutPlate,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            child: Text(
              'AE·AF',
              style: FcText.engrave.copyWith(
                color: FcColors.signal,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    const a = 12.0;
    final p = Paint()
      ..color = FcColors.signal
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    final w = s.width, h = s.height;
    canvas.drawPath(
      Path()
        ..moveTo(0, a)
        ..lineTo(0, 0)
        ..lineTo(a, 0)
        ..moveTo(w - a, 0)
        ..lineTo(w, 0)
        ..lineTo(w, a)
        ..moveTo(w, h - a)
        ..lineTo(w, h)
        ..lineTo(w - a, h)
        ..moveTo(a, h)
        ..lineTo(0, h)
        ..lineTo(0, h - a),
      p,
    );
  }

  @override
  bool shouldRepaint(_FocusPainter old) => false;
}

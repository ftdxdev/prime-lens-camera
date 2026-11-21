import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/color_matrix.dart';
import '../../core/film_params.dart';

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
              ColorMatrix.previewFromParams(params).toFlutter()),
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
    return CustomPaint(
      painter: _GrainPainter(t, widget.amount, widget.size),
    );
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

/// 그리드(3분할) + 크롭 프레임 라인.
class FrameLinesPainter extends CustomPainter {
  final bool grid;

  /// 0..1. 1보다 작으면 실제 저장될 영역을 프레임으로 표시.
  final double frameFraction;
  final String? label;
  FrameLinesPainter(
      {required this.grid, required this.frameFraction, this.label});

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 0.8;
    if (grid) {
      for (var i = 1; i < 3; i++) {
        final x = size.width * i / 3, y = size.height * i / 3;
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
    }
    if (frameFraction < 0.999) {
      final w = size.width * frameFraction, h = size.height * frameFraction;
      final r = Rect.fromCenter(
          center: size.center(Offset.zero), width: w, height: h);
      // 바깥 영역 어둡게
      final outside = Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Offset.zero & size)
        ..addRect(r);
      canvas.drawPath(
          outside, Paint()..color = Colors.black.withValues(alpha: 0.45));
      canvas.drawRect(
          r,
          Paint()
            ..color = const Color(0xFFFFD54F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(FrameLinesPainter old) =>
      old.grid != grid || old.frameFraction != frameFraction;
}

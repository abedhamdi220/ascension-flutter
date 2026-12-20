import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class ChessPlinth extends StatelessWidget {
  const ChessPlinth({
    this.width,
    this.height,
    this.opacity = 0.72,
    super.key,
  });

  final double? width;
  final double? height;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final w = width ?? AppSizes.characterPlinthWidth;
    final h = height ?? AppSizes.characterPlinthHeight;

    return Opacity(
      opacity: opacity,
      child: SizedBox(
        width: w,
        height: h,
        child: const CustomPaint(painter: _ChessPlinthPainter()),
      ),
    );
  }
}

class _ChessPlinthPainter extends CustomPainter {
  const _ChessPlinthPainter();

  // Exact V11.4 .plinth tokens.
  static const Color _goldTile = AppColors.color55C69A4E; // #C69A4E55
  static const Color _darkTile = AppColors.colorFF3C3325; // #3C3325
  static const Color _glowColor = AppColors.color1AC69A4E; // #C69A4E1A

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final rect = Offset.zero & size;
    final center = rect.center;
    final rx = size.width / 2;
    final ry = size.height / 2;

    // Subtle outer gold glow (box-shadow: 0 0 16px #C69A4E1A).
    final glowPaint = Paint()
      ..color = _glowColor
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    canvas.drawOval(rect.inflate(2), glowPaint);

    // Save layer so the radial mask fades the checkered disc smoothly at edges.
    canvas.saveLayer(rect, Paint());

    // Clip to oval disc.
    final ovalPath = Path()..addOval(rect);
    canvas.clipPath(ovalPath);

    // Perspective squash equivalent to rotateX(58deg).
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, math.cos(math.pi * 58 / 180) * 1.45);
    canvas.translate(-center.dx, -center.dy);

    // Repeating checkerboard (22px tile grid scaled to plinth proportions).
    final tileSize = (size.width * 0.13).clamp(8.0, 22.0);
    final top = center.dy - size.height * 1.6;
    final bottom = center.dy + size.height * 1.6;
    final left = center.dx - rx * 1.1;
    final right = center.dx + rx * 1.1;

    final tilePaint = Paint()..style = PaintingStyle.fill;
    var row = 0;
    for (double y = top; y < bottom; y += tileSize) {
      var col = 0;
      for (double x = left; x < right; x += tileSize) {
        tilePaint.color = (row + col).isEven ? _goldTile : _darkTile;
        canvas.drawRect(Rect.fromLTWH(x, y, tileSize, tileSize), tilePaint);
        col++;
      }
      row++;
    }
    canvas.restore();

    // Soft elliptical radial mask: solid center (0 -> 55%) fading to transparent.
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(1.0, ry / rx);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawRect(
      Rect.fromCircle(center: center, radius: rx),
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = RadialGradient(
          colors: const [
            AppColors.black,
            AppColors.black,
            AppColors.color00000000,
          ],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: rx)),
    );
    canvas.restore();

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ChessPlinthPainter oldDelegate) => false;
}
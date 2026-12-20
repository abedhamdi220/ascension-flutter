import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';

class AppDashedCircle extends StatelessWidget {
  const AppDashedCircle({
    required this.size,
    required this.color,
    required this.child,
    super.key,
  });

  final double size;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: _DashedCirclePainter(
              color: color,
              strokeWidth: AppSizes.borderWidthStrong,
            ),
          ),
          Center(child: child),
        ],
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  const _DashedCirclePainter({required this.color, required this.strokeWidth});

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final circle = Path()..addOval(rect.deflate(strokeWidth / 2));
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;

    for (final metric in circle.computeMetrics()) {
      const dashLength = 9.0;
      const gapLength = 5.0;
      for (
        double start = 0;
        start < metric.length;
        start += dashLength + gapLength
      ) {
        final end = math.min(start + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(start, end), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}

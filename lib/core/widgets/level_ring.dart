import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_theme.dart';


class LevelRing extends StatelessWidget {
  const LevelRing({
    required this.value,
    super.key,
    this.size,
    this.strokeWidth,
    this.color,
    this.trackColor,
    this.innerColor,
    this.innerInset,
    this.borderColor,
    this.borderWidth = 1,
    this.child,
    this.showGlow = true,
  });

  final double value;
  final double? size;
  final double? strokeWidth;

  final Color? color;
  final Color? trackColor;
  final Color? innerColor;
  final double? innerInset;
  final Color? borderColor;
  final double borderWidth;
  final Widget? child;

  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final dimension = (size ?? AppSizes.ringSizeM)
        .clamp(0.0, double.infinity)
        .toDouble();
    final stroke = (strokeWidth ?? AppSizes.ringStroke)
        .clamp(0.0, dimension / 2)
        .toDouble();
    final innerDimension = (dimension - (innerInset ?? stroke * 2))
        .clamp(0.0, dimension)
        .toDouble();

    return SizedBox.square(
      dimension: dimension,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: borderColor == null
              ? null
              : Border.all(color: borderColor!, width: borderWidth),
          boxShadow: showGlow
              ? [
                  BoxShadow(
                    color: (color ?? p.gold).withValues(alpha: 0.18),
                    blurRadius: 20,
                    spreadRadius: 0,
                  ),
                ]
              : const [],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(
              painter: _RingPainter(
                value: value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble(),
                stroke: stroke,
                track: trackColor ?? p.outline,
                color: color ?? p.gold,
              ),
            ),
            Center(
              child: Container(
                width: innerDimension,
                height: innerDimension,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: innerColor,
                  gradient: innerColor == null
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            p.surface,
                            Color.lerp(p.surface, p.primary, 0.08)!,
                          ],
                        )
                      : null,
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.value,
    required this.stroke,
    required this.track,
    required this.color,
  });

  final double value;
  final double stroke;
  final Color track;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final arcRect = rect.deflate(stroke / 2);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(arcRect, 0, math.pi * 2, false, trackPaint);

    if (value <= 0) return;

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;
    arcPaint.color = color;
    canvas.drawArc(arcRect, -math.pi / 2, math.pi * 2 * value, false, arcPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value ||
      old.stroke != stroke ||
      old.track != track ||
      old.color != color;
}

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:life_game/core/constants/app_sizes.dart';
import 'package:life_game/core/theme/app_colors.dart';

class LevelUpGlowingPiece extends StatelessWidget {
  const LevelUpGlowingPiece({
    super.key,
    required this.size,
    required this.isDark,
    required this.child,
  });

  final double size;
  final bool isDark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.professionOverviewHeroEyebrow.withValues(
              alpha: isDark ? 0.16 : 0.18,
            ),
            Colors.transparent,
          ],
          stops: const [0.0, 0.72],
        ),
      ),
      child: Center(child: child),
    );
  }
}

class LevelUpEditorialChip extends StatelessWidget {
  const LevelUpEditorialChip({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.borderColor,
    required this.textColor,
  });

  final String label;
  final Color backgroundColor;
  final Color borderColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.scale(14),
        vertical: AppSizes.scale(5),
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: borderColor),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: textColor,
          fontSize: AppSizes.font(11, min: 10, max: 12),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

class LevelUpEditorialPrimaryButton extends StatelessWidget {
  const LevelUpEditorialPrimaryButton({
    super.key,
    required this.label,
    required this.isDark,
    required this.onPressed,
  });

  final String label;
  final bool isDark;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final gradientColors = isDark
        ? const [
            AppColors.skillDetailActionDarkStart,
            AppColors.skillDetailActionDarkEnd,
          ]
        : const [AppColors.colorFFE2C27D, AppColors.colorFFB98741];

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppSizes.scale(14)),
        child: Ink(
          width: double.infinity,
          padding: EdgeInsets.symmetric(vertical: AppSizes.scale(14)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSizes.scale(14)),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: gradientColors,
            ),
            border: Border.all(
              color: isDark
                  ? AppColors.skillDetailActionDarkBorder.withValues(
                      alpha: 0.55,
                    )
                  : AppColors.colorFFC39B5C,
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.onboardingLightCycleSelectedBorder.withValues(
                  alpha: 0.22,
                ),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.skillDetailActionDarkText,
              fontSize: AppSizes.font(15, min: 14, max: 16),
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}

/// Renders the V11.4 `.lu::before` repeating conic sunburst rays
/// masked by a radial gradient fading softly from center to edge.
class LevelUpConicRaysPainter extends CustomPainter {
  const LevelUpConicRaysPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.42);
    final radius = size.width * 0.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final shader = RadialGradient(
      center: Alignment.center,
      radius: 0.95,
      colors: [
        color,
        color.withValues(alpha: color.a * 0.55),
        Colors.transparent,
      ],
      stops: const [0.0, 0.36, 1.0],
    ).createShader(rect);

    final paint = Paint()
      ..shader = shader
      ..style = PaintingStyle.fill;

    // 24 rays of 5° each spaced every 15° (matching CSS 5deg / 15deg)
    const rayCount = 24;
    const stepRad = (15 * math.pi) / 180;
    const sweepRad = (5 * math.pi) / 180;

    for (var i = 0; i < rayCount; i++) {
      canvas.drawArc(rect, i * stepRad, sweepRad, true, paint);
    }
  }

  @override
  bool shouldRepaint(covariant LevelUpConicRaysPainter oldDelegate) =>
      oldDelegate.color != color;
}
